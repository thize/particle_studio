# Contributing to Particle Studio

Open an issue before a large API change. For a fix, start from a fresh branch off main and add a small test that reproduces the problem.

## Local checks

CI uses Flutter 3.50.1. From the repository root, run these commands.

```sh
flutter pub get
(cd example && flutter pub get)
dart format lib test example/lib example/test
dart analyze --fatal-infos
flutter test
(cd example && flutter test)
(cd example && flutter build web --release --base-href /particle_studio/)
```

Editor golden comparisons run on macOS. The hosted macOS runner uses its own pixel references with `--dart-define=HOSTED_MACOS_GOLDENS=true`. Linux uses a dedicated reference for the fountain. All comparisons are exact. Inspect any changed pixels before updating a baseline. For rendering bugs include the device, renderer, pixel ratio, asset dimensions and random seed.

## Measuring performance

Run `flutter test test/particle_benchmark_test.dart --reporter expanded` before and after the change on the same machine. Compare median and tail latencies. Report the Flutter version and workload. Use a physical device in profile mode to measure presentation and GPU timing.

## Pull requests

Keep each change focused. Document new public members in English, update their examples and mention any migration steps. Include only assets that can be redistributed under the project license.
