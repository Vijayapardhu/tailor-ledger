import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'assistant.dart';
import 'ledger.dart';
import 'questions.dart';
part 'intake.dart';

class OrderPage extends StatefulWidget {
  final Order? old;
  final Book book;
  final List<Order> orders;
  final Assistant ai;
  final String initial, start;
  const OrderPage({
    super.key,
    required this.old,
    required this.book,
    required this.orders,
    required this.ai,
    required this.initial,
    required this.start,
  });
  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  late Order o = widget.old?.copy() ?? Order.fresh();
  Assistant get ai => widget.ai;
  String working = '', notice = '', source = '';
  bool dirty = false, insert = false;
  final pendingPhotos = <String>{};
  final scroller = ScrollController();
  String get voice => ai.cloud ? 'Saaras' : 'ఫోన్ మైక్';
  String get details => [
    for (final k in labels.keys)
      if (o[k].isNotEmpty) '${labels[k]!.split(' · ').first} ${o[k]}',
    o['status'],
    if (o.paid > 0) 'కట్టింది ${rupees(o.paid)}',
    if (o.balance != null) 'బాకీ ${rupees(o.balance!)}',
  ].join('. ');
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.start == 'photo') {
        photo(false);
      } else if (widget.old == null) {
        guide();
      }
    });
  }

  Future<void> guide() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      isDismissible: false,
      builder: (_) => _Intake(this),
    );
    await ai.stop();
    if (!mounted) return;
    if (action == 'save') {
      await save();
    } else if (action == null && !dirty) {
      Navigator.pop(context);
    } else if (widget.initial.isNotEmpty &&
        localFields(widget.initial).isNotEmpty &&
        action == 'manual' &&
        !dirty) {
      await run('మాటలు చదువుతున్నాను', () => applyNote(widget.initial, voice));
    }
  }

  @override
  void dispose() {
    scroller.dispose();
    ai.stop();
    super.dispose();
  }

  Future<void> run(String task, Future<void> Function() fn) async {
    if (working.isNotEmpty) return;
    setState(() {
      working = task;
      notice = '';
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) {
        notice = 'పూర్తి కాలేదు. మళ్ళీ ప్రయత్నించండి లేదా టైప్ చేయండి.';
        message(context, notice);
      }
    } finally {
      if (mounted) setState(() => working = '');
    }
  }

  void record(String from, String text) {
    dirty = true;
    source = '$from · $text';
    o.history.insert(0, source);
    if (mounted) setState(() {});
  }

  Future<void> applyNote(
    String text,
    String from, {
    bool isPhoto = false,
  }) async {
    record(from, text);
    var fields = localFields(text);
    if (ai.cloud) {
      try {
        final previous = {
          for (final k in labels.keys)
            if (o[k].isNotEmpty) k: o[k],
        };
        final result = jsonDecode(
          await ai.api('draft', {'note': text, 'candidates': previous}),
        );
        fields = Map<String, String>.from(result['fields']);
        notice = result['warning'];
        if (result['rejected'] == true) {
          notice += ' కొన్ని వివరాలు అస్పష్టంగా ఉన్నాయి.';
        }
        source = '$from + 105B · $text';
        o.history[0] = source;
      } catch (_) {
        notice = '105B అందుబాటులో లేదు. ఫోన్‌లో చదివిన వివరాలు సరిచూడండి.';
      }
    }
    if (!mounted) return;
    for (final e in fields.entries) {
      if (!text.contains(e.value) || e.value.contains('?')) continue;
      if (e.key == 'paid') {
        final n = amount(e.value);
        if (n != null && n > 0) {
          await addPayment(n);
        } else {
          notice += ' చెల్లింపు సరిచూడండి.';
        }
      } else if (labels.containsKey(e.key)) {
        if (e.key == 'total' && amount(e.value) == null) {
          notice += ' ధర సరిచూడండి.';
          continue;
        }
        if (o[e.key].isNotEmpty && o[e.key] != e.value) {
          notice += '\n${labels[e.key]}  ${o[e.key]} → ${e.value}';
        }
        o.f[e.key] = e.value;
      }
    }
    if (fields.isEmpty) {
      notice += ' మాటల నుంచి వివరాలు విడదీయలేకపోయాను. నోట్ సరిచూడండి.';
    }
    if (!mounted) return;
    setState(() {});
    await readOut(
      context,
      ai,
      'సరిచూడండి. ${isPhoto || fields.isEmpty ? text : details}',
    );
  }

  Future<void> addPayment(int paise) async {
    if (paise <= 0 || o.balance != null && paise > o.balance!) {
      message(context, 'చెల్లింపు సరిచూడండి');
      return;
    }
    if (await confirm(
      context,
      '₹${rupees(paise)} చెల్లించారా?',
      '${o.title}\nఇప్పటికే కట్టింది ₹${rupees(o.paid)}',
      action: 'అవును',
    )) {
      o.pay(paise);
      record('చెల్లింపు', '₹${rupees(paise)}');
    }
  }

  Future<void> speak([String? key]) => run('వింటున్నాను…', () async {
    final text = await ai.hear(context);
    if (text == null || !mounted) return;
    if (key == null && wantsDues(text) && localFields(text).isEmpty) {
      final result = balanceAnswer(widget.orders, text);
      final reply = result.global && widget.old != null
          ? accountAnswer(
              widget.orders.where((v) => v.customer == o.customer).toList(),
            ).message
          : result.message;
      setState(() => source = '$voice · $text\n$reply');
      await readOut(context, ai, reply);
      return;
    }
    if (key == null && wantsCover(text)) {
      final named = customerMatches(widget.orders, text);
      final reply = named.isEmpty
          ? o.whereText
          : named.length == 1
          ? named.first.whereText
          : 'ఒకటి కంటే ఎక్కువ ఆర్డర్లు ఉన్నాయి. ప్రధాన స్క్రీన్‌లో ఫోటోలు సరిచూడండి.';
      setState(() => source = '$voice · $text\n$reply');
      await readOut(context, ai, reply);
      return;
    }
    if (key != null) {
      final value = localFields(text)[key] ?? text;
      o.f[key] = value;
      record('$voice · ${labels[key]}', text);
      await readOut(context, ai, 'సరిచూడండి. $value');
    } else {
      await applyNote(text, voice);
    }
  });
  Future<void> edit(String k) async {
    final v = await ask(
      context,
      labels[k]!,
      value: o[k],
      numeric: k == 'phone' || k == 'total',
      multiline: k == 'measurements',
    );
    if (v != null) {
      o.f[k] = v;
      if (k == 'phone') {
        insert =
            v.isNotEmpty && phoneId(v) != phoneId(widget.old?['phone'] ?? '');
      }
      record('టైప్ · ${labels[k]}', v);
    }
  }

  Future<void> contact() => run('కాంటాక్ట్', () async {
    final list = await device.invokeListMethod('contact');
    if (list != null) {
      o.f['name'] = list[0] ?? '';
      o.f['phone'] = list[1] ?? '';
      insert = false;
      record('Contacts', '${o['name']} · ${o['phone']}');
    }
  });
  Future<void> photo(bool bag) => run('ఫోటో చదువుతున్నాను…', () async {
    final pick = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                bag
                    ? 'కవర్ మధ్యలో ఉండేలా ఫోటో తీయండి'
                    : 'ఒక ఆర్డర్ కొలతలు మాత్రమే',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('కెమెరా'),
              onTap: () => Navigator.pop(c, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('గ్యాలరీ'),
              onTap: () => Navigator.pop(c, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (pick == null) return;
    final image = await ai.pick(pick);
    if (image == null || !mounted) return;
    final key = bag ? 'bagPhoto' : 'notePhoto';
    o.f[key] = image.path;
    pendingPhotos.add(key);
    record(bag ? 'కవర్ ఫోటో' : 'కొలతల ఫోటో', 'సరిచూడండి');
    if (bag) {
      o.f.remove('cover');
    } else {
      o.f.remove('raw');
    }
    if (!bag && ai.cloud) {
      try {
        final note = await ai.sendFile(File(image.path), true);
        if (!mounted) return;
        o.f['raw'] = note;
        await applyNote(note, 'Document AI', isPhoto: true);
        return;
      } catch (_) {
        notice = 'Document AI పూర్తి కాలేదు. ఫోన్‌లో చదివిన అక్షరాలు మాత్రమే.';
      }
    }
    final scanned = await device.invokeListMethod<String>('scan', image.path);
    if (!mounted || scanned == null) return;
    final printText = scanned[1].trim();
    if (bag) {
      final clues = [
        scanned[0],
        printText,
      ].where((e) => e.isNotEmpty).join(' · ');
      o.f['cover'] = clues;
      notice = 'అంచనా మాత్రమే. రంగు, అక్షరాలు, ఫోటో సరిచూడండి.';
      record('ఫోన్ · రంగు + ML Kit', clues);
      await readOut(
        context,
        ai,
        clues.isEmpty
            ? 'రంగు లేదా గుర్తులు చెప్పండి'
            : 'ఈ కవర్ గుర్తులు సరిచూడండి. $clues. పెట్టిన చోటు చెప్పండి.',
      );
    } else {
      o.f['raw'] = printText;
      if (printText.isEmpty) {
        notice = 'ఫోటో చదవలేకపోయాను. కొలతలు చెప్పండి.';
        await readOut(context, ai, notice);
      } else {
        await applyNote(printText, 'ML Kit · Latin', isPhoto: true);
      }
    }
  });
  List<Order> get similar => widget.orders
      .where(
        (other) =>
            other.id != o.id &&
            ['name', 'tag', 'phone'].any(
              (k) =>
                  norm(o[k]).isNotEmpty &&
                  (k == 'phone'
                      ? phoneId(o[k]) == phoneId(other[k])
                      : norm(o[k]) == norm(other[k])),
            ),
      )
      .toList();
  Future<void> save() async {
    final error = o.validate();
    if (error != null) {
      message(context, error);
      return;
    }
    final review = [
      details,
      if (notice.isNotEmpty) notice,
      if (similar.isNotEmpty)
        'ఇలాంటి ఆర్డర్లు · విడిగా ఉంటాయి\n${similar.map((v) => v.whereText).join('\n')}',
      'కస్టమర్, కొలతలు, యూనిట్లు, కవర్, బాకీ సరిచూశారా? నమోదు చేయని వివరాలు ఖాళీగా ఉంటాయి.',
    ].join('\n\n');
    if (!await confirm(
          context,
          'వివరాలు సరైనవేనా?',
          review,
          action: 'సరిచూశాను · సేవ్',
        ) ||
        !mounted) {
      return;
    }
    await run('సేవ్ చేస్తున్నాను', () async {
      await widget.book.commit(o, widget.orders, pendingPhotos);
      cleanOld(pendingPhotos);
      if (!mounted) return;
      if (insert && o['phone'].isNotEmpty) {
        try {
          await device.invokeMethod('insert', {
            'name': o['name'],
            'phone': o['phone'],
          });
        } catch (_) {
          if (mounted) {
            message(context, 'ఆర్డర్ సేవ్ అయింది. Contacts తెరవలేదు.');
          }
        }
      }
      if (mounted) Navigator.pop(context, true);
    });
  }

  void cleanOld(Iterable<String> keys) {
    for (final k in keys) {
      final path = widget.old?[k] ?? '';
      if (path.isNotEmpty && File(path).parent.path == widget.book.dir.path) {
        try {
          File(path).deleteSync();
        } on FileSystemException catch (_) {}
      }
    }
  }

  Future<void> remove() async {
    if (await confirm(
          context,
          'ఆర్డర్ తొలగించాలా?',
          '${o.title}\nఫోటోలు, చెల్లింపులు కూడా తొలగిపోతాయి.',
          action: 'తొలగించు',
        ) &&
        mounted) {
      await run('తొలగిస్తున్నాను', () async {
        widget.book.save(widget.orders.where((v) => v.id != o.id).toList());
        cleanOld(['bagPhoto', 'notePhoto']);
        Navigator.pop(context, true);
      });
    }
  }

  Widget item(String key) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
    onTap: () => edit(key),
    title: Text(o[key].isEmpty ? labels[key]! : o[key]),
    subtitle: o[key].isEmpty ? null : Text(labels[key]!),
    trailing: IconButton(
      tooltip: labels[key],
      onPressed: () => speak(key),
      icon: const Icon(Icons.mic_none_rounded),
    ),
  );
  Widget picture(String key) => InkWell(
    onTap: () => showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 6,
                child: Image.file(
                  File(o[key]),
                  errorBuilder: (_, e, s) => const Icon(Icons.broken_image),
                ),
              ),
            ),
            const SafeArea(child: CloseButton()),
          ],
        ),
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.file(
        File(o[key]),
        height: 190,
        fit: BoxFit.contain,
        errorBuilder: (_, e, s) => const Icon(Icons.broken_image),
      ),
    ),
  );
  Widget pair(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 8),
      Expanded(child: b),
    ],
  );
  Widget shortcut(IconData icon, String label, VoidCallback fn) =>
      FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 7),
        ),
        onPressed: fn,
        icon: Icon(icon),
        label: Text(label, textAlign: TextAlign.center),
      );
  Widget panel(List<Widget> list) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: list,
      ),
    ),
  );
  Future<void> back() async {
    if (!dirty ||
        await confirm(context, 'వెనక్కి వెళ్ళాలా?', 'మార్పులు సేవ్ కావు.')) {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty && working.isEmpty,
    onPopInvokedWithResult: (ok, result) {
      if (!ok && working.isEmpty) back();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.old == null ? 'కొత్త ఆర్డర్' : 'ఆర్డర్ వివరాలు'),
        actions: [
          IconButton(
            tooltip: 'వినండి',
            onPressed: () => readOut(context, ai, details),
            icon: const Icon(Icons.volume_up),
          ),
          if (widget.old != null)
            IconButton(
              onPressed: working.isEmpty ? remove : null,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: working.isNotEmpty
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [Text(working), const LinearProgressIndicator()],
                )
              : pair(
                  shortcut(Icons.mic, 'చెప్పండి', () => speak()),
                  FilledButton.icon(
                    onPressed: save,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('సేవ్'),
                  ),
                ),
        ),
      ),
      body: AbsorbPointer(
        absorbing: working.isNotEmpty,
        child: ListView(
          controller: scroller,
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 25),
          children: [
            pair(
              shortcut(Icons.contacts_outlined, 'కాంటాక్ట్', contact),
              shortcut(Icons.dialpad, 'ఫోన్ నంబర్', () => edit('phone')),
            ),
            const SizedBox(height: 8),
            pair(
              shortcut(
                Icons.document_scanner_outlined,
                'కొలతల ఫోటో',
                () => photo(false),
              ),
              shortcut(
                Icons.shopping_bag_outlined,
                'కవర్ ఫోటో',
                () => photo(true),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              ai.cloud
                  ? 'Sarvam · Saaras / 105B / Bulbul · డెమో మాత్రమే'
                  : 'ఫోన్‌లో మాత్రమే · ఫోటోలో ఇంగ్లీష్ అక్షరాలు మాత్రమే',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
            if (source.isNotEmpty || notice.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 10),
                decoration: BoxDecoration(
                  color: const Color(0xffffefce),
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(14),
                child: SelectableText(
                  'సరిచూడండి · తప్పులు ఉండవచ్చు\n$source\n$notice'.trim(),
                ),
              ),
            if (o['bagPhoto'].isNotEmpty)
              panel([
                picture('bagPhoto'),
                item('cover'),
                item('location'),
                item('tag'),
                shortcut(
                  Icons.volume_up,
                  'ఎలా పెట్టాను?',
                  () => readOut(context, ai, o.whereText),
                ),
              ]),
            if (o['notePhoto'].isNotEmpty)
              panel([
                picture('notePhoto'),
                SelectableText(o['raw']),
                item('measurements'),
              ]),
            panel([
              if (o['name'].isNotEmpty) item('name'),
              if (o['phone'].isNotEmpty) item('phone'),
              if (o['phone'].isNotEmpty)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('సేవ్ తర్వాత Contacts తెరవండి'),
                  subtitle: const Text('ఫోన్‌లో మాత్రమే సేవ్ చేయండి'),
                  value: insert,
                  onChanged: (v) => setState(() => insert = v!),
                ),
              for (final k in [
                'garment',
                'measurements',
                'due',
                'tag',
                'cover',
                'location',
              ])
                if (o[k].isNotEmpty &&
                    !(o['notePhoto'].isNotEmpty && k == 'measurements') &&
                    !(o['bagPhoto'].isNotEmpty &&
                        ['cover', 'location', 'tag'].contains(k)))
                  item(k),
              if (o['bagPhoto'].isEmpty && widget.old != null)
                shortcut(
                  Icons.volume_up,
                  'ఎలా పెట్టాను?',
                  () => readOut(context, ai, o.whereText),
                ),
              ExpansionTile(
                tilePadding: const EdgeInsets.all(4),
                title: const Text('వివరాలు చేర్చండి'),
                children: [
                  for (final k in labels.keys)
                    if (o[k].isEmpty &&
                        k != 'total' &&
                        k != 'phone' &&
                        !(o['notePhoto'].isNotEmpty && k == 'measurements') &&
                        !(o['bagPhoto'].isNotEmpty &&
                            ['cover', 'location', 'tag'].contains(k)))
                      item(k),
                  TextButton.icon(
                    onPressed: () async {
                      final text = await ask(
                        context,
                        'నోట్ · పేరు, కొలతలు, ధర',
                        multiline: true,
                      );
                      if (text != null && text.isNotEmpty) {
                        await run('నోట్', () => applyNote(text, 'టైప్'));
                      }
                    },
                    icon: const Icon(Icons.edit_note),
                    label: const Text('నోట్ టైప్ చేయండి'),
                  ),
                ],
              ),
              Wrap(
                spacing: 5,
                children: [
                  for (final s in stages)
                    ChoiceChip(
                      label: Text(s),
                      selected: o['status'] == s,
                      onSelected: (v) {
                        o.f['status'] = v ? s : '';
                        record('స్థితి', o['status']);
                      },
                    ),
                ],
              ),
            ]),
            panel([
              item('total'),
              Text(
                'కట్టింది ₹${rupees(o.paid)}   ·   బాకీ ${o.balance == null ? 'తెలియదు' : '₹${rupees(o.balance!)}'}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              shortcut(Icons.add_card, 'చెల్లింపు చేర్చండి', () async {
                final v = await ask(context, 'కట్టిన మొత్తం ₹', numeric: true);
                if (v != null && mounted) await addPayment(amount(v) ?? 0);
              }),
              for (final p in o.payments)
                ListTile(
                  title: Text('₹${rupees(p['paise'])}'),
                  subtitle: Text(
                    p['time'].substring(0, 16).replaceAll('T', ' '),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.undo),
                    onPressed: () async {
                      if (await confirm(
                        context,
                        'చెల్లింపు తీసేయాలా?',
                        '₹${rupees(p['paise'])}',
                      )) {
                        o.payments.remove(p);
                        record('తీసేసిన చెల్లింపు', '₹${rupees(p['paise'])}');
                      }
                    },
                  ),
                ),
            ]),
            if (o.history.isNotEmpty)
              ExpansionTile(
                title: const Text('ఆధారాలు · మార్పులు'),
                children: [
                  for (final line in o.history)
                    ListTile(title: SelectableText(line)),
                ],
              ),
            const Text(
              'ఉదాహరణ · “కొలతలు పొడవు 14 అంగుళాలు, ధర 500, చోటు రెండో అర”',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
