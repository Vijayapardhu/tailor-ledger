import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/models/spoken_price.dart';

void main() {
  test('short price utterances preserve currency, decimals and scripts', () {
    for (final e in {
      '500': '500',
      '₹ 1,250.50.': '1250.50',
      'ధర ౫౦౦ రూపాయలు.': '500',
      'ఐదు వందలు': '500',
      'నాలుగొందలు': '400',
      'ఐదొందలు': '500',
      'ఐదొందల యాభై': '550',
      'వెయ్యి రూపాయలు': '1000',
      'price is five hundred and fifty rupees': '550',
      'पाँच सौ रुपये': '500',
      'कीमत ५०० रुपये।': '500',
      'రూ. 650/-': '650',
      '1,25,000': '125000',
    }.entries) {
      expect(spokenPrice(e.key), e.value, reason: e.key);
    }
  });
  test('unclear or mixed amounts are never guessed', () {
    for (final s in [
      '',
      '500 or 600',
      '500 600',
      '₹500?',
      'price 500 paid 200',
      '500,50',
      '-500',
      'five hundred six hundred',
      '500.555',
      'shoulder 33',
      '500 fifty',
    ]) {
      expect(spokenPrice(s), isNull, reason: s);
    }
  });
}
