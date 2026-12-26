import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

const device = MethodChannel('book');
const origin = 'http://127.0.0.1:4173';

class Assistant {
  bool cloud = false;
  Future<XFile?> pick(ImageSource from) => ImagePicker().pickImage(
    source: from,
    maxWidth: 1900,
    maxHeight: 1900,
    imageQuality: 90,
  );

  // Android pauses audio when the camera opens. Wait for the spoken cue.
  Future<void> finishPrompt() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    for (var i = 0; i < 100; i++) {
      if (await device.invokeMethod<bool>('speaking') != true) return;
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    await stop();
  }

  Future<String> api(String action, [Map<String, dynamic>? data]) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final uri = Uri.parse('$origin/$action');
      final req = await client.openUrl(data == null ? 'GET' : 'POST', uri);
      req.followRedirects = false;
      req.headers.set('origin', origin);
      if (data != null) {
        req.headers.set('content-type', 'application/json');
        req.add(utf8.encode(jsonEncode(data)));
      }
      final response = await req.close().timeout(
        Duration(seconds: action == 'photo' ? 145 : 50),
      );
      final text = await utf8.decoder.bind(response).join();
      if (response.statusCode != 200) {
        throw Exception('Sarvam ${response.statusCode}');
      }
      return text;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> sendFile(File file, bool photo) async {
    if (!cloud) throw StateError('offline');
    final bytes = await file.readAsBytes();
    if (bytes.length > 6000000) throw Exception('6 MB limit');
    return api(photo ? 'photo' : 'voice', {
      'mime': photo
          ? (bytes.first == 137 ? 'image/png' : 'image/jpeg')
          : 'audio/mp4',
      'file': base64Encode(bytes),
    });
  }

  int generation = 0;
  Future<void> stop() async {
    generation++;
    await device.invokeMethod('stop');
  }

  Future<void> say(String note) async {
    if (note.trim().isEmpty) return;
    final current = ++generation;
    final short = String.fromCharCodes(note.runes.take(950));
    if (cloud) {
      try {
        final response = await api('speak', {
          'language': 'te-IN',
          'note': short,
        });
        if (current == generation) {
          await device.invokeMethod('play', base64Decode(response));
        }
        return;
      } catch (_) {
        /* Device voice remains available when the bridge disconnects. */
      }
    }
    if (current == generation &&
        await device.invokeMethod('speak', short) != true) {
      throw Exception('తెలుగు వాయిస్ లేదు · Read the text on screen');
    }
  }

  Future<String?> hear(BuildContext context) async {
    await stop();
    if (await device.invokeMethod('permission') != true) {
      throw Exception('మైక్ అనుమతి ఇవ్వండి');
    }
    if (!context.mounted) return null;
    if (!cloud) {
      final waiting = device.invokeMethod<String>('listen');
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const PopScope(
            canPop: false,
            child: AlertDialog(
              title: Text('వింటున్నాను…'),
              content: LinearProgressIndicator(),
            ),
          ),
        ),
      );
      try {
        return await waiting;
      } finally {
        if (context.mounted) Navigator.pop(context);
      }
    }
    await device.invokeMethod('start');
    if (!context.mounted) return null;
    Timer? timer;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) {
        timer ??= Timer(const Duration(seconds: 24), () {
          if (c.mounted) Navigator.pop(c, true);
        });
        return AlertDialog(
          title: const Text('చెప్పండి…'),
          content: const Text('Saaras · 24 సెకన్లు వరకు'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('రద్దు'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(c, true),
              icon: const Icon(Icons.stop),
              label: const Text('అయింది'),
            ),
          ],
        );
      },
    );
    timer?.cancel();
    final clip = File(await device.invokeMethod('finish'));
    try {
      return ok == true ? await sendFile(clip, false) : null;
    } finally {
      if (clip.existsSync()) clip.deleteSync();
    }
  }
}

void message(BuildContext c, String s) {
  if (c.mounted) {
    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s)));
  }
}

Future<void> readOut(BuildContext c, Assistant ai, String text) async {
  try {
    await ai.say(text);
  } catch (_) {
    if (c.mounted) {
      message(c, 'తెలుగు వాయిస్ అందుబాటులో లేదు · Read text on screen');
    }
  }
}

Future<String?> ask(
  BuildContext c,
  String title, {
  String value = '',
  bool numeric = false,
  bool multiline = false,
}) async {
  var input = value;
  return showDialog<String>(
    context: c,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: TextFormField(
        initialValue: value,
        autofocus: true,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.multiline,
        minLines: multiline ? 3 : 1,
        maxLines: multiline ? 8 : 1,
        onChanged: (v) => input = v,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('రద్దు'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, input.trim()),
          child: const Text('సరే'),
        ),
      ],
    ),
  );
}

Future<bool> confirm(
  BuildContext c,
  String title,
  String text, {
  String action = 'సరే',
}) async =>
    await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('రద్దు'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ==
    true;
