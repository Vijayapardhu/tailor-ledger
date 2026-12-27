import '../widgets/listening.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'bridge.dart';
import '../widgets/dialogs.dart';
export '../widgets/dialogs.dart';
export 'bridge.dart';

const device = MethodChannel('book');

class Assistant {
  bool cloud = false;
  Future<XFile?> pick(ImageSource from) async {
    try {
      return await ImagePicker().pickImage(
        requestFullMetadata: false,
        source: from,
        maxWidth: 1900,
        maxHeight: 1900,
        imageQuality: 90,
      );
    } on PlatformException catch (e) {
      if (e.code.contains('access') || e.code.contains('permission')) {
        throw BridgeError(
          tr(
            'కెమెరా అనుమతి తనిఖీ చేయండి లేదా గ్యాలరీ ఎంచుకోండి',
            'Check camera access or choose Gallery',
            'कैमरा अनुमति जाँचें या गैलरी चुनें',
          ),
        );
      }
      throw BridgeError(
        tr(
          'కెమెరా అందుబాటులో లేదు. గ్యాలరీ ఎంచుకోండి',
          'Camera unavailable. Choose a gallery image.',
          'कैमरा उपलब्ध नहीं। गैलरी चुनें।',
        ),
      );
    }
  }

  // Android pauses audio when the camera opens. Wait for the spoken cue.
  Future<void> finishPrompt() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    for (var i = 0; i < 100; i++) {
      if (await device.invokeMethod<bool>('speaking') != true) return;
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    await stop();
  }

  final bridge = Bridge();
  Future<String> api(String action, [Map<String, dynamic>? data]) =>
      bridge.call(action, data);
  Future<String> sendFile(File file, bool photo) {
    if (!cloud) throw BridgeError(Msg.unavailable);
    return bridge.upload(file, photo ? 'photo' : 'voice');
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
          'language': language.code,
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
        await device.invokeMethod('speak', {
              'locale': language.code,
              'text': short,
            }) !=
            true) {
      throw BridgeError(Msg.noTts);
    }
  }

  Future<String?> hear(BuildContext context) => _hear(context, false);
  Future<Dictation?> dictate(BuildContext context) async {
    if (!cloud) return null;
    final json = await _hear(context, true);
    return json == null ? null : Dictation.parse(json);
  }

  // Gesture owns the release signal. A cancelled gesture never uploads audio.
  Future<Dictation?> heldMeasurement(
    BuildContext context,
    Completer<bool> end,
    VoidCallback ready,
  ) async {
    await stop();
    if (await device.invokeMethod('permission') != true) {
      if (context.mounted) await settingsHelp(context, Msg.micPermission);
      return null;
    }
    if (!context.mounted || end.isCompleted) return null;
    final timer = Timer(const Duration(seconds: Bridge.seconds), () {
      if (!end.isCompleted) end.complete(true);
    });
    try {
      if (!cloud) {
        final response = device
            .invokeMethod<String>('listen', language.code)
            .then((s) => s, onError: (Object _) => null);
        ready();
        final use = await end.future;
        await device.invokeMethod('endListening', use);
        if (!use) return null;
        final text = await response;
        if (text == null || text.trim().isEmpty) {
          throw BridgeError(Msg.micFailed);
        }
        return Dictation(text, text, false);
      }
      await device.invokeMethod('start');
      final clock = Stopwatch()..start();
      ready();
      final use = await end.future;
      final duration = clock.elapsedMilliseconds;
      final file = File(await device.invokeMethod<String>('finish') ?? '');
      try {
        if (!use || !context.mounted) return null;
        if (duration < 200) throw BridgeError(Msg.micFailed);
        return Dictation.parse(
          await bridge.upload(file, 'dictate', durationMs: duration),
        );
      } finally {
        if (await file.exists()) await file.delete();
      }
    } finally {
      timer.cancel();
    }
  }

  Future<String?> _hear(BuildContext context, bool dictate) async {
    await stop();
    if (await device.invokeMethod('permission') != true) {
      if (context.mounted) await settingsHelp(context, Msg.micPermission);
      return null;
    }
    if (!context.mounted) return null;
    if (!cloud) {
      final waiting = device.invokeMethod<String>('listen', language.code);
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => PopScope(
            canPop: false,
            child: AlertDialog(
              title: Text(Msg.listening),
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
    final recording = Stopwatch()..start();
    final ok = !context.mounted
        ? false
        : await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (_) => PopScope(
              canPop: false,
              child: Listening(
                () async => await device.invokeMethod<int>('peak') ?? 0,
              ),
            ),
          );
    final duration = recording.elapsedMilliseconds;
    final clip = File(await device.invokeMethod('finish'));
    try {
      if (ok == null) {
        throw BridgeError(
          tr(
            'ఏమీ వినిపించలేదు. మళ్లీ చెప్పండి',
            'No speech heard. Try again.',
            'सुनाई नहीं दिया। फिर बोलें।',
          ),
        );
      }
      if (!ok || !context.mounted) return null;
      if (dictate) {
        return await bridge.upload(clip, 'dictate', durationMs: duration);
      }
      return await sendFile(clip, false);
    } finally {
      if (clip.existsSync()) clip.deleteSync();
    }
  }
}

Future<void> readOut(BuildContext c, Assistant ai, String text) async {
  try {
    await ai.say(text);
  } catch (_) {
    if (c.mounted) {
      message(c, Msg.noTts);
    }
  }
}

Future<void> settingsHelp(BuildContext context, String title) async {
  if (await confirm(
    context,
    title,
    tr(
      'సెట్టింగ్స్‌లో అనుమతి ఇవ్వండి లేదా టైప్ చేయండి',
      'Allow access in app settings or continue by typing.',
      'सेटिंग में अनुमति दें या टाइप करें।',
    ),
    action: tr('సెట్టింగ్స్', 'Settings', 'सेटिंग'),
  )) {
    await device.invokeMethod('settings');
  }
}

Future<String?> reviewDictation(BuildContext context, Dictation d) =>
    showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(Msg.check),
        content: SelectableText('${d.evidence}\n\n${Msg.finalHint}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(Msg.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, d.transcript),
            child: Text(tr('అసలు', 'Use original', 'मूल पाठ')),
          ),
          if (!d.degraded && d.text != d.transcript)
            FilledButton(
              onPressed: () => Navigator.pop(c, d.text),
              child: Text(tr('సవరించినది', 'Use cleaned', 'सुधारा पाठ')),
            ),
        ],
      ),
    );
