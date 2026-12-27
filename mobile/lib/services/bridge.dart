import 'dart:convert';
import 'dart:io';
import 'sarvam_http.dart';
import 'sarvam_models.dart';
import '../l10n/language.dart';

class BridgeError implements Exception {
  final String message;
  BridgeError(this.message);
  @override
  String toString() => message;
}

class Dictation {
  final String transcript, text;
  final bool degraded;
  Dictation(this.transcript, this.text, this.degraded);
  factory Dictation.parse(String json) {
    final data = jsonDecode(json);
    final raw = data['transcript'];
    if (raw is! String || raw.trim().isEmpty) {
      throw BridgeError(
        tr('మాటలు వినపడలేదు', 'No speech detected', 'आवाज़ नहीं मिली'),
      );
    }
    final cleaned = data['text'];
    final degraded =
        data['degraded'] != false ||
        cleaned is! String ||
        cleaned.trim().isEmpty;
    return Dictation(raw, degraded ? raw : cleaned, degraded);
  }
  String get evidence =>
      'Dictate · ${tr('అసలు', 'Original', 'मूल')}\n$transcript\n${degraded ? tr('సవరణ అందుబాటులో లేదు', 'Cleanup unavailable', 'सुधार उपलब्ध नहीं') : tr('సవరించినది', 'Cleaned', 'सुधारा')}\n$text';
}

class Bridge {
  static const seconds = 24, maxFile = 6000000, maxText = 1000;
  String? _key;
  final Send? _test;
  final Duration interval;
  final _active = <SarvamHttp>{};
  Bridge() : _test = null, interval = const Duration(seconds: 3);
  Bridge.forTest(Send send) : _test = send, interval = Duration.zero;
  static bool validKey(String key) =>
      RegExp(r'^[!-~]{8,512}$').hasMatch(key.trim());
  void connect(String key) {
    if (!validKey(key)) throw const FormatException();
    disconnect();
    _key = key.trim();
  }

  void disconnect() {
    _key = null;
    for (final client in _active) {
      client.close();
    }
    _active.clear();
  }

  Future<String> call(String action, [Map<String, dynamic>? data]) async {
    if (_key == null && _test == null) throw BridgeError('Sarvam · API key');
    final client = _test == null ? SarvamHttp(_key!) : null;
    if (client != null) _active.add(client);
    try {
      return await _request(
        _test ?? client!.send,
        action,
        data ?? {},
      ).timeout(Duration(seconds: action == 'photo' ? 145 : 50));
    } on HttpException catch (e) {
      final code = RegExp(r'^HTTP (\d{3})$').firstMatch(e.message)?.group(1);
      throw BridgeError(
        'Sarvam ${code ?? ''} · ${code == '401' || code == '403' ? 'API key' : tr('మళ్లీ ప్రయత్నించండి', 'Try again', 'फिर प्रयास करें')}',
      );
    } catch (_) {
      throw BridgeError(
        tr(
          'Sarvam నుంచి ఫలితం రాలేదు. ఇంటర్నెట్, కీ తనిఖీ చేయండి.',
          'No Sarvam result. Check internet, key and input.',
          'Sarvam से जवाब नहीं मिला। इंटरनेट और कुंजी जाँचें।',
        ),
      );
    } finally {
      client?.close();
      _active.remove(client);
    }
  }

  Future<String> _request(
    Send send,
    String action,
    Map<String, dynamic> data,
  ) async {
    final lang = data['language'] as String? ?? language.code;
    if (!Language.values.any((v) => v.code == lang)) {
      throw const FormatException();
    }
    String valid(dynamic v) {
      if (v is! String || v.trim().isEmpty) throw const FormatException();
      return v;
    }

    if (action == 'photo') return diary(send, data, interval);
    if (action == 'dictate') {
      final r = await send('v2/dictate', {...data, 'language_code': lang});
      final raw = valid(r['transcript']);
      final text = r['text'];
      final degraded =
          r['degraded'] == true || text is! String || text.trim().isEmpty;
      return jsonEncode({
        'transcript': raw,
        'text': degraded ? raw : text,
        'degraded': degraded,
      });
    }
    if (action == 'voice') {
      return valid(
        (await send('speech-to-text', {
          ...data,
          'model': 'saaras:v4',
          'mode': 'transcribe',
          'language_code': lang,
        }))['transcript'],
      );
    }
    final note = valid(data['note']);
    if (note.length > maxText) throw const FormatException();
    if (action == 'draft' || action == 'question') {
      return classifyOrDraft(send, action, note, lang, data);
    }
    if (action == 'translate') {
      return valid(
        (await send('translate', {
          'model': 'mayura:v1',
          'source_language_code': 'auto',
          'target_language_code': lang,
          'input': note,
        }))['translated_text'],
      );
    }
    if (action == 'speak') {
      return valid(
        (await send('text-to-speech', {
          'model': 'bulbul:v3',
          'target_language_code': lang,
          'text': note,
        }))['audios'][0],
      );
    }
    throw const FormatException();
  }

  Future<String> upload(File file, String action, {int? durationMs}) async {
    if (action == 'dictate' &&
        (durationMs == null || durationMs < 1 || durationMs > 30000)) {
      throw BridgeError('Dictate · 30 s');
    }
    final length = await file.length();
    if (length < 1 || length > maxFile) throw BridgeError('Sarvam · 6 MB');
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxFile) {
      throw BridgeError('Sarvam · 6 MB');
    }
    return call(action, {
      'file': bytes,
      'mime': action == 'photo'
          ? (bytes.first == 137 ? 'image/png' : 'image/jpeg')
          : 'audio/mp4',
    });
  }
}
