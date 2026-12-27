import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/services/bridge.dart';
import 'package:tailor_book/services/sarvam_http.dart';

void main() {
  test(
    'disconnected sessions and oversized input fail before transport',
    () async {
      final client = Bridge();
      expect(Bridge.validKey('bad\ninput'), false);
      client.disconnect();
      await expectLater(
        client.call('speak', {'note': 'sample'}),
        throwsA(isA<BridgeError>()),
      );
      var calls = 0;
      final mock = Bridge.forTest((p, d) async {
        calls++;
        return {};
      });
      await expectLater(
        mock.call('question', {'note': 'a' * 1001}),
        throwsA(isA<BridgeError>()),
      );
      await expectLater(
        mock.upload(File('unused'), 'dictate', durationMs: 30001),
        throwsA(isA<BridgeError>()),
      );
      expect(calls, 0);
    },
  );
  test('multipart audio, dictation source and degraded cleanup', () async {
    final dir = Directory.systemTemp.createTempSync('clip');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/sample.m4a')..writeAsBytesSync([1, 2, 3]);
    final client = Bridge.forTest((path, data) async {
      final body = utf8.decode(SarvamHttp.multipart(data!, 'boundary'));
      expect(body, contains('filename="sample.m4a"'));
      expect(body, contains('language_code'));
      expect(body, endsWith('--boundary--\r\n'));
      if (path == 'speech-to-text') {
        expect(data['model'], 'saaras:v4');
      } else {
        expect(path, 'v2/dictate');
      }
      return {'transcript': 'shoulder 33', 'text': '3', 'degraded': true};
    });
    expect(await client.upload(file, 'voice'), 'shoulder 33');
    expect(
      Dictation.parse(
        await client.upload(file, 'dictate', durationMs: 1200),
      ).text,
      'shoulder 33',
    );
  });
  test('diary job preserves uncertain pen strokes', () async {
    final client = Bridge.forTest((path, data) async {
      if (path.endsWith('/extract')) {
        expect(data!['instructions'], contains('printed'));
        return {'job_id': 'test-1'};
      }
      if (path.endsWith('/status')) return {'status': 'completed'};
      return {
        'result': {
          'lines': ['sho 14', 'luu 32?'],
          'ambiguous': false,
        },
      };
    });
    final result = jsonDecode(
      await client.call('photo', {'file': Uint8List(1)}),
    );
    expect(result['uncertain'], true);
    expect(result['text'], 'sho 14\nluu 32?');
  });
  test('105B rejects invented fields and keeps pronoun scope local', () async {
    Map answer = {'name': 'Meera', 'total': '900'};
    final client = Bridge.forTest((path, data) async {
      expect(path, 'v1/chat/completions');
      expect(data!['model'], 'sarvam-105b-conversations');
      return {
        'choices': [
          {
            'message': {'content': jsonEncode(answer)},
          },
        ],
      };
    });
    final result = jsonDecode(
      await client.call('draft', {'note': 'Meera blouse'}),
    );
    expect(result['fields'], {'name': 'Meera'});
    expect(result['rejected'], true);
    answer = {'topic': 'bag', 'scope': 'book', 'subject': ''};
    expect(
      jsonDecode(await client.call('question', {'note': 'her bag'}))['scope'],
      'follow',
    );
    answer = {'topic': 'bag', 'scope': 'named', 'subject': 'Unknown'};
    await expectLater(
      client.call('question', {'note': 'Meera bag'}),
      throwsA(isA<BridgeError>()),
    );
  });
  test('Mayura, Bulbul and sanitized provider failures', () async {
    final client = Bridge.forTest((path, data) async {
      if (path == 'translate') return {'translated_text': 'bag'};
      if (path == 'text-to-speech') {
        return {
          'audios': ['AQ=='],
        };
      }
      throw const HttpException('HTTP 401');
    });
    expect(await client.call('translate', {'note': 'కవర్'}), 'bag');
    expect(await client.call('speak', {'note': 'bag'}), 'AQ==');
    await expectLater(
      client.call('voice'),
      throwsA(
        isA<BridgeError>().having((e) => e.message, 'status', contains('401')),
      ),
    );
  });
}
