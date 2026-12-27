import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

typedef Send =
    Future<Map<String, dynamic>> Function(
      String path,
      Map<String, dynamic>? data,
    );

class SarvamHttp {
  final String _key;
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);
  SarvamHttp(this._key);
  void close() => _client.close(force: true);
  Future<Map<String, dynamic>> send(
    String path,
    Map<String, dynamic>? data,
  ) async {
    final uri = Uri.https('api.sarvam.ai', '/$path');
    final request = await _client.openUrl(data == null ? 'GET' : 'POST', uri);
    request.followRedirects = false;
    request.headers.set('api-subscription-key', _key);
    if (data != null) {
      if (data['file'] is Uint8List) {
        final boundary = 'ledger-${Random.secure().nextInt(1 << 32)}';
        request.headers.set(
          'content-type',
          'multipart/form-data; boundary=$boundary',
        );
        final body = multipart(data, boundary);
        request.contentLength = body.length;
        request.add(body);
      } else {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(data)));
      }
    }
    final response = await request.close();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      if (bytes.length + chunk.length > 12000000) throw const FormatException();
      bytes.add(chunk);
    }
    return jsonDecode(utf8.decode(bytes.takeBytes())) as Map<String, dynamic>;
  }

  static Uint8List multipart(Map<String, dynamic> data, String boundary) {
    final bytes = BytesBuilder(copy: false);
    void line(String text) => bytes.add(utf8.encode('$text\r\n'));
    final mime = data['mime'];
    final ext = switch (mime) {
      'audio/mp4' => 'm4a',
      'image/png' => 'png',
      'image/jpeg' => 'jpeg',
      _ => throw const FormatException(),
    };
    line('--$boundary');
    line('Content-Disposition: form-data; name="file"; filename="sample.$ext"');
    line('Content-Type: $mime');
    line('');
    bytes.add(data['file'] as Uint8List);
    line('');
    for (final field in data.entries) {
      if (field.key == 'file' || field.key == 'mime') continue;
      line('--$boundary');
      line('Content-Disposition: form-data; name="${field.key}"');
      line('');
      line(field.value as String);
    }
    line('--$boundary--');
    return bytes.takeBytes();
  }
}
