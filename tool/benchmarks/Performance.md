# Particle Studio performance study

Apple M5 · macOS 27.2.1 · Flutter 3.50.1 · Chrome 159.0.8154.108

## Rendered frames on macOS

A profile build ran in a visible macOS window with Impeller and Metal. Each seeded effect ran in a 400 × 400 logical pixel box for two seconds before sampling four seconds of Flutter frame timings. Frame counts can vary as the framework delivers timings in batches. Each cell shows P50 / P95 / P99 in milliseconds. Frame span includes scheduling and synchronization. The build and raster percentiles cannot be added to reproduce it.

| Particles | Samples | Build | Raster | Total span | Process RSS (MiB) |
|---|---:|---:|---:|---:|---:|
| 2000 | 240 | 1.758 / 2.270 / 2.479 | 0.526 / 0.716 / 0.824 | 2.435 / 3.092 / 3.278 | 122.9 |
| 5000 | 237 | 3.961 / 5.022 / 5.585 | 0.596 / 0.791 / 0.866 | 4.705 / 5.854 / 6.479 | 126.0 |
| 10000 | 244 | 3.906 / 7.422 / 8.497 | 1.206 / 1.784 / 5.826 | 5.351 / 9.613 / 13.662 | 164.5 |
| 20000 | 208 | 13.693 / 21.712 / 36.921 | 2.234 / 3.255 / 5.198 | 16.976 / 38.738 / 49.069 | 184.1 |

The 20k workload exceeded a 16.67 ms frame budget, including at the median in this run. A second instrumented run recorded a median of 8.353 ms and P99 of 54.816 ms at 20k. This variability precludes a sustained 60 FPS claim.

## Memory and collection activity

A separate VM service trace across startup, warm-ups and all four profile workloads recorded 43 Scavenge events and 30 MarkSweep events. The largest sampled Dart heap usage was 34.48 MiB. Polling every 500 ms can miss peaks. RSS includes the runtime and engine. The trace covers the entire application and cannot attribute allocations to individual operations. No zero-GC claim is supported.

## CPU benchmark

Each workload uses 60 warm-up frames and 300 measured frames at a simulated 16 ms interval. All numbers below are milliseconds. Two separate stopwatch readings split particle simulation and picture recording. Recorded pictures were disposed without rasterization. The browser runs used local release bundles in headless Chrome. They exclude GPU presentation and have different timer resolution from the native runs.

The first four workloads use 2,000, 5,000, 10,000 and 20,000 particles, gravity, procedural noise, a color gradient and lifetime scaling. Ribbons uses 1,000 particles with 320 ms trails and no minimum point distance. Cascade uses 500 primary particles with birth and death emitters and a second generation of death effects. The primary and nested systems together reached 2,692 particles in the native test.

The macOS profile and release tables use the median of three runs for each metric. Browser tables show one run each. The CSV also includes test-mode runs and individual native measurements. These measurements are local observations, not cross-device guarantees.

### macOS release

| Workload | Simulation | Record | Mean | P50 | P95 | P99 | Max |
|---|---:|---:|---:|---:|---:|---:|---:|
| sprites | 0.314 | 0.071 | 0.384 | 0.354 | 0.477 | 0.480 | 0.482 |
| 5k | 0.815 | 0.169 | 0.980 | 0.978 | 1.189 | 1.468 | 2.821 |
| 10k | 1.796 | 0.412 | 2.207 | 1.982 | 3.528 | 4.345 | 11.211 |
| 20k | 4.879 | 1.185 | 6.064 | 5.301 | 9.518 | 14.810 | 25.666 |
| ribbons | 0.182 | 2.742 | 2.924 | 2.981 | 4.140 | 5.106 | 5.228 |
| cascade | 0.206 | 0.045 | 0.252 | 0.205 | 0.404 | 0.453 | 2.173 |

### macOS profile

| Workload | Simulation | Record | Mean | P50 | P95 | P99 | Max |
|---|---:|---:|---:|---:|---:|---:|---:|
| sprites | 0.404 | 0.086 | 0.491 | 0.463 | 0.641 | 0.683 | 0.687 |
| 5k | 1.135 | 0.276 | 1.411 | 1.256 | 2.332 | 4.133 | 4.929 |
| 10k | 2.164 | 0.458 | 2.622 | 2.472 | 3.064 | 3.707 | 14.547 |
| 20k | 6.443 | 1.739 | 8.182 | 7.425 | 14.222 | 21.694 | 33.566 |
| ribbons | 0.275 | 3.844 | 4.126 | 4.065 | 5.230 | 5.469 | 11.027 |
| cascade | 0.291 | 0.058 | 0.349 | 0.272 | 0.553 | 1.488 | 3.339 |

### Chrome JS release

| Workload | Simulation | Record | Mean | P50 | P95 | P99 | Max |
|---|---:|---:|---:|---:|---:|---:|---:|
| sprites | 1.017 | 0.124 | 1.141 | 1.064 | 1.395 | 1.729 | 3.199 |
| 5k | 2.457 | 0.273 | 2.730 | 2.576 | 3.250 | 3.771 | 4.220 |
| 10k | 4.861 | 0.623 | 5.484 | 5.181 | 6.694 | 8.105 | 8.885 |
| 20k | 9.981 | 2.017 | 11.998 | 11.560 | 14.185 | 16.055 | 23.434 |
| ribbons | 0.684 | 5.518 | 6.202 | 6.229 | 7.475 | 7.965 | 11.186 |
| cascade | 0.507 | 0.088 | 0.595 | 0.460 | 1.135 | 1.279 | 3.676 |

### Chrome Wasm release

| Workload | Simulation | Record | Mean | P50 | P95 | P99 | Max |
|---|---:|---:|---:|---:|---:|---:|---:|
| sprites | 0.605 | 0.242 | 0.847 | 0.754 | 1.314 | 1.835 | 2.299 |
| 5k | 1.147 | 0.386 | 1.533 | 1.396 | 2.156 | 3.619 | 5.439 |
| 10k | 2.516 | 0.787 | 3.302 | 3.000 | 5.314 | 6.740 | 12.490 |
| 20k | 7.823 | 1.728 | 9.551 | 9.300 | 13.305 | 15.185 | 17.724 |
| ribbons | 0.356 | 5.582 | 5.938 | 6.055 | 7.170 | 8.190 | 8.741 |
| cascade | 0.266 | 0.116 | 0.382 | 0.289 | 0.766 | 1.109 | 2.774 |

## Reproduction

From the package root run `flutter test test/particle_benchmark_test.dart -r expanded`. Add `--platform chrome` for the JavaScript test runner or `--platform chrome --wasm` for the WebAssembly test runner. For compiled runs, use the accompanying benchmark hosts. Keep the macOS window visible during timing runs and compare like-for-like build modes. The editor and its performance monitor are excluded.

### Compiled benchmark hosts

From the Particle Studio repository root, create a disposable Flutter app on macOS. The new app points to the local checkout. Run each build separately. The CPU hosts emit JSON records prefixed with `BENCH`. The frame host prints `FRAME` records for build, raster and total span in microseconds. Display refresh, window visibility and concurrent workloads affect scheduling.

```sh
root="$(pwd)"
host="$(mktemp -d)/studio_bench"
flutter create --platforms macos,web,android,ios --project-name studio_bench "$host"
mkdir -p "$host/tool/benchmarks"
cp tool/benchmarks/*.dart "$host/tool/benchmarks/"
cp test/benchmark_runner.dart "$host/test/"
cd "$host"
flutter pub add "particle_studio:{path: '$root'}"
flutter run -d macos --release -t tool/benchmarks/native.dart
flutter run -d macos --profile -t tool/benchmarks/native.dart
flutter run -d macos --profile -t tool/benchmarks/frames.dart
flutter build web --release --no-web-resources-cdn -t tool/benchmarks/web.dart
```

Serve the web build on localhost and check the Chrome console. Repeat the last build with `--wasm` and reload. Confirm the console prints `MODE wasm=true` before using the result. The browser test runner can report duplicate console records. Count each scenario once.

The native CPU benchmark uses a synchronous loop. The frame host uses the Flutter scheduler. For the recorded frame run, the macOS window was kept in front and sized to 420 × 420 points. A hidden or covered window can suppress frame callbacks.
