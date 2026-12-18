// Keep the SDK Material API compatible with the package minimum.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:particle_studio/particle_editor.dart';
import 'package:particle_studio/particle_studio.dart';

part 'scenes.dart';
part 'controls.dart';

/// Runs the interactive showcase.
void main() => runApp(const Showcase());

const _star = 'assets/sparkle_round.webp';
const _glow = 'assets/glow.webp';
const _paper = 'assets/confetti_piece.webp';
const _textures = [
  ParticleEditorTexture(
    'Celebration',
    'assets/celebration.webp',
    columns: 3,
    rows: 3,
  ),
  ParticleEditorTexture('Ribbons', 'assets/ribbons.webp', columns: 3, rows: 3),
  ParticleEditorTexture(
    'Spinning coin',
    'assets/coin_rotation.webp',
    columns: 4,
    rows: 4,
  ),
  ParticleEditorTexture('Impact glow', 'assets/hit_dot.webp'),
  ParticleEditorTexture('Impact spark', 'assets/hit_spark.webp'),
  ParticleEditorTexture('Coin', 'assets/coin.webp'),
  ParticleEditorTexture('Star', 'assets/star.webp'),
  ParticleEditorTexture('Diamond', 'assets/diamond.webp'),
  ParticleEditorTexture('Starlight', _star),
  ParticleEditorTexture('Mist', 'assets/mist.webp'),
  ParticleEditorTexture('Soft light', _glow),
  ParticleEditorTexture('Confetti', _paper),
  ParticleEditorTexture('Snow small', 'assets/snow_flake_small.webp'),
  ParticleEditorTexture('Snow large', 'assets/snow_flake_big.webp'),
];
const _mint = Color(0xff7cf4dc);
const _purple = Color(0xffb095ff);
const _gold = Color(0xffffc26a);
const _palette = PColor.pick([_mint, _purple, _gold, Color(0xffff639f)]);

typedef _Scene = ({
  String name,
  String detail,
  Color tint,
  List<ParticleData> systems,
});

List<_Scene> _scenes(ParticleData flight) {
  return [
    ..._featured(flight),
    (
      name: 'Aurora',
      detail: 'Vortex  /  Trails',
      tint: _mint,
      systems: [
        const ParticleData(
          emission: PdEmission(
            ratePerSecond: 84,
            shape: PdEmissionShapeCircle(radius: 30, radiusThickness: .25),
          ),
          movement: PdMovement(vortex: PNum.range(65, 135)),
          settings: PdSettings(
            time: PdsTime(lifetime: PNum.range(1.4, 2.2)),
            shape: PdShapeCircle(),
            startColor: PColor.pick([_mint, _purple, Color(0xff438cff)]),
            startSize: PSize.uniform(PNum.range(2, 5)),
            startSpeed: PNum.range(36, 112),
            blend: ParticleBlend.additive,
            trail: PdTrail(
              width: PNum.tween(2.4, 0),
              lifetime: .45,
              minVertexDistance: 2,
            ),
            colorOverLifetime: PColor.gradient([
              Colors.white,
              Colors.white,
              Color(0x00ffffff),
            ]),
          ),
        ),
        ParticlePresets.glowLoop(
          texture: _glow,
          radius: 30,
          size: 95,
          color: const Color(0xff266ba8),
          ratePerSecond: 22,
        ),
        ParticlePresets.glowLoop(
          texture: _star,
          radius: 95,
          size: 25,
          color: _mint,
          ratePerSecond: 30,
        ),
      ],
    ),
    (
      name: 'Confetti',
      detail: 'Gravity  /  Spin',
      tint: _gold,
      systems: _cannons(const Size(390, 800)),
    ),
    (
      name: 'Fountain',
      detail: 'Velocity  /  Gravity',
      tint: Colors.lightBlueAccent,
      systems: [ParticlePresets.fountain(ratePerSecond: 120)],
    ),
    (
      name: 'Glow loop',
      detail: 'Ring  /  Additive light',
      tint: _purple,
      systems: [
        ParticlePresets.glowLoop(
          texture: _star,
          color: _purple,
          radius: 94,
          size: 42,
          ratePerSecond: 80,
        ),
        ParticlePresets.glowLoop(
          texture: _glow,
          color: const Color(0xff522294),
          radius: 100,
          size: 85,
          ratePerSecond: 90,
        ),
      ],
    ),
    (
      name: 'Sparkle burst',
      detail: 'Burst  /  Fade',
      tint: _gold,
      systems: [
        ParticlePresets.sparkleBurst(
          texture: _star,
          count: 82,
          size: 34,
          speed: 170,
          lifetime: 1.2,
        ),
      ],
    ),
    (
      name: 'Sparks',
      detail: 'Stretch  /  Additive light',
      tint: Colors.deepOrangeAccent,
      systems: [ParticlePresets.sparks(count: 100)],
    ),
    (
      name: 'Snow',
      detail: 'Two textures  /  Prewarm',
      tint: Colors.lightBlueAccent,
      systems: [_snow(const Size(390, 800))],
    ),
    (
      name: 'Smoke',
      detail: 'Scale  /  Opacity',
      tint: Colors.blueGrey,
      systems: _plume(),
    ),
    (
      name: 'Sparkle',
      detail: 'Starlight  /  Additive glow',
      tint: _gold,
      systems: _twinkles(),
    ),
  ];
}

/// A Flutter app with a live stage and a separate editing route.
class Showcase extends StatelessWidget {
  /// Creates the showcase app.
  const Showcase({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Particle Studio',
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: const Color(0xff080a13),
      colorScheme: ColorScheme.fromSeed(
        seedColor: _mint,
        brightness: Brightness.dark,
      ),
    ),
    home: const _Stage(),
  );
}

class _Stage extends StatefulWidget {
  const _Stage();
  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  late final flight = ParticlePresets.flyToTarget(
    context: context,
    target: target,
    texture: 'assets/coin_rotation.webp',
    tile: const PdTileFPS(columns: 4, rows: 4, fps: 30),
    size: math.min(402.0, MediaQuery.sizeOf(context).width) * 100 / 1080,
  );
  late final scenes = _scenes(flight);
  final target = GlobalKey();
  final coins = ValueNotifier(0);
  int index = 0;
  bool clean = false;
  bool showStats = true;
  void setTrailRatio(double ratio) {
    final data = scene.systems.first;
    scenes[index] = (
      name: scene.name,
      detail: scene.detail,
      tint: scene.tint,
      systems: [
        data.copyWith(
          settings: data.settings.copyWith(
            trail: (data.settings.trail ?? _coinTrail).copyWith(ratio: ratio),
          ),
        ),
        ...scene.systems.skip(1),
      ],
    );
    play(index);
  }

  double speed = 1;
  ParticleController controller = ParticleController()..collectTimings = true;
  _Scene get scene => scenes[index];
  late List<ParticleData> active = scene.systems;

  @override
  void dispose() {
    coins.dispose();
    super.dispose();
  }

  Size? stageSize;
  bool customSnow = false;
  bool customConfetti = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    if (size == stageSize || size.isEmpty) return;
    stageSize = size;
    if (!customConfetti) {
      final j = scenes.indexWhere((s) => s.name == 'Confetti');
      final c = scenes[j];
      scenes[j] = (
        name: c.name,
        detail: c.detail,
        tint: c.tint,
        systems: _cannons(size),
      );
      if (index == j) {
        active = scene.systems;
        controller = ParticleController()..collectTimings = true;
      }
    }
    if (customSnow) return;
    final i = scenes.indexWhere((s) => s.name == 'Snow');
    final old = scenes[i];
    scenes[i] = (
      name: old.name,
      detail: old.detail,
      tint: old.tint,
      systems: [_snow(size)],
    );
    if (index == i) {
      active = scene.systems;
      controller = ParticleController()..collectTimings = true;
    }
  }

  void play(int next) => setState(() {
    final previous = index;
    index = next % scenes.length;
    if (index != previous) coins.value = 0;
    controller = ParticleController()..collectTimings = true;
    active = scene.systems;
    // The destination belongs to this page. Keep widget references out of
    // saved projects and generated Dart, and bind only during playback.
    if (scene.name == _collect) {
      final current = controller;
      active = [
        for (final data in scene.systems)
          data.copyWith(
            movement: data.movement.copyWith(
              attractor: flight.movement.attractor,
            ),
            events: PdEvents(
              onEachParticleFinished: () {
                if (mounted && identical(current, controller)) coins.value++;
              },
            ),
          ),
      ];
    }
  });

  Future<void> edit() async {
    controller.pause();
    var systems = scene.systems;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ParticleEditorView(
          textures: _textures,
          initialSystems: scene.systems,
          onChanged: (value) => systems = List.of(value),
        ),
      ),
    );
    if (!mounted) return;
    if (scene.name == 'Confetti' && !identical(systems, scene.systems)) {
      customConfetti = true;
    }
    if (scene.name == 'Snow' && !identical(systems, scene.systems)) {
      customSnow = true;
    }
    scenes[index] = (
      name: scene.name,
      detail: scene.detail,
      tint: scene.tint,
      systems: systems,
    );
    play(index);
  }

  void toggle() => setState(() {
    if (controller.isPaused) {
      controller.resume();
    } else {
      controller.pause();
    }
  });

  void load(int count) {
    scenes[index] = (
      name: _lab,
      detail: scene.detail,
      tint: scene.tint,
      systems: [_stress(count)],
    );
    play(index);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final narrow = size.width < 540;
    final short = size.height < 540;
    final hero = scene.name == _celebration;
    final lab = scene.name == _lab;
    final collect = scene.name == _collect;
    final ink = hero ? Colors.black : Colors.white;
    final tint = hero ? Colors.black : scene.tint;
    final origin = switch (scene.name) {
      _celebration => -1.0,
      _lab => clean ? 0.0 : -.24,
      'Smoke' => .42,
      'Fireworks' => .42,
      _potion => .06,
      _collect => short ? .16 : .12,
      'Fountain' || 'Sparks' || _reward => .31,
      _ => 0.0,
    };
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            setState(() => clean = false),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            play(index + 1),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            play(index - 1),
        const SingleActivator(LogicalKeyboardKey.keyH): () =>
            setState(() => clean = !clean),
        const SingleActivator(LogicalKeyboardKey.keyR): () => play(index),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: hero ? _yellow : null,
                  gradient: hero
                      ? null
                      : RadialGradient(
                          radius: .8,
                          colors: [
                            Color.alphaBlend(
                              tint.withValues(alpha: .13),
                              const Color(0xff080a13),
                            ),
                            const Color(0xff080a13),
                          ],
                        ),
                ),
              ),
              Semantics(
                button: true,
                label: clean ? 'Show controls' : 'Replay effect',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (clean) {
                      setState(() => clean = false);
                    } else {
                      play(index);
                    }
                  },
                ),
              ),
              if (scene.name == _potion)
                IgnorePointer(
                  child: Align(
                    alignment: Alignment.center,
                    child: Transform.translate(
                      offset: Offset(0, size.height * .03 + 52),
                      child: const CustomPaint(
                        size: Size(100, 108),
                        painter: _Flask(),
                      ),
                    ),
                  ),
                ),
              if (collect)
                Align(
                  alignment: Alignment(
                    short ? -.45 : math.min(.67, 410 / size.width),
                    -1,
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: short
                            ? 59
                            : narrow
                            ? 108
                            : 80,
                      ),
                      child: ValueListenableBuilder<int>(
                        valueListenable: coins,
                        child: SizedBox(
                          key: target,
                          width: 32,
                          height: 32,
                          child: Image.asset(_coin, excludeFromSemantics: true),
                        ),
                        builder: (_, n, icon) => _Punch(
                          n,
                          counter: true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xff272231),
                              border: Border.all(color: _gold),
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                icon!,
                                const SizedBox(width: 8),
                                Text(
                                  '$n',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              IgnorePointer(
                child: Align(
                  alignment: Alignment(0, origin),
                  child: SizedBox(
                    width: hero
                        ? double.infinity
                        : scene.name == 'Sparkle'
                        ? 360
                        : 2,
                    height: scene.name == 'Sparkle' ? 360 : 2,
                    child: Transform.translate(
                      offset: collect
                          ? Offset(0, short ? -34 : -58)
                          : Offset.zero,
                      child: ParticleImage(
                        key: ObjectKey(controller),
                        controller: controller,
                        particlesData: active,
                        simulationSpeed: speed,
                      ),
                    ),
                  ),
                ),
              ),
              if (hero)
                const IgnorePointer(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: _ConfettiBed(),
                  ),
                ),
              if (hero && !clean)
                const IgnorePointer(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      height: 115,
                      width: double.infinity,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [_yellow, _yellow, Color(0x00ffd21a)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (hero && !clean)
                Align(
                  alignment: const Alignment(0, -.12),
                  child: GestureDetector(
                    onTap: () => play(index),
                    child: SizedBox(
                      width: (size.width * .65).clamp(0.0, 480.0),
                      height: size.height * (short ? .32 : .43),
                      child: const FittedBox(child: _Brand()),
                    ),
                  ),
                ),
              if (scene.name == _button || collect)
                Align(
                  alignment: Alignment(0, origin),
                  child: _Punch(
                    controller,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: tint,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 18,
                        ),
                      ),
                      icon: Icon(collect ? Icons.add : Icons.favorite),
                      onPressed: () => play(index),
                      label: Text(collect ? 'Collect' : 'Like'),
                    ),
                  ),
                ),
              if (!clean)
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(narrow || short ? 10 : 24),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.blur_on,
                              color: hero ? ink : _yellow,
                              size: 30,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Particle Studio',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.6,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: showStats
                                  ? 'Hide performance'
                                  : 'Show performance',
                              onPressed: () =>
                                  setState(() => showStats = !showStats),
                              icon: Icon(
                                Icons.speed,
                                color: showStats ? (hero ? ink : _mint) : ink,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hide controls (H) · Tap to return',
                              onPressed: () => setState(() => clean = true),
                              icon: Icon(Icons.fullscreen, color: ink),
                            ),
                            if (!lab)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: hero ? ink : _yellow,
                                  foregroundColor: hero
                                      ? _yellow
                                      : Colors.black,
                                ),
                                onPressed: edit,
                                icon: const Icon(Icons.tune, size: 18),
                                label: Text(narrow ? 'Edit' : 'Open editor'),
                              ),
                          ],
                        ),
                        const Spacer(),
                        if (collect && !short)
                          _TrailControl(
                            ratio: active.first.settings.trail?.ratio ?? 0,
                            onChange: setTrailRatio,
                          ),
                        if (lab)
                          _Meter(
                            controller: controller,
                            count: active.first.settings.maxParticles,
                            onLoad: load,
                            compact: short,
                          )
                        else if (!short && !collect)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: hero ? _yellow : const Color(0xdd080a13),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              scene.detail.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                                color: tint,
                              ),
                            ),
                          ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: hero ? _yellow : const Color(0xbb080a13),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Previous effect',
                                onPressed: () => play(index - 1),
                                icon: Icon(Icons.chevron_left, color: ink),
                              ),
                              Flexible(
                                child: SizedBox(
                                  width: 350,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      scene.name,
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: short ? 20 : 30,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Next effect',
                                onPressed: () => play(index + 1),
                                icon: Icon(Icons.chevron_right, color: ink),
                              ),
                            ],
                          ),
                        ),
                        if (!short) const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xff14151f),
                              border: Border.all(color: Colors.white12),
                              borderRadius: BorderRadius.circular(32),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PopupMenuButton<int>(
                                  tooltip: 'Choose scene',
                                  icon: const Icon(Icons.grid_view_rounded),
                                  onSelected: play,
                                  initialValue: index,
                                  itemBuilder: (_) => [
                                    for (int i = 0; i < scenes.length; i++)
                                      PopupMenuItem(
                                        value: i,
                                        child: Text(scenes[i].name),
                                      ),
                                  ],
                                ),
                                Text(
                                  '${index + 1}/${scenes.length}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                IconButton(
                                  tooltip: controller.isPaused
                                      ? 'Resume'
                                      : 'Pause',
                                  onPressed: toggle,
                                  icon: Icon(
                                    controller.isPaused
                                        ? Icons.play_arrow
                                        : Icons.pause,
                                    color: _yellow,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Replay (R)',
                                  onPressed: () => play(index),
                                  icon: const Icon(Icons.replay),
                                ),
                                for (final s in [.25, .5, 1.0])
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(44, 44),
                                      foregroundColor: speed == s
                                          ? _yellow
                                          : Colors.white60,
                                    ),
                                    onPressed: () => setState(() => speed = s),
                                    child: Text('${s == 1 ? '1' : s}×'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (!clean && showStats)
                Positioned(
                  top: 0,
                  right: 0,
                  left: narrow && !short ? 0 : null,
                  width: short ? size.width * .36 : null,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: short || narrow ? 60 : 82,
                        right: 12,
                        left: 12,
                      ),
                      child: IgnorePointer(
                        child: _Stats(
                          key: ValueKey(controller),
                          controller: controller,
                          compact: narrow || short,
                        ),
                      ),
                    ),
                  ),
                ),
              if (!clean && collect && short)
                Positioned(
                  left: 8,
                  top: size.height * .43,
                  width: size.width * .34,
                  child: _TrailControl(
                    ratio: active.first.settings.trail?.ratio ?? 0,
                    onChange: setTrailRatio,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
