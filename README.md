[![Particle Studio — a Flutter logo surrounded by yellow, pink and blue confetti](https://raw.githubusercontent.com/thize/particle_studio/v0.1.0/doc/media/cover.png)](https://thize.github.io/particle_studio/showcase.mp4)

**[Watch the 30-second showcase](https://thize.github.io/particle_studio/showcase.mp4)** · 1080p · 60 fps · No audio

# Particle Studio

[![pub package](https://img.shields.io/pub/v/particle_studio.svg)](https://pub.dev/packages/particle_studio)
[![CI](https://github.com/thize/particle_studio/actions/workflows/ci.yml/badge.svg)](https://github.com/thize/particle_studio/actions/workflows/ci.yml)
[![Flutter](https://img.shields.io/badge/Flutter-2D_particles-02569B)](https://flutter.dev)
![Dart SDK](https://img.shields.io/badge/Dart-%5E3.8.0-0175C2)
[![License: MIT](https://img.shields.io/badge/license-MIT-ffcf24)](LICENSE)

Design a particle effect on a live Flutter canvas, tune its motion in the inspector, then copy the Dart into your app. Use a single widget for a button burst or layer several emitters for a firework that leaves a trail and explodes into sparks.

An earlier version of the engine powered effects in **Magic Sort**, a Flutter game with **1M+ downloads** across [iOS](https://apps.apple.com/us/app/magic-sort-water-sort-puzzle/id6481261917) and [Android](https://play.google.com/store/apps/details?id=com.blu.wsp). [Read the engineering case study](https://github.com/thize/particle_studio/blob/main/doc/case-study.md).

<p align="center"><img src="https://raw.githubusercontent.com/thize/particle_studio/v0.1.0/doc/media/confetti.gif" width="32%" alt="Two confetti bursts falling under gravity"> <img src="https://raw.githubusercontent.com/thize/particle_studio/v0.1.0/doc/media/fireworks.gif" width="32%" alt="Fireworks exploding into trails of light"> <img src="https://raw.githubusercontent.com/thize/particle_studio/v0.1.0/doc/media/collect.gif" width="32%" alt="Coins following a moving counter with golden trails"></p>

**[Live demo](https://thize.github.io/particle_studio/)** · [Run locally](#run-the-showcase) · [Quick start](#quick-start) · [Visual editor](#visual-editor) · [Performance](#performance)

## Run the showcase

From the repository root, use a Flutter SDK that includes Dart 3.8 or later.

```sh
flutter pub get
cd example
flutter pub get
flutter run -d chrome
```

Use the grid button to choose from 17 scenes. Press **R** to replay, **H** to hide or restore controls, and the arrow keys to move between scenes. The speedometer toggles frame statistics.

| Try this scene | What to look for |
| --- | --- |
| **Collect to Target** | Tap **Collect**. Ten spinning coins fly into a counter that reacts to each arrival. Drag **Trails** from 100% to 0% to isolate the motion. |
| **Aurora** | Open the editor and switch off trails on the first emitter. Undo the change to see how ribbons turn individual points into arcs. |
| **Fireworks** | Follow a rocket to the top of its flight. A death sub-emitter creates the second burst. |
| **Performance Playground** | Compare 5,000, 10,000 and 20,000 particles on the same device. |

## Quick start

Run this command from your Flutter app directory.

```sh
flutter pub add particle_studio
```

Try this complete app. The fountain uses the built-in circle texture.

```dart
import 'package:flutter/widgets.dart';
import 'package:particle_studio/particle_studio.dart';

void main() {
  final fountain = ParticlePresets.fountain(
    color: const Color(0xFF7CF4DC),
    ratePerSecond: 84,
  );

  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFF080A13),
        child: Center(
          child: SizedBox.square(
            dimension: 300,
            child: ParticleImage(particlesData: [fountain]),
          ),
        ),
      ),
    ),
  );
}
```

The widget's bounds position the emitter. Particles can travel outside those bounds. Wrap the widget in `ClipRect` to keep an effect inside a card, or put it in an `IgnorePointer` above a tappable control.

### Add trails

Inside `main`, create a variant of the fountain and pass `[withTrails]` to `ParticleImage`.

```dart
final withTrails = fountain.copyWith(
  settings: fountain.settings.copyWith(
    trail: const PdTrail(
      ratio: 1,
      lifetime: 0.22,
      rearOffset: 0.52,
      width: PNum.tween(6, 0),
    ),
  ),
);
```

- `ratio` is the probability that a particle gets a trail at birth. A value of 1 includes every particle.
- `lifetime` is the number of seconds each recorded point survives.
- `rearOffset` shifts the ribbon backward in units of half the sprite's larger dimension.
- `minLength` defaults to zero. Leave it at zero for coins that grow in place before flying. A positive value extends short ribbons, which can help fast projectiles read clearly.

For playback controls, keep a `ParticleController` in your widget's state and pass it to `ParticleImage(controller: controller, particlesData: systems)`. Call `pause()` and `resume()` to freeze and continue the effect.

## Visual editor

[![Editing an aurora in Particle Studio and exporting the configuration as Dart](https://raw.githubusercontent.com/thize/particle_studio/v0.1.0/doc/media/editor.gif)](https://raw.githubusercontent.com/thize/particle_studio/v0.1.0/doc/media/editor.png)

Use **Open editor** in the [example app](example/lib/main.dart), or embed the editor in a development route. The editor has its own import.

```dart
import 'package:flutter/widgets.dart';
import 'package:particle_studio/particle_editor.dart';
import 'package:particle_studio/particle_studio.dart';

Widget buildEditor() {
  return ParticleEditorView(
    initialSystems: [ParticlePresets.fountain()],
    onChanged: (systems) {
      debugPrint('Editing ${systems.length} particle systems');
    },
  );
}
```

1. Adjust emission rate, shape and speed while the preview plays.
2. Pause and scrub the timeline to inspect a burst. Use undo and redo to compare settings.
3. Choose **Export Dart** and copy the generated configuration. A single system exports as a `ParticleData` expression. Multiple systems export as a list.

For a programmatic export, call `data.toDart()`. To save an editable project, use `ParticleProject.encode(systems)` and restore it with `ParticleProject.decode(source)`. Declare custom textures in your app's asset bundle. Bind callbacks and live widget targets in the host widget, as shown in [Collect to Target](example/lib/main.dart).

## Coming from Unity Shuriken

The [Unity Particle System modules](https://docs.unity3d.com/6000.0/Documentation/Manual/ParticleSystemModules.html) provide a useful vocabulary for finding the equivalent controls. Particle Studio runs in Flutter's 2D widget tree and does not import Unity assets or prefabs.

| Unity concept | Particle Studio |
| --- | --- |
| Main | `PdSettings` and `PdsTime` for size, lifetime, looping and prewarming |
| Emission and Shape | `PdEmission`, `PdBurst` and emission shapes such as lines, circles and cones |
| Size and Color over Lifetime | `PNum.keys` and `PColor.gradient` |
| Texture Sheet Animation | `PdTileFPS` for playback or `PdTileRandomFrame` for a random sprite |
| Trails | `PdTrail` for width, fade, texture and point lifetime |
| Sub Emitters | `PdSubEmitters` for birth and death events |

## Performance

<p align="center"><img src="https://raw.githubusercontent.com/thize/particle_studio/v0.1.0/doc/media/performance.gif" width="576" alt="Performance Playground running with 5,000, 10,000 and 20,000 live particles"></p>

[Watch the extended showcase](https://thize.github.io/particle_studio/showcase.mp4). At 0:13, the Performance Playground steps through 5,000, 10,000 and 20,000 live particles. The video was rendered offline. Its playback rate does not measure device performance.

The renderer groups sprites by texture for `Canvas.drawRawAtlas` and uses `Canvas.drawVertices` for ribbons and textured quads. The engine reuses typed buffers and pooled particles. Sub-frame emission accounts for when each particle was due within a frame.

For a first optimization pass, preload textures with `ParticleEmitter.preloadTextures(paths)`, keep configurations stable across builds and measure the effect with trails on and off. Use `ParticleImage.emissionScale` to adjust emission globally.

Run the [CPU benchmark](test/benchmark_runner.dart) from the repository root.

```sh
flutter test test/particle_benchmark_test.dart --reporter expanded
```

Each workload warms up for 60 frames and records 300 samples. Compare P50 for typical cost and P95 and P99 for slower frames. The measurements cover simulation and canvas recording. GPU rasterization and display timing require profiling on the target device.

## Contributing

Read the [contribution guide](CONTRIBUTING.md) for local checks and visual regression tests.

Run `dart analyze` and `flutter test` at the repository root and in `example/`. For rendering changes, include a reproducible scene, the Flutter version and a screenshot or pixel test. For performance changes, include the workload and before-and-after measurements from the same environment.

## Author

[Giovani Lobato](https://github.com/thize) · Flutter engineer open to remote senior roles and project work.

Released under the [MIT License](LICENSE).
