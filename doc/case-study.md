# From a moving coin counter to Particle Studio

[Watch the effect](https://thize.github.io/particle_studio/showcase.mp4) or [try the live demo](https://thize.github.io/particle_studio/). Choose **Collect to Target**, press **Collect** and watch the counter bounce on arrival. The video shows a separate take with a moving target.

I built the original particle system for a Flutter game. An earlier version powered effects in Magic Sort, which reached over one million downloads across mobile platforms. The game is listed on [iOS](https://apps.apple.com/us/app/magic-sort-water-sort-puzzle/id6481261917) and [Android](https://play.google.com/store/apps/details?id=com.blu.wsp). The download count describes the game. The measurements below come from the open-source engine.

## The first frame matters

A coin can sit still for a moment before it starts flying. My first attempt at a more visible trail solved one problem and introduced another. The streak appeared sooner, but it could also appear behind a stationary coin.

I separated the point where the ribbon attaches to the sprite from the distance the coin has actually traveled. That lets the trail start behind the coin as it moves without inventing a path before takeoff. In the demo, use the **Trails** slider to compare the same effect at 0% and 100% trail coverage.

![Spinning coins following a moving counter](media/collect.gif)

## Where the work goes

The controller advances the effect independently of widget rebuilds. Sub-frame emission accounts for the age of particles born between two updates. That matters when a moving source emits several particles during one frame.

The [renderer](../lib/src/particle_draw.dart) groups compatible sprites by texture and submits typed buffers to `Canvas.drawRawAtlas`. A ribbon needs connected edges and a width that can change along its length. The renderer builds vertices for that geometry and draws them with `Canvas.drawVertices`. Reusing particles and buffers limits allocation pressure. More trail samples still mean more vertices to process.

## What I measured

I ran the [CPU benchmark](../test/benchmark_runner.dart) on an Apple M5 using Flutter 3.50.1. Each sprite workload had 60 warm-up frames and 300 measured frames. The table shows one run of simulation and canvas recording, in milliseconds per frame.

| Live sprites | Median | P95 | P99 |
| ---: | ---: | ---: | ---: |
| 5,000 | 0.446 | 0.638 | 0.893 |
| 10,000 | 0.834 | 1.033 | 1.297 |
| 20,000 | 1.687 | 2.338 | 2.473 |

These are separate sprite workloads. The moving coin effect includes textured sprites and trails. The Performance Playground uses a different scene. Neither the benchmark nor a 60 fps video measures how fast a phone presents frames.

To reproduce the benchmark, run the following command from the repository root.

```sh
flutter test test/particle_benchmark_test.dart --reporter expanded
```

My next measurement would compare the same scene on physical Android and iOS devices in profile mode, recording UI and raster timings separately with trails enabled and disabled.

## Making the effect reusable

I wanted a designer or engineer to be able to change a curve without rebuilding the app. The editor previews changes, supports undo and lets you scrub time. **Export Dart** turns the result into configuration that can be reviewed in a pull request. The app supplies runtime inputs such as a moving widget target.

[Explore the source](https://github.com/thize/particle_studio) or [install Particle Studio](https://pub.dev/packages/particle_studio).
