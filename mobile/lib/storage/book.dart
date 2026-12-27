import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import '../models/order.dart';

const mediaFields = {'bagPhoto', 'notePhoto'};
const maxBackup = 48 * 1024 * 1024;
const schema = 2;

class Book {
  final Directory dir;
  Book(this.dir);
  Future<T> worker<T>(T Function() task) => Isolate.run(task);
  File get file => File('${dir.path}/book.json');
  File get previous => File('${dir.path}/previous.json');
  File get transfer => File('${dir.path}/transfer.tmp');
  static List<Order> decode(dynamic root) {
    final list = root is List
        ? root
        : root is Map && root['version'] == schema
        ? root['orders']
        : null;
    if (list is! List) throw const FormatException('Unknown ledger format');
    final ids = <String>{};
    return list.map((j) {
      if (j is! Map ||
          j['id'] is! String ||
          !RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(j['id']) ||
          !ids.add(j['id'])) {
        throw const FormatException('Invalid order ID');
      }
      final o = Order.from(j);
      for (final p in o.payments) {
        if (p['paise'] is! int ||
            p['paise'] <= 0 ||
            p['time'] is! String ||
            p['time'].length < 16 ||
            DateTime.tryParse(p['time']) == null) {
          throw const FormatException('Invalid payment');
        }
      }
      if (o.validate() != null) throw const FormatException('Invalid order');
      return o;
    }).toList();
  }

  List<Order> _read(File from) {
    final orders = decode(jsonDecode(from.readAsStringSync()));
    for (final o in orders) {
      for (final k in mediaFields) {
        final path = o[k];
        if (path.isNotEmpty &&
            (File(path).parent.path != dir.path ||
                FileSystemEntity.isLinkSync(path))) {
          throw const FormatException('Unsafe image');
        }
      }
    }
    return orders;
  }

  List<Order> load() {
    if (!file.existsSync()) {
      if (previous.existsSync()) throw const FormatException('Missing ledger');
      return [];
    }
    return _read(file);
  }

  Future<List<Order>> read() => worker(load);

  void _write(File dest, String data) {
    final tmp = File('${dest.path}.tmp');
    tmp.writeAsStringSync(data, flush: true);
    tmp.renameSync(dest.path);
  }

  void save(List<Order> orders, {bool recover = false}) {
    final raw = jsonEncode({'version': schema, 'orders': orders});
    decode(jsonDecode(raw));
    final old = <Order>[];
    final retired = <String>{};
    if (!recover && previous.existsSync()) {
      try {
        for (final o in _read(previous)) {
          for (final k in mediaFields) {
            if (o[k].isNotEmpty) retired.add(o[k]);
          }
        }
      } catch (_) {
        retired.clear();
      }
    }
    if (file.existsSync()) {
      if (recover) {
        file.copySync(
          '${dir.path}/damaged-${DateTime.now().microsecondsSinceEpoch}.json',
        );
      } else {
        old.addAll(load());
        _write(previous, file.readAsStringSync());
      }
    }
    _write(file, raw);
    // Only retire media produced by this app after two generations.
    if (recover || Directory('${dir.path}/keep-media').existsSync()) return;
    final keep = {
      for (final o in [...orders, ...old])
        for (final k in mediaFields) o[k],
    };
    try {
      for (final path in retired) {
        final entry = File(path);
        if (entry.existsSync() &&
            !keep.any((k) => File(k).absolute.uri == entry.absolute.uri) &&
            RegExp(
              r'^[a-zA-Z0-9_-]+-(bagPhoto|notePhoto)-\d+\.jpg$',
            ).hasMatch(entry.uri.pathSegments.last)) {
          entry.deleteSync();
        }
      }
    } on FileSystemException catch (_) {}
  }

  Future<void> recoverPrevious() => worker(() {
    final restored = _read(previous);
    Directory('${dir.path}/keep-media').createSync();
    save(restored, recover: true);
  });
  Future<void> commit(
    Order draft,
    List<Order> orders,
    Set<String> pending,
  ) => worker(() {
    final next = draft.copy();
    final created = <File>[];
    try {
      for (final key in pending) {
        if (!mediaFields.contains(key)) {
          throw const FormatException('Not media');
        }
        final path =
            '${dir.path}/${next.id}-$key-${DateTime.now().microsecondsSinceEpoch}.jpg';
        created.add(File(path));
        File(draft[key]).copySync(path);
        next.f[key] = path;
      }
      save([next, ...orders.where((o) => o.id != draft.id)]);
    } catch (_) {
      for (final f in created) {
        try {
          if (f.existsSync()) f.deleteSync();
        } on FileSystemException catch (_) {}
      }
      rethrow;
    }
  });
  Future<void> remove(String id, List<Order> orders) =>
      worker(() => save(orders.where((o) => o.id != id).toList()));

  Future<void> exportBackup() => worker(() {
    final orders = load();
    final media = <String, String>{};
    var bytes = 0;
    for (final o in orders) {
      for (final k in mediaFields) {
        if (o[k].isEmpty) continue;
        final photo = File(o[k]);
        bytes += photo.lengthSync();
        if (bytes > maxBackup * 3 ~/ 4) {
          throw const FormatException('Large backup');
        }
        final ref = '${o.id}-$k';
        media[ref] = base64Encode(photo.readAsBytesSync());
        o.f[k] = ref;
      }
    }
    final raw = jsonEncode({
      'version': schema,
      'orders': orders,
      'media': media,
    });
    if (utf8.encode(raw).length > maxBackup) {
      throw const FormatException('Large backup');
    }
    _write(transfer, raw);
  });
  Future<int> importBackup({
    bool apply = false,
    bool damaged = false,
  }) => worker(() {
    if (transfer.lengthSync() > maxBackup) {
      throw const FormatException('Large backup');
    }
    final root = jsonDecode(transfer.readAsStringSync());
    if (root is! Map || root['media'] is! Map) {
      throw const FormatException('No media index');
    }
    final orders = decode(root);
    final created = <File>[];
    try {
      for (final o in orders) {
        for (final k in mediaFields) {
          if (o[k].isEmpty) continue;
          if (o[k] != '${o.id}-$k') {
            throw const FormatException('Unexpected reference');
          }
          final bytes = base64Decode(root['media'][o[k]]);
          if (bytes.length < 12 ||
              !(bytes[0] == 255 && bytes[1] == 216 ||
                  bytes[0] == 137 && bytes[1] == 80 ||
                  ascii.decode(bytes.sublist(4, 8), allowInvalid: true) ==
                      'ftyp' ||
                  ascii.decode(bytes.sublist(8, 12), allowInvalid: true) ==
                      'WEBP')) {
            throw const FormatException('Invalid image');
          }
          if (apply) {
            final f = File(
              '${dir.path}/${o.id}-$k-${DateTime.now().microsecondsSinceEpoch}.jpg',
            );
            created.add(f);
            f.writeAsBytesSync(bytes, flush: true);
            o.f[k] = f.path;
          }
        }
      }
      if (apply) {
        if (damaged) Directory('${dir.path}/keep-media').createSync();
        save(orders, recover: damaged);
      }
      return orders.length;
    } catch (_) {
      for (final f in created) {
        if (f.existsSync()) f.deleteSync();
      }
      rethrow;
    }
  });
}
