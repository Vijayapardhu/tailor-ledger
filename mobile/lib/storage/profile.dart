import 'dart:convert';
import 'dart:io';
import '../l10n/language.dart';

class Profile {
  final int zoom;
  static int validZoom(Object? value) =>
      value is int ? value.clamp(90, 120) : 100;
  final String name;
  final Language locale;
  final bool practiced;
  final TeluguFont font;
  const Profile(
    this.name,
    this.locale, {
    this.practiced = false,
    this.zoom = 100,
    this.font = TeluguFont.hind,
  });
  static Future<Profile?> read(Directory dir) async {
    final f = File('${dir.path}/profile.json');
    if (!await f.exists()) return null;
    try {
      final value = jsonDecode(await f.readAsString());
      final name = (value['name'] as String).trim();
      if (name.isEmpty || name.length > 120) return null;
      return Profile(
        name,
        Language.parse(value['language']),
        zoom: validZoom(value['zoom']),
        font: TeluguFont.parse(value['teluguFont']),
        practiced: value['micPractice'] == true,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> save(Directory dir) async {
    final f = File('${dir.path}/profile.tmp');
    await f.writeAsString(
      jsonEncode({
        'name': name,
        'zoom': validZoom(zoom),
        'language': locale.code,
        'micPractice': practiced,
        'teluguFont': font.family,
      }),
      flush: true,
    );
    await f.rename('${dir.path}/profile.json');
  }
}
