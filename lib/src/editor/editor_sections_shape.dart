part of '../../particle_editor.dart';

/// Shape, sprite and over-lifetime sections of the side panel.
extension _EditorSectionsShape on _EditorPanel {
  Widget _shapeSection(ParticleData d) {
    final shape = d.emission.shape;
    final kind = _kindOf(shape);
    return _section('shape', 'Shape', [
      EnumField<_ShapeKind>(
        key: const ValueKey('shape.type'),
        label: 'Type',
        value: kind,
        values: _ShapeKind.values,
        labelOf: _shapeKindLabel,
        onChanged: (k) => _editShape((s) => _shapeOfKind(k, s)),
      ),
      if (shape case PdEmissionShapeCircle c) ...[
        NumberField(
          key: const ValueKey('shape.radius'),
          label: 'Radius',
          value: c.radius,
          min: 0,
          max: 300,
          unit: 'px',
          onChanged: (v) => _editShape((s) => _copyShape(s, radius: v)),
        ),
        BoolField(
          key: const ValueKey('shape.fit'),
          label: 'Fit to screen',
          value: c.fitRect,
          onChanged: (v) => _editShape((s) => _copyShape(s, fitRect: v)),
        ),
        NumberField(
          key: const ValueKey('shape.thickness'),
          label: 'Ring thickness',
          value: c.radiusThickness,
          min: 0,
          max: 1,
          onChanged: (v) =>
              _editShape((s) => _copyShape(s, radiusThickness: v)),
        ),
        NumberField(
          key: const ValueKey('shape.arc'),
          label: 'Arc (°)',
          value: c.arc,
          min: 1,
          max: 360,
          unit: '°',
          decimals: 0,
          onChanged: (v) => _editShape((s) => _copyShape(s, arc: v)),
        ),
        NumberField(
          key: const ValueKey('shape.arcRotation'),
          label: 'Arc rotation (°)',
          value: c.arcRotation,
          min: 0,
          max: 360,
          unit: '°',
          decimals: 0,
          onChanged: (v) => _editShape((s) => _copyShape(s, arcRotation: v)),
        ),
        EnumField<PdArcMode>(
          key: const ValueKey('shape.arcMode'),
          label: 'Arc mode',
          value: c.arcMode,
          values: PdArcMode.values,
          labelOf: _arcModeLabel,
          onChanged: (v) => _editShape((s) => _copyShape(s, arcMode: v)),
        ),
        NumberField(
          key: const ValueKey('shape.arcSpeed'),
          label: 'Turns per second',
          value: c.arcSpeed,
          min: 0,
          max: 5,
          decimals: 1,
          onChanged: (v) => _editShape((s) => _copyShape(s, arcSpeed: v)),
        ),
        NumberField(
          key: const ValueKey('shape.arcSpread'),
          label: 'Arc steps',
          value: c.arcSpread,
          min: 0,
          max: 0.5,
          onChanged: (v) => _editShape((s) => _copyShape(s, arcSpread: v)),
        ),
      ],
      if (shape case PdEmissionShapeSphere sp) ...[
        NumberField(
          key: const ValueKey('shape.sphere.radius'),
          label: 'Radius',
          value: sp.radius,
          min: 0,
          max: 300,
          unit: 'px',
          onChanged: (v) => _editShape((s) => _copyShape(s, radius: v)),
        ),
        NumberField(
          key: const ValueKey('shape.sphere.thickness'),
          label: 'Shell thickness',
          value: sp.radiusThickness,
          min: 0,
          max: 1,
          onChanged: (v) =>
              _editShape((s) => _copyShape(s, radiusThickness: v)),
        ),
        BoolField(
          key: const ValueKey('shape.sphere.hemisphere'),
          label: 'Hemisphere',
          value: sp.hemisphere,
          onChanged: (v) => _editShape((s) => _copyShape(s, hemisphere: v)),
        ),
      ],
      if (shape case PdEmissionShapeRectangle r) ...[
        NumberField(
          key: const ValueKey('shape.width'),
          label: 'Width',
          value: r.size.width,
          min: 1,
          max: 300,
          unit: 'px',
          onChanged: (v) => _editShape((s) => _copyShape(s, rectWidth: v)),
        ),
        NumberField(
          key: const ValueKey('shape.height'),
          label: 'Height',
          value: r.size.height,
          min: 1,
          max: 300,
          unit: 'px',
          onChanged: (v) => _editShape((s) => _copyShape(s, rectHeight: v)),
        ),
        BoolField(
          key: const ValueKey('shape.fit'),
          label: 'Fit to screen',
          value: r.fitRect,
          onChanged: (v) => _editShape((s) => _copyShape(s, fitRect: v)),
        ),
        EnumField<PdEmitFrom>(
          key: const ValueKey('shape.emitFrom'),
          label: 'Emit from',
          value: r.emitFrom,
          values: PdEmitFrom.values,
          labelOf: _emitFromLabel,
          onChanged: (v) => _editShape((s) => _copyShape(s, emitFrom: v)),
        ),
      ],
      if (shape case PdEmissionShapeLine l) ...[
        NumberField(
          key: const ValueKey('shape.length'),
          label: 'Length',
          value: l.length,
          min: 0,
          max: 300,
          unit: 'px',
          onChanged: (v) => _editShape((s) => _copyShape(s, length: v)),
        ),
        BoolField(
          key: const ValueKey('shape.fit'),
          label: 'Fit to screen',
          value: l.fitRect,
          onChanged: (v) => _editShape((s) => _copyShape(s, fitRect: v)),
        ),
      ],
      if (shape case PdEmissionShapeDirectional cone) ...[
        NumberField(
          key: const ValueKey('shape.angle'),
          label: 'Angle (°)',
          value: cone.angle,
          min: 0,
          max: 360,
          unit: '°',
          decimals: 0,
          onChanged: (v) => _editShape((s) => _copyShape(s, angle: v)),
        ),
        NumberField(
          key: const ValueKey('shape.coneRadius'),
          label: 'Base radius',
          value: cone.radius,
          min: 0,
          max: 200,
          unit: 'px',
          onChanged: (v) => _editShape((s) => _copyShape(s, coneRadius: v)),
        ),
      ],
      NumberField(
        key: const ValueKey('shape.randomDirection'),
        label: 'Random direction',
        value: shape.randomizeDirection,
        min: 0,
        max: 1,
        onChanged: (v) =>
            _editShape((s) => _copyShape(s, randomizeDirection: v)),
      ),
      NumberField(
        key: const ValueKey('shape.randomPosition'),
        label: 'Random position',
        value: shape.randomizePosition,
        min: 0,
        max: 100,
        decimals: 1,
        unit: 'px',
        onChanged: (v) =>
            _editShape((s) => _copyShape(s, randomizePosition: v)),
      ),
      OffsetField(
        key: const ValueKey('shape.offset'),
        label: 'Offset',
        value: shape.offset,
        onChanged: (v) => _editShape((s) => _copyShape(s, offset: v)),
      ),
      NumberField(
        key: const ValueKey('shape.rotation'),
        label: 'Rotation (°)',
        value: shape.rotation,
        min: 0,
        max: 360,
        unit: '°',
        decimals: 0,
        onChanged: (v) => _editShape((s) => _copyShape(s, rotation: v)),
      ),
      NumberField(
        key: const ValueKey('shape.scaleX'),
        label: 'X scale',
        value: shape.scaleX,
        min: -2,
        max: 2,
        onChanged: (v) => _editShape((s) => _copyShape(s, scaleX: v)),
      ),
      NumberField(
        key: const ValueKey('shape.scaleY'),
        label: 'Y scale',
        value: shape.scaleY,
        min: -2,
        max: 2,
        onChanged: (v) => _editShape((s) => _copyShape(s, scaleY: v)),
      ),
    ]);
  }

  Widget _spriteSection(ParticleData d) {
    final shape = d.settings.shape;
    final tile = shape.tile;
    final isImage = shape is PdShapeImage || shape is PdShapeRandomImage;
    final mode = _tileModeOf(tile);
    return _section('sprite', 'Sprite', [
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          ChoiceChip(
            key: const ValueKey('sprite.circle'),
            label: const Text('Circle'),
            selected: shape is PdShapeCircle,
            onSelected: (_) => _editSpriteShape((_) => const PdShapeCircle()),
          ),
          ChoiceChip(
            key: const ValueKey('sprite.square'),
            label: const Text('Square'),
            selected: shape is PdShapeSquare,
            onSelected: (_) => _editSpriteShape((_) => const PdShapeSquare()),
          ),
          for (var i = 0; i < textures.length; i++)
            ChoiceChip(
              key: ValueKey('sprite.texture$i'),
              label: Text(textures[i].name),
              selected:
                  shape is PdShapeImage && shape.shapePath == textures[i].path,
              onSelected: (_) => _editSpriteShape((s) {
                final texture = textures[i];
                return PdShapeImage(
                  texture.path,
                  tile: _tileOfMode(
                    _tileModeOf(s.tile),
                    s.tile,
                    rows: texture.rows,
                    columns: texture.columns,
                  ),
                );
              }),
            ),
          if (textures.length >= 2)
            ChoiceChip(
              key: const ValueKey('sprite.random'),
              label: const Text('Random texture'),
              selected: shape is PdShapeRandomImage,
              onSelected: (_) => _editSpriteShape((s) {
                final first = textures.first;
                return PdShapeRandomImage(
                  [for (final texture in textures) texture.path],
                  tile: _tileOfMode(
                    _tileModeOf(s.tile),
                    s.tile,
                    rows: first.rows,
                    columns: first.columns,
                  ),
                );
              }),
            ),
        ],
      ),
      if (isImage) ...[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final option in _TileMode.values)
              ChoiceChip(
                key: ValueKey('tile.${option.name}'),
                label: Text(_tileModeLabel(option)),
                selected: mode == option,
                onSelected: (_) => _editSpriteShape((s) {
                  final g = _gridFor(s);
                  return withTile(
                    s,
                    _tileOfMode(option, s.tile, rows: g.$1, columns: g.$2),
                  );
                }),
              ),
          ],
        ),
      ],
      if (isImage && tile != null) ...[
        IntField(
          key: const ValueKey('tile.rows'),
          label: 'Rows',
          value: tile.rows,
          min: 1,
          max: 16,
          onChanged: (v) => _editTile((t) => rebuildTile(t, rows: v)),
        ),
        IntField(
          key: const ValueKey('tile.columns'),
          label: 'Columns',
          value: tile.columns,
          min: 1,
          max: 16,
          onChanged: (v) => _editTile((t) => rebuildTile(t, columns: v)),
        ),
        if (tile case PdTileStatic st)
          PNumField(
            key: const ValueKey('tile.startFrame'),
            label: 'Start frame',
            value: st.startFrame,
            min: 0,
            max: 63,
            onChanged: (v) => _editTile((t) => rebuildTile(t, startFrame: v)),
          ),
        if (tile case PdTileFPS f) ...[
          PNumField(
            key: const ValueKey('tile.startFrameFps'),
            label: 'Start frame',
            value: f.startFrame,
            min: 0,
            max: 63,
            onChanged: (v) => _editTile((t) => rebuildTile(t, startFrame: v)),
          ),
          IntField(
            key: const ValueKey('tile.fps'),
            label: 'Frames per second',
            value: f.fps,
            min: 1,
            max: 60,
            onChanged: (v) => _editTile((t) => rebuildTile(t, fps: v)),
          ),
        ],
        if (tile case PdTileOverLifetime o) ...[
          PNumField(
            key: const ValueKey('tile.frameOverTime'),
            label: 'Frame over lifetime',
            value: o.frameOverTime,
            min: 0,
            max: 1,
            onChanged: (v) =>
                _editTile((t) => rebuildTile(t, frameOverTime: v)),
          ),
          IntField(
            key: const ValueKey('tile.cycles'),
            label: 'Cycles',
            value: o.cycles,
            min: 1,
            max: 10,
            onChanged: (v) => _editTile((t) => rebuildTile(t, cycles: v)),
          ),
        ],
      ],
    ]);
  }

  Widget _overLifetimeSection(ParticleData d) {
    final s = d.settings;
    return _section('overLife', 'Over lifetime', [
      PNumField(
        key: const ValueKey('overLife.speed'),
        label: 'Speed (×)',
        value: s.speedOverLifetime,
        min: 0,
        max: 3,
        onChanged: (v) =>
            _editSettings((x) => x.copyWith(speedOverLifetime: v)),
      ),
      PNumField(
        key: const ValueKey('overLife.size'),
        label: 'Size (×)',
        value: s.sizeOverLifetime,
        min: 0,
        max: 3,
        onChanged: (v) => _editSettings((x) => x.copyWith(sizeOverLifetime: v)),
      ),
      BoolField(
        key: const ValueKey('overLife.separateY'),
        label: 'Separate X and Y',
        value: s.sizeOverLifetimeY != null,
        onChanged: (on) => _editSettings(
          (x) => rebuildSettings(
            x,
            sizeOverLifetimeY: on ? const PNum.tween(1, 1) : null,
          ),
        ),
      ),
      if (s.sizeOverLifetimeY != null)
        PNumField(
          key: const ValueKey('overLife.sizeY'),
          label: 'Height (×)',
          value: s.sizeOverLifetimeY!,
          min: 0,
          max: 3,
          onChanged: (v) =>
              _editSettings((x) => x.copyWith(sizeOverLifetimeY: v)),
        ),
      PNumField(
        key: const ValueKey('overLife.rotation'),
        label: 'Rotation (°)',
        value: s.rotationOverLifetime,
        min: -720,
        max: 720,
        onChanged: (v) =>
            _editSettings((x) => x.copyWith(rotationOverLifetime: v)),
      ),
      PNumField(
        key: const ValueKey('overLife.spin'),
        label: 'Spin (°/s)',
        value: s.angularVelocity,
        min: -720,
        max: 720,
        onChanged: (v) => _editSettings((x) => x.copyWith(angularVelocity: v)),
      ),
      NumberField(
        key: const ValueKey('overLife.flipRotation'),
        label: 'Reverse spin fraction',
        value: s.randomizeRotationDirection,
        min: 0,
        max: 1,
        onChanged: (v) => _editSettings(
          (x) => x.copyWith(
            randomizeRotationDirection: v.clamp(0.0, 1.0).toDouble(),
          ),
        ),
      ),
      BoolField(
        key: const ValueKey('overLife.rotation3DOn'),
        label: '3D rotation',
        value: s.rotation3D != null,
        onChanged: (on) => _editSettings(
          (x) =>
              rebuildSettings(x, rotation3D: on ? const PdRotation3D() : null),
        ),
      ),
      if (s.rotation3D case final r3?) ...[
        PNumField(
          key: const ValueKey('overLife.rotation3D.startX'),
          label: 'Start X (°)',
          value: r3.startX,
          min: -360,
          max: 360,
          onChanged: (v) => _edit3D((r) => r.copyWith(startX: v)),
        ),
        PNumField(
          key: const ValueKey('overLife.rotation3D.startY'),
          label: 'Start Y (°)',
          value: r3.startY,
          min: -360,
          max: 360,
          onChanged: (v) => _edit3D((r) => r.copyWith(startY: v)),
        ),
        PNumField(
          key: const ValueKey('overLife.rotation3D.angularX'),
          label: 'Spin X (°/s)',
          value: r3.angularX,
          min: -720,
          max: 720,
          onChanged: (v) => _edit3D((r) => r.copyWith(angularX: v)),
        ),
        PNumField(
          key: const ValueKey('overLife.rotation3D.angularY'),
          label: 'Spin Y (°/s)',
          value: r3.angularY,
          min: -720,
          max: 720,
          onChanged: (v) => _edit3D((r) => r.copyWith(angularY: v)),
        ),
        NumberField(
          key: const ValueKey('overLife.rotation3D.alignX'),
          label: 'System tilt X (°)',
          value: r3.alignX,
          min: -180,
          max: 180,
          unit: '°',
          decimals: 0,
          onChanged: (v) => _edit3D((r) => r.copyWith(alignX: v)),
        ),
        NumberField(
          key: const ValueKey('overLife.rotation3D.alignY'),
          label: 'System tilt Y (°)',
          value: r3.alignY,
          min: -180,
          max: 180,
          unit: '°',
          decimals: 0,
          onChanged: (v) => _edit3D((r) => r.copyWith(alignY: v)),
        ),
        NumberField(
          key: const ValueKey('overLife.rotation3D.thickness'),
          label: 'Edge thickness',
          value: r3.thickness,
          min: 0,
          max: 1,
          onChanged: (v) => _edit3D((r) => r.copyWith(thickness: v)),
        ),
      ],
      BoolField(
        key: const ValueKey('overLife.colorOn'),
        label: 'Color over lifetime',
        value: s.colorOverLifetime != null,
        onChanged: (on) => _editSettings(
          (x) => rebuildSettings(
            x,
            colorOverLifetime: on
                ? const PColor.gradient([Color(0xFFFFFFFF), Color(0x00FFFFFF)])
                : null,
          ),
        ),
      ),
      if (s.colorOverLifetime != null)
        PColorField(
          key: const ValueKey('overLife.color'),
          label: 'Color (×)',
          value: s.colorOverLifetime!,
          onChanged: (v) =>
              _editSettings((x) => x.copyWith(colorOverLifetime: v)),
        ),
      BoolField(
        key: const ValueKey('overLife.align'),
        label: 'Align to motion',
        value: s.alignToDirection,
        onChanged: (v) => _editSettings((x) => x.copyWith(alignToDirection: v)),
      ),
    ]);
  }
}
