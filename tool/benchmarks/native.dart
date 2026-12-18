import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';
import '../../test/benchmark_runner.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  for (int i = 0; i < 3; i++) {
    for (final name in workloads.keys) {
      // Keep extreme loads separate from normal repeated samples.
      if (i > 0 && workloads[name]! > 20000) continue;
      stdout.writeln(
        'BENCH $name ${jsonEncode(await measure(name))} RSS ${ProcessInfo.currentRss}',
      );
    }
  }
  await stdout.flush();
  exit(0);
}
