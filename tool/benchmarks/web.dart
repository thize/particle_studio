import 'dart:convert';
import 'package:flutter/widgets.dart';
import '../../test/benchmark_runner.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  print('MODE wasm=${const bool.fromEnvironment("dart.tool.dart2wasm")}');
  for (final name in workloads.keys) {
    print('BENCH $name ${jsonEncode(await measure(name))}');
  }
  print('DONEBENCH');
}
