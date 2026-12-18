import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'benchmark_runner.dart';

void main() {
  for (final entry in workloads.entries) {
    test('CPU benchmark: ${entry.key}, 300 frames', () async {
      final result = await measure(entry.key);
      print('BENCH ${entry.key} ${jsonEncode(result)}');
      // A coarse VM-only tripwire. Browser timers and compiler modes vary.
      if (entry.key == 'sprites' &&
          !const bool.fromEnvironment('dart.library.js_interop')) {
        expect(result['meanUs'], lessThan(40000));
      }
      expect(result['live'], entry.value);
      if (entry.key == 'cascade') expect(result['peakChild'], greaterThan(0));
      expect(result['p99'], greaterThanOrEqualTo(result['p50']!));
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
