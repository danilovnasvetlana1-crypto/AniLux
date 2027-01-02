import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/work.dart';

void main() {
  test('Only released episodes, starting today across a year boundary', () {
    final now = DateTime(2026, 12, 31);
    for (final pace in [1, 3, 5]) {
      final plan = marathonPlan(
        {'ongoing': true, 'episodeCount': 24},
        {'episodesAired': 8, 'duration': 23},
        3,
        pace,
        now,
      )!;
      expect(plan.minutes, 115);
      expect(plan.end, DateTime(2026, 12, 31 + (5 / pace).ceil() - 1));
    }
    expect(
      marathonPlan(
        {'ongoing': true, 'episodeCount': 24},
        {'duration': 23},
        0,
        1,
        now,
      ),
      isNull,
    );
    expect(
      marathonPlan({}, {'status': 'released', 'episodes': 12}, 0, 1, now),
      isNull,
    );
    expect(
      marathonPlan(
        {},
        {'status': 'released', 'episodes': 12, 'duration': 24},
        12,
        1,
        now,
      ),
      isNull,
    );
  });
}
