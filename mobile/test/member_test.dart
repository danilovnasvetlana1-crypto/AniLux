import 'package:anilux/member.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Founder boundaries', () {
    for (final i in [0, 1, 499, 500, 501]) {
      expect(founder({'place': i}), i >= 1 && i <= 500);
    }
  });
  test('Only complete minutes count and level changes at 100', () {
    final m = {'days': 1, 'seconds': 1079};
    expect(points(m), 95);
    m['seconds'] = 1080;
    expect(points(m), 100);
    expect(milestones(m).length, 30);
    expect(milestones(m).where((g) => g.$2 >= g.$3).length, 4);
  });
  test('Seeking and paused playback earn nothing', () {
    final w = WatchMeter();
    w.sample(0, true, 1);
    w.sample(600000, true, 1);
    w.sample(601000, false, 1);
    w.sample(602000, true, 1);
    expect(w.pending, 0);
  });
}
