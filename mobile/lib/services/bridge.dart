import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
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
  static const configured = String.fromEnvironment(
    'LEDGER_ORIGIN',
    defaultValue: 'http://127.0.0.1:4173',
  );
  static const seconds = 24, maxFile = 6000000, maxText = 1000;
  static Uri validate(String input) {
    final uri = Uri.parse(input);
    if (uri.scheme != 'http' ||
        uri.host != '127.0.0.1' ||
        uri.port < 1024 ||
        uri.port > 65535 ||
        uri.origin != input) {
      throw const FormatException('Use a loopback origin and port');
    }
    return uri;
  }

  Future<String> call(String action, [Map<String, dynamic>? data]) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final origin = validate(configured);
      if (data?['note'] is String && data!['note'].length > maxText) {
        throw BridgeError(
          tr(
            '1000 అక్షరాల వరకు',
            'Use at most 1,000 characters',
            'अधिकतम 1000 अक्षर',
          ),
        );
      }
      final req = await client.openUrl(
        data == null ? 'GET' : 'POST',
        origin.replace(path: '/$action'),
      );
      req.followRedirects = false;
      req.headers.set('origin', origin.origin);
      if (data != null) {
        req.headers.set('content-type', 'application/json');
        req.add(utf8.encode(jsonEncode({'language': language.code, ...data})));
      }
      final response = await req.close().timeout(
        Duration(seconds: action == 'photo' ? 145 : 50),
      );
      final text = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        final reason = switch (response.statusCode) {
          413 => '6 MB',
          422 => tr('మాటలు లేవు', 'No speech', 'आवाज़ नहीं मिली'),
          429 => tr('తర్వాత మళ్ళీ', 'Try later', 'बाद में प्रयास करें'),
          _ => tr('అందుబాటులో లేదు', 'Unavailable', 'उपलब्ध नहीं'),
        };
        throw BridgeError('Sarvam ${response.statusCode} · $reason');
      }
      return text;
    } on BridgeError {
      rethrow;
    } catch (_) {
      throw BridgeError(
        tr(
          'Sarvam కనెక్షన్ లేదు',
          'Cannot reach Sarvam bridge',
          'Sarvam से संपर्क नहीं हुआ',
        ),
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<String> upload(File file, String action, {int? durationMs}) async {
    final length = await file.length();
    if (length < 1 || length > maxFile) {
      throw BridgeError(
        tr(
          'ఖాళీ లేదా 6 MB మించింది',
          'Empty file or over 6 MB',
          'खाली या 6 MB से बड़ी फ़ाइल',
        ),
      );
    }
    final body = await Isolate.run(() {
      final bytes = file.readAsBytesSync();
      return {
        'file': base64Encode(bytes),
        'mime': action == 'photo'
            ? (bytes.first == 137 ? 'image/png' : 'image/jpeg')
            : 'audio/mp4',
        if (action == 'photo') 'diary': true,
        if (durationMs != null) 'durationMs': durationMs,
      };
    });
    return call(action, body);
  }
}
