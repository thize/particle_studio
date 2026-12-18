part of '../../particle_editor.dart';

/// Render and sub-emitter sections of the side panel.
extension _EditorSectionsRender on _EditorPanel {
  Widget _renderSection(ParticleData d) {
    final s = d.settings;
    final r = s.renderer;
    final stretch = r.stretch;
    return _section('render', 'Rendering', [
      EnumField<ParticleBlend>(
        key: const ValueKey('render.blend'),
        label: 'Blend mode',
        value: s.blend,
        values: ParticleBlend.values,
        labelOf: _blendLabel,
        onChanged: (v) => _editSettings((x) => x.copyWith(blend: v)),
      ),
      EnumField<ParticleSortMode>(
        key: const ValueKey('render.sort'),
        label: 'Sort order',
        value: r.sortMode,
        values: ParticleSortMode.values,
        labelOf: _sortLabel,
        onChanged: (v) => _editRenderer((x) => x.copyWith(sortMode: v)),
      ),
      IntField(
        key: const ValueKey('render.order'),
        label: 'Order in layer',
        value: r.sortingOrder,
        min: -10,
        max: 10,
        onChanged: (v) => _editRenderer((x) => x.copyWith(sortingOrder: v)),
      ),
      BoolField(
        key: const ValueKey('render.stretchOn'),
        label: 'Stretch by speed',
        value: stretch != null,
        onChanged: (on) => _editRenderer(
          (x) => rebuildRenderer(x, stretch: on ? const PdStretch() : null),
        ),
      ),
      if (stretch != null) ...[
        NumberField(
          key: const ValueKey('render.lengthScale'),
          label: 'Length scale',
          value: stretch.lengthScale,
          min: 0,
          max: 3,
          onChanged: (v) => _editStretch((st) => st.copyWith(lengthScale: v)),
        ),
        NumberField(
          key: const ValueKey('render.speedScale'),
          label: 'Speed scale',
          value: stretch.speedScale,
          min: 0,
          max: 0.5,
          onChanged: (v) => _editStretch((st) => st.copyWith(speedScale: v)),
        ),
      ],
      NumberField(
        key: const ValueKey('render.flipX'),
        label: 'Flip X',
        value: r.flipX,
        min: 0,
        max: 1,
        onChanged: (v) => _editRenderer(
          (x) => x.copyWith(flipX: v.clamp(0.0, 1.0).toDouble()),
        ),
      ),
      NumberField(
        key: const ValueKey('render.flipY'),
        label: 'Flip Y',
        value: r.flipY,
        min: 0,
        max: 1,
        onChanged: (v) => _editRenderer(
          (x) => x.copyWith(flipY: v.clamp(0.0, 1.0).toDouble()),
        ),
      ),
      EnumField<FilterQuality>(
        key: const ValueKey('render.filter'),
        label: 'Filter',
        value: r.filterQuality,
        values: FilterQuality.values,
        labelOf: _filterLabel,
        onChanged: (v) => _editRenderer((x) => x.copyWith(filterQuality: v)),
      ),
      BoolField(
        key: const ValueKey('render.maxOn'),
        label: 'Limit size',
        value: r.maxSize != null,
        onChanged: (on) => _editRenderer(
          (x) => rebuildRenderer(x, maxSize: on ? 100.0 : null),
        ),
      ),
      if (r.maxSize != null)
        NumberField(
          key: const ValueKey('render.maxSize'),
          label: 'Max size (px)',
          value: r.maxSize!,
          min: 1,
          max: 500,
          decimals: 0,
          onChanged: (v) =>
              _editRenderer((x) => x.copyWith(maxSize: v < 1 ? 1 : v)),
        ),
    ]);
  }

  Widget _subSection(ParticleData d) {
    final sub = d.subEmitters;
    return _section('sub', 'Sub-emitters', [
      _slotRow(_SubSlot.birth, sub.birth),
      _slotRow(_SubSlot.death, sub.death),
      for (final birth in [true, false]) ...[
        for (final (i, child) in (birth ? sub.births : sub.deaths).indexed)
          _slotRow(_SubSlot(birth, i), child),
        if ((birth ? sub.birth : sub.death) != null)
          TextButton.icon(
            onPressed: () => onCreateSub(
              _SubSlot(birth, (birth ? sub.births : sub.deaths).length),
            ),
            icon: const Icon(Icons.add),
            label: Text(birth ? 'Add birth emitter' : 'Add death emitter'),
          ),
      ],
      NumberField(
        key: const ValueKey('sub.probability'),
        label: 'Probability',
        value: sub.probability,
        min: 0,
        max: 1,
        onChanged: (v) => _editSub(
          (x) => x.copyWith(probability: v.clamp(0.0, 1.0).toDouble()),
        ),
      ),
      Text('Inherit from parent', style: _fieldTextStyle),
      for (final inherit in PdSubInherit.values)
        CheckboxListTile(
          key: ValueKey('sub.inherit.${inherit.name}'),
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(_inheritLabel(inherit), style: _fieldTextStyle),
          value: sub.inherit.contains(inherit),
          onChanged: (on) => _editSub((x) {
            final inherits = {...x.inherit};
            if (on ?? false) {
              inherits.add(inherit);
            } else {
              inherits.remove(inherit);
            }
            return x.copyWith(inherit: inherits);
          }),
        ),
    ]);
  }

  /// One sub-emitter slot: create it, or enter, or remove it.
  Widget _slotRow(_SubSlot slot, ParticleData? child) {
    final id = slot.name;
    return Row(
      children: [
        Expanded(
          child: Text(
            _slotLabel(slot),
            style: _fieldTextStyle.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        if (child == null)
          TextButton(
            key: ValueKey('sub.$id.create'),
            onPressed: () => onCreateSub(slot),
            child: const Text('Create'),
          )
        else ...[
          TextButton(
            key: ValueKey('sub.$id.edit'),
            onPressed: () => onEnter(slot),
            child: const Text('Edit'),
          ),
          TextButton(
            key: ValueKey('sub.$id.remove'),
            onPressed: () => onRemoveSub(slot),
            child: const Text('Remove'),
          ),
        ],
      ],
    );
  }
}
