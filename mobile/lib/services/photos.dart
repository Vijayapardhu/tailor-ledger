import 'dart:io';
import 'dart:convert';
import '../l10n/messages.dart';
import '../models/diary.dart';
import 'assistant.dart';

class PhotoReading {
  final String raw, suggestion, source, warning;
  final String lettering;
  PhotoReading(
    this.raw,
    this.suggestion,
    this.source,
    this.warning, {
    this.lettering = '',
  });
  String withLetters(String description) =>
      [description, lettering].where((s) => s.isNotEmpty).join(' · ');
}

String colour(String key) => switch (key) {
  'white' => tr('తెలుపు', 'white', 'सफ़ेद'),
  'pink' => tr('గులాబీ', 'pink', 'गुलाबी'),
  'red' => tr('ఎరుపు', 'red', 'लाल'),
  'blue' => tr('నీలం', 'blue', 'नीला'),
  'cyan' => tr('ఆకాశ నీలం', 'sky blue', 'आसमानी'),
  'yellow' => tr('పసుపు', 'yellow', 'पीला'),
  'orange' => tr('నారింజ', 'orange', 'नारंगी'),
  'green' => tr('ఆకుపచ్చ', 'green', 'हरा'),
  'brown' => tr('గోధుమ', 'brown', 'भूरा'),
  'purple' => tr('ఊదా', 'purple', 'बैंगनी'),
  'grey' => tr('బూడిద', 'grey', 'स्लेटी'),
  'black' => tr('నలుపు', 'black', 'काला'),
  _ => key,
};

Future<PhotoReading> readPhoto(Assistant ai, String path, bool bag) async {
  if (bag) {
    final scan = await device.invokeListMethod<String>('scan', path);
    if (scan == null || (scan.length != 3 && scan.length != 4)) {
      throw BridgeError(Msg.retry);
    }
    final shop = shopName(scan[1], scan.length == 4 ? scan[3] : '');
    if (shop.isNotEmpty) {
      final name = tr('$shop కవర్', '$shop cover', '$shop का कवर');
      final description = [
        name,
        colour(scan[0]),
      ].where((s) => s.isNotEmpty).join(' · ');
      return PhotoReading(
        description,
        description,
        Msg.shadeSource,
        Msg.compare,
      );
    }
    final value = [
      colour(scan[0]),
      if (scan[2] == 'stars')
        tr('నక్షత్రాల డిజైన్', 'star pattern', 'सितारों का डिज़ाइन'),
      if (scan[2] == 'dots')
        tr('చుక్కల డిజైన్', 'dot pattern', 'बिंदियों का डिज़ाइन'),
    ].where((e) => e.isNotEmpty).join(' · ');
    return PhotoReading(
      value,
      value,
      Msg.shadeSource,
      [
        if (scan[0].isEmpty) Msg.shadeUnknown,
        if (scan[2].isEmpty)
          tr(
            'డిజైన్ ఉంటే చెప్పండి.',
            'Describe any missing pattern.',
            'छूटा हुआ डिज़ाइन बोलें।',
          ),
        Msg.compare,
      ].join(' '),
      lettering: scan[1].trim(),
    );
  }
  // A Latin print recognizer cannot separate handwriting from a diary.
  // Keep the image available for dictation or manual entry instead.
  if (!ai.cloud) return PhotoReading('', '', Msg.local, Msg.missingSizes);
  final response = jsonDecode(await ai.sendFile(File(path), true));
  final diary = Diary.parse(response);
  final warning = tr(
    'చేతిరాత అంచనా. గుర్తులు, భిన్నాలు, యూనిట్లు సరిచూడండి.',
    'Handwriting estimate. Verify shorthand, fractions and units.',
    'लिखावट का अनुमान। संकेत, भिन्न और इकाइयाँ जाँचें।',
  );
  return PhotoReading(
    diary.text,
    diary.expanded,
    'Document AI',
    diary.uncertain ? '$warning ${Msg.ambiguous}' : warning,
  );
}

// Require a prominent logo and an observed shop descriptor. Never read the
// address block, a list of branches, a slogan or an isolated OCR token aloud.
String shopName(String logo, String lines) {
  String compact(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s®™]'), '');
  final print = compact(lines);
  final base = logo
      .replaceAll(RegExp(r'[®™]'), '')
      .trim()
      .replaceFirst(RegExp(r'\s*shopping\s*mall\s*$', caseSensitive: false), '')
      .trim();
  if (!RegExp(r'^[a-zA-Z]{2,16}(?: [a-zA-Z]{2,14})?$').hasMatch(base)) {
    return '';
  }
  final key = compact(base);
  if (!print.contains(key) ||
      !print.contains('shoppingmall') ||
      key == 'shoppingmall') {
    return '';
  }
  if (!lines
      .split('\n')
      .any((l) => [key, '${key}shoppingmall'].contains(compact(l)))) {
    return '';
  }
  final label = base
      .split(' ')
      .map(
        (s) => s.length <= 3
            ? s
            : s[0].toUpperCase() + s.substring(1).toLowerCase(),
      )
      .join(' ');
  return '$label Shopping Mall';
}
