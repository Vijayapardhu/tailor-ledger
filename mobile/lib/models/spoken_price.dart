import 'order.dart';

/// Parse one complete utterance. Never pick one number out of a list.
String? spokenPrice(String raw) {
  var s = digits(raw.toLowerCase().trim())
      .replaceFirst(RegExp(r'[.!।,]$'), '')
      .trim()
      .replaceFirst(
        RegExp(
          r'^(?:(?:total price|total|price|మొత్తం ధర|మొత్తం|ధర|ప్రైస్|कीमत|कुल कीमत|कुल)(?:\s+is)?[\s:]+)?(?:₹|rs\.?|inr|రూ\.?|रु\.?|rupees?)?\s*',
        ),
        '',
      )
      .replaceFirst(
        RegExp(
          r'\s*(?:/-|rupees?|rs|inr|రూపాయలు|రూపాయలే|రూపాయి|రూ|रुपये|रुपए|रुपया)(?: మాత్రమే| only| है)?$',
        ),
        '',
      )
      .trim();
  if (RegExp(
    r'^(?:\d{1,3}(?:,\d{3})+|\d{1,2}(?:,\d{2})+,\d{3})(?:\.\d{1,2})?$',
  ).hasMatch(s)) {
    s = s.replaceAll(',', '');
  }
  final paise = amount(s);
  if (paise != null) return rupees(paise);
  const small = {
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
    'ఒక': 1,
    'ఒకటి': 1,
    'రెండు': 2,

    'మూడు': 3,
    'నాలుగు': 4,
    'ఐదు': 5,
    'అయిదు': 5,
    'ఆరు': 6,
    'ఏడు': 7,
    'ఎనిమిది': 8,
    'తొమ్మిది': 9,
    'పది': 10,
    'ఇరవై': 20,
    'ముప్పై': 30,
    'నలభై': 40,
    'యాభై': 50,
    'యాబై': 50,
    'అరవై': 60,
    'డెబ్బై': 70,
    'ఎనభై': 80,
    'తొంభై': 90,
    'एक': 1,
    'दो': 2,
    'तीन': 3,
    'चार': 4,
    'पाँच': 5,
    'पांच': 5,
    'छह': 6,
    'सात': 7,
    'आठ': 8,
    'नौ': 9,
    'दस': 10,
    'बीस': 20,
    'पचास': 50,
    'ఫైవ్': 5,
    'సిక్స్': 6,
    'ఫోర్': 4,
    'త్రీ': 3,
    'టూ': 2,
    'వన్': 1,
    'సెవెన్': 7,
    'ఎయిట్': 8,
    'నైన్': 9,
    'ఫిఫ్టీ': 50,
  };
  s = s
      .replaceAll('ఐదొందలు', 'ఐదు వందలు')
      .replaceAll('ఆరొందల', 'ఆరు వందల')
      .replaceAll('ఏడొందల', 'ఏడు వందల')
      .replaceAll('నాలుగొందల', 'నాలుగు వందల')
      .replaceAll('రెండువందల', 'రెండు వందల')
      .replaceAll('రెండొందల', 'రెండు వందల')
      .replaceAll('మూడొందల', 'మూడు వందల')
      .replaceAll('ఐదొందల', 'ఐదు వందల')
      .replaceAllMapped(RegExp(r'(వందలు|వందల|వేలు|వేల)'), (m) => ' ${m[0]} ')
      .replaceAll(RegExp(r'(?<=[a-z])-(?=[a-z])'), ' ');
  final words = s.trim().split(RegExp(r'\s+'));
  int sum = 0, lastScale = 10000;
  int? pending;
  for (var i = 0; i < words.length; i++) {
    final w = words[i];
    if (w == 'and' &&
        sum > 0 &&
        pending == null &&
        i + 1 < words.length &&
        words[i - 1] != 'and') {
      continue;
    }
    final scale = switch (w) {
      'వెయ్యి' ||
      'వేయి' ||
      'వేలు' ||
      'వేల' ||
      'thousand' ||
      'हजार' ||
      'हज़ार' => 1000,
      'వంద' || 'వందలు' || 'వందల' || 'hundred' || 'హండ్రెడ్' || 'सौ' => 100,
      _ => 0,
    };
    if (scale > 0) {
      if (scale >= lastScale ||
          pending == null &&
              !(i == 0 &&
                  ['వెయ్యి', 'వేయి', 'వంద', 'सौ', 'हजार'].contains(w))) {
        return null;
      }
      if ((pending ?? 1) > 9 && scale == 100) return null;
      sum += (pending ?? 1) * scale;
      lastScale = scale;
      pending = null;
      continue;
    }
    final n =
        small[w] ??
        (RegExp(r'^[1-9]\d{0,2}$').hasMatch(w) ? int.parse(w) : null);
    if (n == null) return null;
    if (pending != null) {
      if (!small.containsKey(words[i - 1]) ||
          pending < 20 ||
          pending >= 100 ||
          pending % 10 != 0 ||
          n >= 10 ||
          !small.containsKey(w)) {
        return null;
      }
      pending += n;
    } else {
      pending = n;
    }
  }
  if ((pending ?? 0) >= lastScale) return null;
  final total = sum + (pending ?? 0);
  return total > 0 ? '$total' : null;
}
