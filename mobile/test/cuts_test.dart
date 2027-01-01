import 'package:flutter_test/flutter_test.dart';
import '../lib/catalog.dart';

void main() {
  test('Opening jump respects marker, short episodes and missing marks', () {
    expect(openingTarget((31, 111), 35, 1450), 111);
    expect(openingTarget((31, 111), 111, 1450), isNull);
    expect(openingTarget(null, 15, 1450), 105);
    expect(openingTarget(null, 15, 80), isNull);
    expect(ageBand('pg_13'), '13+');
    expect(ageBand('16+'), '16+');
    expect(ageBand('unknown'), isNull);
  });

  test('Only valid chapter boundaries are offered', () {
    expect(
      episodeCuts({
        'opening': {'start': 0, 'stop': 90},
        'ending': {'start': 300, 'stop': 280},
      }),
      {'опенинг': (0, 90)},
    );
    expect(
      episodeCuts({
        'opening': {'stop': null},
        'ending': false,
      }),
      isEmpty,
    );
  });
}
