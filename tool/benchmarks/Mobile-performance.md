# Particle Studio · Mobile performance pass

## CPU comparison on Apple M5

Baseline commit `b26c5cc` and optimized engine, both in macOS ARM64 release mode, Flutter 3.50.1. The two runs were sequential, optimized first, after the emulator and simulator shut down. These are CPU measurements on the Mac. They cannot predict device frame rates, heat or battery consumption.

Each run advances by 16 ms per frame for 60 warm-up and 300 measured frames. The stopwatch covers simulation and picture recording. It excludes rasterization and presentation. The table shows the median across three runs, except the desktop-only 30k–100k stress cases, which ran once per build. P99 columns show the median of per-run P99 values. Negative savings indicate a slowdown.

| Workload | Before mean (ms) | After mean (ms) | Time saved | Before P99 (ms) | After P99 (ms) |
|---|---:|---:|---:|---:|---:|
| sprites | 0.363 | 0.250 | 31.1% | 0.425 | 0.358 |
| 5k | 0.904 | 0.606 | 33.0% | 1.085 | 0.798 |
| 10k | 1.869 | 1.259 | 32.7% | 2.591 | 1.768 |
| 20k | 5.180 | 2.460 | 52.5% | 9.006 | 3.512 |
| ribbons | 2.856 | 1.266 | 55.7% | 3.207 | 1.461 |
| cascade | 0.269 | 0.206 | 23.5% | 1.066 | 0.482 |
| 30k | 8.402 | 4.302 | 48.8% | 13.444 | 12.562 |
| 50k | 20.073 | 8.870 | 55.8% | 40.128 | 13.286 |
| 100k | 43.648 | 19.293 | 55.8% | 66.225 | 24.485 |

Sprites starts at 2,000 particles. The other numbered cases use the same seeded emission, noise, gravity, size and fade settings. Ribbons runs 1,000 trails with a 320 ms lifetime. Cascade has 500 primary particles plus nested birth and death emitters. RSS in the CSV is a point-in-time measure for the entire process and is affected by earlier runs and garbage collection.

## Android and iOS validation

The benchmark host compiled in release mode for Android ARM64 and iOS ARM64 (unsigned). Debug smoke runs on an Android API 37 ARM64 emulator and an iPhone 17 simulator running iOS 27.2 completed the four configured workloads. Both reached 500 sprites, 2,000 sprites, 1,000 ribbons and 5,000 directional quads. The emulator used software graphics. No physical devices were used.

## Reproduction

Run `flutter test test/mobile_rendering_test.dart` for culling, fades, index boundaries, pressure handling and recycling. Run `flutter test test/particle_benchmark_test.dart -r expanded` for the standard VM workloads. Add `--dart-define=STRESS=true` on a desktop with spare memory for the three extreme cases.

For compiled builds, use the disposable host recipe in `tool/benchmarks/Performance.md`. Include the new mobile entry point and create the host for Android and iOS as well. For CPU comparisons, build the native entry point in release with `--dart-define=STRESS=true`. The same stress runner needs to be copied to the baseline checkout.

The mobile entry point at `tool/benchmarks/mobile.dart` prints Flutter frame timings for each load. Use `--dart-define=SMOKE=true` with virtual devices. It limits the run to four short functional checks. For later physical profiling use profile mode without that flag. Record refresh rate, thermal conditions and screen resolution for each phone. Compare build, raster and total frame span separately.

## Integration notes

Sprite culling is opt-in. Supply `ParticleImage(cullRect: localViewport, particlesData: systems)` only when the visible viewport is known in the emitter's local coordinate space. A widget can emit outside its layout box. The renderer retains trails, projected 3D quads and simulation events independent of the viewport. Zero-alpha sprites skip rendering.

Widgets respond to memory pressure automatically. Direct users of `ParticleEmitter` can call `trimMemory()` to release idle particles and staging buffers while preserving live state. Shared textures remain the responsibility of the caller. This trades some growth work on the next frame for a smaller retained footprint.
