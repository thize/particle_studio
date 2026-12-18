part of '../../particle_editor.dart';

/// The side panel: the systems and the sub-emitter path on top, then one
/// section per group of settings for the target system. Every field reports
/// the change as a function of the current value, through [onEdit].
class _EditorPanel extends StatelessWidget {
  final bool compact;
  final String query;
  final ValueChanged<String> onQuery, onMenu;
  final VoidCallback onReset;
  const _EditorPanel({
    required this.compact,
    required this.query,
    required this.onQuery,
    required this.onMenu,
    required this.onReset,
    required this.systems,
    required this.selected,
    required this.path,
    required this.textures,
    required this.onSelect,
    required this.onAdd,
    required this.onDuplicate,
    required this.onRemove,
    required this.onBack,
    required this.onEnter,
    required this.onCreateSub,
    required this.onRemoveSub,
    required this.onEdit,
  });

  final List<ParticleData> systems;

  final int selected;

  final List<_SubSlot> path;

  final List<ParticleEditorTexture> textures;

  final ValueChanged<int> onSelect;

  final VoidCallback onAdd;

  final VoidCallback onDuplicate;

  final VoidCallback onRemove;

  /// Keeps the first n levels of [path].
  final ValueChanged<int> onBack;

  final ValueChanged<_SubSlot> onEnter;

  final ValueChanged<_SubSlot> onCreateSub;

  final ValueChanged<_SubSlot> onRemoveSub;

  final void Function(ParticleData Function(ParticleData data) change) onEdit;

  @override
  Widget build(BuildContext context) {
    final target = _targetOf(systems, selected, path);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 5, 4, 4),
          child: Row(
            children: [
              const Text('INSPECTOR', style: _caption),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  onChanged: onQuery,
                  style: _fieldTextStyle,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 16),
                    hintText: 'Find property',
                    contentPadding: EdgeInsets.all(8),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Module actions',
                onSelected: (s) => s == 'reset' ? onReset() : onMenu(s),
                itemBuilder: (c) => [
                  const PopupMenuItem(
                    value: 'copy',
                    child: Text('Copy modules'),
                  ),
                  for (final action in ['Paste', 'Reset'])
                    for (final module in [
                      'settings',
                      'emission',
                      'motion',
                      'children',
                    ])
                      PopupMenuItem(
                        value: '$action.$module'.toLowerCase(),
                        child: Text('$action $module'),
                      ),
                  const PopupMenuItem(
                    value: 'reset',
                    child: Text('Reset system'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (compact)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 80),
            child: SingleChildScrollView(child: _systemBar()),
          ),
        if (path.isNotEmpty) _breadcrumb(),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            key: const ValueKey('editorPanelList'),
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
            children: [
              _principalSection(target),
              _emissionSection(target),
              _shapeSection(target),
              _spriteSection(target),
              _overLifetimeSection(target),
              _bySpeedSection(target),
              _movementSection(target),
              _trailSection(target),
              _renderSection(target),
              _subSection(target),
            ],
          ),
        ),
      ],
    );
  }

  Widget _systemBar() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < systems.length; i++)
          ChoiceChip(
            key: ValueKey('system.$i'),
            label: Text('System ${i + 1}'),
            selected: i == selected,
            onSelected: (_) => onSelect(i),
          ),
        TextButton(
          key: const ValueKey('system.add'),
          onPressed: onAdd,
          child: const Text('Add'),
        ),
        TextButton(
          key: const ValueKey('system.duplicate'),
          onPressed: onDuplicate,
          child: const Text('Duplicate'),
        ),
        TextButton(
          key: const ValueKey('system.remove'),
          onPressed: systems.length > 1 ? onRemove : null,
          child: const Text('Remove'),
        ),
      ],
    ),
  );

  /// The way down into sub-emitters: "System 1 › Birth". Each crumb
  /// goes back to its level.
  Widget _breadcrumb() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
    child: Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ActionChip(
          key: const ValueKey('crumb-0'),
          label: Text('System ${selected + 1}'),
          onPressed: () => onBack(0),
        ),
        for (var i = 0; i < path.length; i++) ...[
          const Text('›'),
          ActionChip(
            key: ValueKey('crumb-${i + 1}'),
            label: Text(_slotLabel(path[i])),
            onPressed: () => onBack(i + 1),
          ),
        ],
      ],
    ),
  );

  // Edits. Each one takes the current value from the target, so a change
  // always builds on the latest state.

  void _editSettings(PdSettings Function(PdSettings s) change) =>
      onEdit((d) => d.copyWith(settings: change(d.settings)));

  void _editTime(PdsTime Function(PdsTime t) change) =>
      _editSettings((s) => s.copyWith(time: change(s.time)));

  void _editRenderer(PdRenderer Function(PdRenderer r) change) =>
      _editSettings((s) => s.copyWith(renderer: change(s.renderer)));

  void _editStretch(PdStretch Function(PdStretch st) change) =>
      _editRenderer((r) {
        final stretch = r.stretch;
        return stretch == null ? r : r.copyWith(stretch: change(stretch));
      });

  void _editTrail(PdTrail Function(PdTrail t) change) => _editSettings((s) {
    final trail = s.trail;
    return trail == null ? s : s.copyWith(trail: change(trail));
  });

  void _editBySpeed(PdBySpeed Function(PdBySpeed b) change) =>
      _editSettings((s) {
        final bySpeed = s.bySpeed;
        return bySpeed == null ? s : s.copyWith(bySpeed: change(bySpeed));
      });

  void _editSpriteShape(PdShape Function(PdShape s) change) =>
      _editSettings((s) => s.copyWith(shape: change(s.shape)));

  void _editTile(PdTile Function(PdTile t) change) => _editSpriteShape((s) {
    final tile = s.tile;
    return tile == null ? s : withTile(s, change(tile));
  });

  void _editEmission(PdEmission Function(PdEmission e) change) =>
      onEdit((d) => d.copyWith(emission: change(d.emission)));

  void _editBurst(int i, PdBurst Function(PdBurst b) change) => _editEmission(
    (e) => e.copyWith(
      bursts: [
        for (var j = 0; j < e.bursts.length; j++)
          j == i ? change(e.bursts[j]) : e.bursts[j],
      ],
    ),
  );

  void _editShape(PdEmissionShape Function(PdEmissionShape s) change) =>
      _editEmission((e) => e.copyWith(shape: change(e.shape)));

  void _editMovement(PdMovement Function(PdMovement m) change) =>
      onEdit((d) => d.copyWith(movement: change(d.movement)));

  void _editNoise(PdMovementNoise Function(PdMovementNoise n) change) =>
      _editMovement((m) {
        final noise = m.noise;
        return noise == null ? m : m.copyWith(noise: change(noise));
      });

  void _editLimit(PdLimitVelocity Function(PdLimitVelocity l) change) =>
      _editMovement((m) {
        final limit = m.limitVelocity;
        return limit == null ? m : m.copyWith(limitVelocity: change(limit));
      });

  void _edit3D(PdRotation3D Function(PdRotation3D r) change) =>
      _editSettings((s) {
        final r3 = s.rotation3D;
        return r3 == null ? s : s.copyWith(rotation3D: change(r3));
      });

  void _editSub(PdSubEmitters Function(PdSubEmitters sub) change) =>
      onEdit((d) => d.copyWith(subEmitters: change(d.subEmitters)));

  /// Grid of the texture behind [s] (1 x 1 when it has none).
  (int, int) _gridFor(PdShape s) {
    final path = switch (s) {
      PdShapeImage i => i.shapePath,
      PdShapeRandomImage r => r.shapePaths.isEmpty ? null : r.shapePaths.first,
      _ => null,
    };
    for (final texture in textures) {
      if (texture.path == path) return (texture.rows, texture.columns);
    }
    return (1, 1);
  }
}
