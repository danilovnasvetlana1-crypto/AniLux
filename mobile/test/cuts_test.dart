import 'package:flutter_test/flutter_test.dart';
import '../lib/catalog.dart';

void main() {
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
