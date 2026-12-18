part of '../../particle_editor.dart';

/// By-speed, movement and trail sections of the side panel.
extension _EditorSectionsMotion on _EditorPanel {
  Widget _bySpeedSection(ParticleData d) {
    final b = d.settings.bySpeed;
    return _section('bySpeed', 'By speed', [
      BoolField(
        key: const ValueKey('bySpeed.on'),
        label: 'Enabled',
        value: b != null,
        onChanged: (on) => _editSettings(
          (x) => rebuildSettings(
            x,
            bySpeed: on
                ? const PdBySpeed(maxSpeed: 600, size: PNum.tween(1, 0.5))
                : null,
          ),
        ),
      ),
      if (b != null) ...[
        NumberField(
          key: const ValueKey('bySpeed.min'),
          label: 'Min speed',
          value: b.minSpeed,
          min: 0,
          max: 2000,
          unit: 'px/s',
          decimals: 0,
          onChanged: (v) => _editBySpeed((x) => x.copyWith(minSpeed: v)),
        ),
        NumberField(
          key: const ValueKey('bySpeed.max'),
          label: 'Max speed',
          value: b.maxSpeed,
          min: 0,
          max: 2000,
          unit: 'px/s',
          decimals: 0,
          onChanged: (v) => _editBySpeed((x) => x.copyWith(maxSpeed: v)),
        ),
        BoolField(
          key: const ValueKey('bySpeed.colorOn'),
          label: 'Color',
          value: b.color != null,
          onChanged: (on) => _editBySpeed(
            (x) => rebuildBySpeed(
              x,
              color: on ? const PColor.solid(Color(0xFFFFFFFF)) : null,
            ),
          ),
        ),
        if (b.color != null)
          PColorField(
            key: const ValueKey('bySpeed.color'),
            label: 'Color by speed',
            value: b.color!,
            onChanged: (v) => _editBySpeed((x) => x.copyWith(color: v)),
          ),
        BoolField(
          key: const ValueKey('bySpeed.sizeOn'),
          label: 'Size',
          value: b.size != null,
          onChanged: (on) => _editBySpeed(
            (x) =>
                rebuildBySpeed(x, size: on ? const PNum.tween(1, 0.5) : null),
          ),
        ),
        if (b.size != null)
          PNumField(
            key: const ValueKey('bySpeed.size'),
            label: 'Size (×)',
            value: b.size!,
            min: 0,
            max: 3,
            onChanged: (v) => _editBySpeed((x) => x.copyWith(size: v)),
          ),
        BoolField(
          key: const ValueKey('bySpeed.sizeYOn'),
          label: 'Separate height',
          value: b.sizeY != null,
          onChanged: (on) => _editBySpeed(
            (x) => rebuildBySpeed(x, sizeY: on ? const PNum.constant(1) : null),
          ),
        ),
        if (b.sizeY != null)
          PNumField(
            key: const ValueKey('bySpeed.sizeY'),
            label: 'Height (×)',
            value: b.sizeY!,
            min: 0,
            max: 3,
            onChanged: (v) => _editBySpeed((x) => x.copyWith(sizeY: v)),
          ),
        BoolField(
          key: const ValueKey('bySpeed.rotationOn'),
          label: 'Spin',
          value: b.rotation != null,
          onChanged: (on) => _editBySpeed(
            (x) => rebuildBySpeed(
              x,
              rotation: on ? const PNum.constant(180) : null,
            ),
          ),
        ),
        if (b.rotation != null)
          PNumField(
            key: const ValueKey('bySpeed.rotation'),
            label: 'Spin (°/s)',
            value: b.rotation!,
            min: -720,
            max: 720,
            onChanged: (v) => _editBySpeed((x) => x.copyWith(rotation: v)),
          ),
      ],
    ]);
  }

  Widget _movementSection(ParticleData d) {
    final m = d.movement;
    final noise = m.noise;
    final limit = m.limitVelocity;
    return _section('movement', 'Motion', [
      Builder(
        builder: (c) {
          final a = m.attractor;
          if (a?.targetKey != null) {
            return const Text('Custom attractor preserved');
          }
          void change(Offset? point, PNum strength) => _editMovement(
            (v) => rebuildMovement(
              v,
              attractor: point == null
                  ? null
                  : PdMovementAttractor.fixed(point, lerp: strength),
            ),
          );
          final point =
              a?.targetOffset ?? MediaQuery.sizeOf(c).center(Offset.zero);
          final strength = a?.lerp ?? const PNum.tween(0, 1);
          return Column(
            children: [
              BoolField(
                label: 'Attractor (overlay coordinates)',
                value: a != null,
                onChanged: (on) => change(on ? point : null, strength),
              ),
              if (a != null) ...[
                NumberField(
                  label: 'Target X',
                  value: point.dx,
                  max: 3000,
                  onChanged: (v) => change(Offset(v, point.dy), strength),
                ),
                NumberField(
                  label: 'Target Y',
                  value: point.dy,
                  max: 3000,
                  onChanged: (v) => change(Offset(point.dx, v), strength),
                ),
                PNumField(
                  label: 'Pull',
                  value: strength,
                  min: 0,
                  max: 1,
                  onChanged: (v) => change(point, v),
                ),
              ],
            ],
          );
        },
      ),
      _optionalVec(
        id: 'movement.velocity',
        label: 'Extra velocity (px/s)',
        value: m.velocity,
        fallback: const PVec2(PNum.constant(0), PNum.constant(-100)),
        set: (v) => _editMovement((x) => rebuildMovement(x, velocity: v)),
        min: -1000,
        max: 1000,
      ),
      _optionalNum(
        id: 'movement.gravity',
        label: 'Gravity (px/s²)',
        value: m.gravity,
        fallback: const PNum.constant(500),
        set: (v) => _editMovement((x) => rebuildMovement(x, gravity: v)),
        min: -3000,
        max: 3000,
      ),
      _optionalNum(
        id: 'movement.vortex',
        label: 'Vortex (°/s)',
        value: m.vortex,
        fallback: const PNum.constant(90),
        set: (v) => _editMovement((x) => rebuildMovement(x, vortex: v)),
        min: -720,
        max: 720,
      ),
      _optionalNum(
        id: 'movement.radial',
        label: 'Radial (px/s)',
        value: m.radial,
        fallback: const PNum.constant(100),
        set: (v) => _editMovement((x) => rebuildMovement(x, radial: v)),
        min: -1000,
        max: 1000,
      ),
      _optionalVec(
        id: 'movement.force',
        label: 'Force (px/s²)',
        value: m.force,
        fallback: const PVec2(PNum.constant(0), PNum.constant(200)),
        set: (v) => _editMovement((x) => rebuildMovement(x, force: v)),
        min: -3000,
        max: 3000,
      ),
      _optionalNum(
        id: 'movement.drag',
        label: 'Drag (1/s)',
        value: m.drag,
        fallback: const PNum.constant(1),
        set: (v) => _editMovement((x) => rebuildMovement(x, drag: v)),
        min: 0,
        max: 10,
      ),
      BoolField(
        key: const ValueKey('movement.limit.on'),
        label: 'Limit speed',
        value: limit != null,
        onChanged: (on) => _editMovement(
          (x) => rebuildMovement(
            x,
            limitVelocity: on
                ? const PdLimitVelocity(limit: PNum.constant(300))
                : null,
          ),
        ),
      ),
      if (limit != null) ...[
        PNumField(
          key: const ValueKey('movement.limit.value'),
          label: 'Limit (px/s)',
          value: limit.limit,
          min: 0,
          max: 2000,
          onChanged: (v) => _editLimit((l) => l.copyWith(limit: v)),
        ),
        NumberField(
          key: const ValueKey('movement.limit.dampen'),
          label: 'Damping',
          value: limit.dampen,
          min: 0,
          max: 1,
          onChanged: (v) => _editLimit(
            (l) => l.copyWith(dampen: v.clamp(0.0, 1.0).toDouble()),
          ),
        ),
        NumberField(
          key: const ValueKey('movement.limit.frameRate'),
          label: 'Damping frame rate',
          value: limit.frameRate,
          min: 1,
          max: 240,
          decimals: 0,
          onChanged: (v) => _editLimit((l) => l.copyWith(frameRate: v)),
        ),
        BoolField(
          key: const ValueKey('movement.limit.dragOn'),
          label: 'Drag',
          value: limit.drag != null,
          onChanged: (on) => _editLimit(
            (l) => rebuildLimitVelocity(
              l,
              drag: on ? const PNum.constant(1) : null,
            ),
          ),
        ),
        if (limit.drag case final drag?) ...[
          PNumField(
            key: const ValueKey('movement.limit.drag'),
            label: 'Drag (1/s)',
            value: drag,
            min: 0,
            max: 20,
            onChanged: (v) => _editLimit((l) => l.copyWith(drag: v)),
          ),
          BoolField(
            key: const ValueKey('movement.limit.dragBySize'),
            label: 'Drag × size',
            value: limit.multiplyDragBySize,
            onChanged: (v) =>
                _editLimit((l) => l.copyWith(multiplyDragBySize: v)),
          ),
          BoolField(
            key: const ValueKey('movement.limit.dragBySpeed'),
            label: 'Drag × speed',
            value: limit.multiplyDragByVelocity,
            onChanged: (v) =>
                _editLimit((l) => l.copyWith(multiplyDragByVelocity: v)),
          ),
        ],
      ],
      BoolField(
        key: const ValueKey('movement.noise.on'),
        label: 'Noise',
        value: noise != null,
        onChanged: (on) => _editMovement(
          (x) => rebuildMovement(x, noise: on ? const PdMovementNoise() : null),
        ),
      ),
      if (noise != null) ...[
        PNumField(
          key: const ValueKey('noise.strength'),
          label: 'Strength (px/s)',
          value: noise.strength,
          min: 0,
          max: 300,
          onChanged: (v) => _editNoise((n) => n.copyWith(strength: v)),
        ),
        _optionalNum(
          id: 'noise.remap',
          label: 'Remap noise',
          value: noise.remap,
          fallback: const PNum.tween(0, 1),
          min: -1,
          max: 1,
          set: (v) => _editNoise((n) => rebuildNoise(n, remap: v)),
        ),
        BoolField(
          key: const ValueKey('noise.separateY'),
          label: 'Separate X and Y',
          value: noise.strengthY != null,
          onChanged: (on) => _editNoise(
            (n) =>
                rebuildNoise(n, strengthY: on ? const PNum.constant(30) : null),
          ),
        ),
        if (noise.strengthY != null)
          PNumField(
            key: const ValueKey('noise.strengthY'),
            label: 'Y strength',
            value: noise.strengthY!,
            min: 0,
            max: 300,
            onChanged: (v) => _editNoise((n) => n.copyWith(strengthY: v)),
          ),
        NumberField(
          key: const ValueKey('noise.frequency'),
          label: 'Frequency',
          value: noise.frequency,
          min: 0,
          max: 5,
          onChanged: (v) => _editNoise((n) => n.copyWith(frequency: v)),
        ),
        NumberField(
          key: const ValueKey('noise.scroll'),
          label: 'Scroll speed',
          value: noise.scrollSpeed,
          min: 0,
          max: 3,
          onChanged: (v) => _editNoise((n) => n.copyWith(scrollSpeed: v)),
        ),
        BoolField(
          key: const ValueKey('noise.damping'),
          label: 'Dampen by frequency',
          value: noise.damping,
          onChanged: (v) => _editNoise((n) => n.copyWith(damping: v)),
        ),
        IntField(
          key: const ValueKey('noise.octaves'),
          label: 'Octaves',
          value: noise.octaves,
          min: 1,
          max: 4,
          onChanged: (v) => _editNoise((n) => n.copyWith(octaves: v)),
        ),
        NumberField(
          key: const ValueKey('noise.octaveMultiplier'),
          label: 'Octave weight',
          value: noise.octaveMultiplier,
          min: 0,
          max: 1,
          onChanged: (v) => _editNoise((n) => n.copyWith(octaveMultiplier: v)),
        ),
        NumberField(
          key: const ValueKey('noise.octaveScale'),
          label: 'Octave scale',
          value: noise.octaveScale,
          min: 1,
          max: 4,
          onChanged: (v) => _editNoise((n) => n.copyWith(octaveScale: v)),
        ),
        NumberField(
          key: const ValueKey('noise.positionAmount'),
          label: 'Position influence',
          value: noise.positionAmount,
          min: 0,
          max: 2,
          onChanged: (v) => _editNoise((n) => n.copyWith(positionAmount: v)),
        ),
        NumberField(
          key: const ValueKey('noise.rotationAmount'),
          label: 'Spin (°/s)',
          value: noise.rotationAmount,
          min: -720,
          max: 720,
          decimals: 0,
          onChanged: (v) => _editNoise((n) => n.copyWith(rotationAmount: v)),
        ),
        NumberField(
          key: const ValueKey('noise.sizeAmount'),
          label: 'Size influence',
          value: noise.sizeAmount,
          min: 0,
          max: 1,
          onChanged: (v) => _editNoise((n) => n.copyWith(sizeAmount: v)),
        ),
      ],
    ]);
  }

  Widget _trailSection(ParticleData d) {
    final t = d.settings.trail;
    final texturePath = t?.texture;
    return _section('trail', 'Trails', [
      BoolField(
        key: const ValueKey('trail.on'),
        label: 'Trail',
        value: t != null,
        onChanged: (on) => _editSettings(
          (x) => rebuildSettings(x, trail: on ? const PdTrail() : null),
        ),
      ),
      if (t != null) ...[
        NumberField(
          key: const ValueKey('trail.ratio'),
          label: 'Particle fraction',
          value: t.ratio,
          min: 0,
          max: 1,
          onChanged: (v) => _editTrail(
            (x) => x.copyWith(ratio: v.clamp(0.0, 1.0).toDouble()),
          ),
        ),
        NumberField(
          key: const ValueKey('trail.lifetime'),
          label: 'Duration (s)',
          value: t.lifetime,
          min: 0.05,
          max: 5,
          onChanged: (v) =>
              _editTrail((x) => x.copyWith(lifetime: v < 0.05 ? 0.05 : v)),
        ),
        NumberField(
          key: const ValueKey('trail.minDistance'),
          label: 'Min distance (px)',
          value: t.minVertexDistance,
          min: 0,
          max: 50,
          decimals: 1,
          onChanged: (v) =>
              _editTrail((x) => x.copyWith(minVertexDistance: v < 0 ? 0 : v)),
        ),
        NumberField(
          key: const ValueKey('trail.rearOffset'),
          label: 'Rear offset (radii)',
          value: t.rearOffset,
          min: 0,
          max: 2,
          decimals: 2,
          onChanged: (v) =>
              _editTrail((x) => x.copyWith(rearOffset: v < 0 ? 0 : v)),
        ),
        NumberField(
          key: const ValueKey('trail.minLength'),
          label: 'Min length (px)',
          value: t.minLength,
          min: 0,
          max: 150,
          decimals: 1,
          onChanged: (v) =>
              _editTrail((x) => x.copyWith(minLength: v < 0 ? 0 : v)),
        ),
        PNumField(
          key: const ValueKey('trail.width'),
          label: 'Width (px)',
          value: t.width,
          min: 0,
          max: 60,
          onChanged: (v) => _editTrail((x) => x.copyWith(width: v)),
        ),
        PColorField(
          key: const ValueKey('trail.color'),
          label: 'Color over trail',
          value: t.colorOverTrail,
          onChanged: (v) => _editTrail((x) => x.copyWith(colorOverTrail: v)),
        ),
        BoolField(
          key: const ValueKey('trail.inheritColor'),
          label: 'Inherit particle color',
          value: t.inheritParticleColor,
          onChanged: (v) =>
              _editTrail((x) => x.copyWith(inheritParticleColor: v)),
        ),
        BoolField(
          key: const ValueKey('trail.dies'),
          label: 'Die with particle',
          value: t.dieWithParticle,
          onChanged: (v) => _editTrail((x) => x.copyWith(dieWithParticle: v)),
        ),
        BoolField(
          key: const ValueKey('trail.sizeWidth'),
          label: 'Scale width with size',
          value: t.sizeAffectsWidth,
          onChanged: (v) => _editTrail((x) => x.copyWith(sizeAffectsWidth: v)),
        ),
        BoolField(
          key: const ValueKey('trail.worldSpace'),
          label: 'World-space trail',
          value: t.worldSpace,
          onChanged: (v) => _editTrail((x) => x.copyWith(worldSpace: v)),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              key: const ValueKey('trail.texture.none'),
              label: const Text('No texture'),
              selected: texturePath == null,
              onSelected: (_) =>
                  _editTrail((x) => rebuildTrail(x, texture: null)),
            ),
            for (var i = 0; i < textures.length; i++)
              ChoiceChip(
                key: ValueKey('trail.texture$i'),
                label: Text(textures[i].name),
                selected: texturePath == textures[i].path,
                onSelected: (_) => _editTrail(
                  (x) => rebuildTrail(x, texture: textures[i].path),
                ),
              ),
          ],
        ),
        if (texturePath != null) ...[
          EnumField<PdTrailTextureMode>(
            key: const ValueKey('trail.textureMode'),
            label: 'Texture mode',
            value: t.textureMode,
            values: PdTrailTextureMode.values,
            labelOf: _trailModeLabel,
            onChanged: (v) => _editTrail((x) => x.copyWith(textureMode: v)),
          ),
          NumberField(
            key: const ValueKey('trail.tileLength'),
            label: 'Length (px)',
            value: t.tileLength,
            min: 1,
            max: 200,
            decimals: 0,
            onChanged: (v) =>
                _editTrail((x) => x.copyWith(tileLength: v < 1 ? 1 : v)),
          ),
        ],
      ],
    ]);
  }
}
