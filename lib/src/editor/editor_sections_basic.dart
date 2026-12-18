part of '../../particle_editor.dart';

/// Basic and principal sections of the side panel.
extension _EditorSectionsBasic on _EditorPanel {
  Widget _section(
    String id,
    String title,
    List<Widget> fields, {
    bool open = false,
  }) {
    const terms = {
      'principal':
          'start loop seed delay time lifetime speed rotation size color buffer space duration',
      'movement':
          'gravity force attractor velocity speed noise remap vortex drag damping',
      'trail': 'ribbon length width texture',
      'emission': 'burst rate distance count',
      'shape': 'radius arc cone offset hemisphere scale direction position',
      'sprite': 'texture frame animation tile',
      'overLife': 'size rotation speed color spin 3d',
      'render': 'sort blend order stretch filter flip',
      'bySpeed': 'color spin height size',
      'sub': 'birth death inherit probability',
    };
    final search = query.trim().toLowerCase();
    if (search.isNotEmpty &&
        !('$title ${terms[id]}'.toLowerCase().contains(search))) {
      return const SizedBox.shrink();
    }
    const icons = {
      'principal': Icons.tune,
      'emission': Icons.grain,
      'shape': Icons.category_outlined,
      'sprite': Icons.image_outlined,
      'movement': Icons.air,
      'trail': Icons.gesture,
      'sub': Icons.account_tree_outlined,
      'render': Icons.layers_outlined,
      'overLife': Icons.timeline,
      'bySpeed': Icons.speed,
    };
    return ExpansionTile(
      leading: Icon(icons[id] ?? Icons.adjust, color: _accent, size: 18),
      key: ValueKey(search.isEmpty ? 'section.$id' : 'search.$id'),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
      initiallyExpanded: open || search.isNotEmpty,
      childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      expandedAlignment: Alignment.centerLeft,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final field in fields)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: field),
          ],
        ),
      ],
    );
  }

  /// A switch for an optional number: on sets [fallback], off clears it.
  Widget _optionalNum({
    required String id,
    required String label,
    required PNum? value,
    required PNum fallback,
    required ValueChanged<PNum?> set,
    required double min,
    required double max,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      BoolField(
        key: ValueKey('$id.on'),
        label: label,
        value: value != null,
        onChanged: (on) => set(on ? fallback : null),
      ),
      if (value != null)
        PNumField(
          key: ValueKey('$id.value'),
          label: 'Value',
          value: value,
          min: min,
          max: max,
          onChanged: (v) => set(v),
        ),
    ],
  );

  /// A switch for an optional [PVec2]: on sets [fallback], off clears it.
  Widget _optionalVec({
    required String id,
    required String label,
    required PVec2? value,
    required PVec2 fallback,
    required ValueChanged<PVec2?> set,
    required double min,
    required double max,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      BoolField(
        key: ValueKey('$id.on'),
        label: label,
        value: value != null,
        onChanged: (on) => set(on ? fallback : null),
      ),
      if (value != null)
        PVec2Field(
          key: ValueKey('$id.value'),
          label: 'Value',
          value: value,
          min: min,
          max: max,
          onChanged: (v) => set(v),
        ),
    ],
  );

  Widget _principalSection(ParticleData d) {
    final s = d.settings;
    final t = s.time;
    return _section('principal', 'Main', [
      DurationField(
        key: const ValueKey('principal.duration'),
        label: 'Duration (s)',
        value: t.duration,
        maxSeconds: 10,
        onChanged: (v) => _editTime(
          (x) => x.copyWith(duration: v < _minDuration ? _minDuration : v),
        ),
      ),
      BoolField(
        key: const ValueKey('principal.loop'),
        label: 'Loop',
        value: t.loop,
        onChanged: (v) => _editTime((x) => x.copyWith(loop: v)),
      ),
      BoolField(
        key: const ValueKey('principal.prewarm'),
        label: 'Prewarm',
        value: t.prewarm,
        onChanged: (v) => _editTime((x) => x.copyWith(prewarm: v)),
      ),
      DurationField(
        key: const ValueKey('principal.startDelay'),
        label: 'Start delay (s)',
        value: t.startDelay,
        maxSeconds: 10,
        onChanged: (v) => _editTime(
          (x) => x.copyWith(startDelay: v.isNegative ? Duration.zero : v),
        ),
      ),
      PNumField(
        key: const ValueKey('principal.lifetime'),
        label: 'Lifetime (s)',
        value: t.lifetime,
        min: 0,
        max: 10,
        unit: 's',
        onChanged: (v) => _editTime((x) => x.copyWith(lifetime: v)),
      ),
      PNumField(
        key: const ValueKey('principal.startSpeed'),
        label: 'Start speed',
        value: s.startSpeed,
        min: 0,
        max: 2000,
        unit: 'px/s',
        onChanged: (v) => _editSettings((x) => x.copyWith(startSpeed: v)),
      ),
      PSizeField(
        key: const ValueKey('principal.startSize'),
        label: 'Start size (px)',
        value: s.startSize,
        min: 0,
        max: 300,
        onChanged: (v) => _editSettings((x) => x.copyWith(startSize: v)),
      ),
      PNumField(
        key: const ValueKey('principal.startRotation'),
        label: 'Start rotation (°)',
        value: s.startRotation,
        min: 0,
        max: 360,
        onChanged: (v) => _editSettings((x) => x.copyWith(startRotation: v)),
      ),
      PColorField(
        key: const ValueKey('principal.startColor'),
        label: 'Start color',
        value: s.startColor,
        onChanged: (v) => _editSettings((x) => x.copyWith(startColor: v)),
      ),
      IntField(
        key: const ValueKey('principal.maxParticles'),
        label: 'Max particles',
        value: s.maxParticles,
        min: 1,
        max: 5000,
        onChanged: (v) =>
            _editSettings((x) => x.copyWith(maxParticles: v < 1 ? 1 : v)),
      ),
      EnumField<ParticleSpace>(
        key: const ValueKey('principal.space'),
        label: 'Space',
        value: s.simulationSpace,
        values: ParticleSpace.values,
        labelOf: _spaceLabel,
        onChanged: (v) => _editSettings((x) => x.copyWith(simulationSpace: v)),
      ),
      EnumField<ParticleRingBuffer>(
        key: const ValueKey('principal.ringBuffer'),
        label: 'Ring buffer',
        value: s.ringBuffer,
        values: ParticleRingBuffer.values,
        labelOf: _ringLabel,
        onChanged: (v) => _editSettings((x) => x.copyWith(ringBuffer: v)),
      ),
      BoolField(
        key: const ValueKey('principal.seedOn'),
        label: 'Fixed seed',
        value: s.randomSeed != null,
        onChanged: (on) =>
            _editSettings((x) => rebuildSettings(x, randomSeed: on ? 0 : null)),
      ),
      if (s.randomSeed != null)
        IntField(
          key: const ValueKey('principal.seed'),
          label: 'Seed',
          value: s.randomSeed!,
          min: 0,
          max: 9999,
          onChanged: (v) => _editSettings((x) => x.copyWith(randomSeed: v)),
        ),
      BoolField(
        key: const ValueKey('principal.inheritOn'),
        label: 'Inherit velocity',
        value: s.inheritVelocity != null,
        onChanged: (on) => _editSettings(
          (x) => rebuildSettings(
            x,
            inheritVelocity: on ? const PNum.constant(1) : null,
          ),
        ),
      ),
      if (s.inheritVelocity != null)
        PNumField(
          key: const ValueKey('principal.inherit'),
          label: 'Inherited fraction',
          value: s.inheritVelocity!,
          min: 0,
          max: 2,
          onChanged: (v) =>
              _editSettings((x) => x.copyWith(inheritVelocity: v)),
        ),
    ], open: true);
  }

  Widget _emissionSection(ParticleData d) {
    final e = d.emission;
    return _section('emission', 'Emission', [
      NumberField(
        key: const ValueKey('emission.rate'),
        label: 'Rate per second',
        value: e.ratePerSecond,
        min: 0,
        max: 500,
        decimals: 1,
        onChanged: (v) =>
            _editEmission((x) => x.copyWith(ratePerSecond: v < 0 ? 0 : v)),
      ),
      NumberField(
        key: const ValueKey('emission.distance'),
        label: 'Rate over distance',
        value: e.rateOverDistance,
        min: 0,
        max: 2,
        onChanged: (v) =>
            _editEmission((x) => x.copyWith(rateOverDistance: v < 0 ? 0 : v)),
      ),
      IntField(
        key: const ValueKey('emission.duration'),
        label: 'Count per duration',
        value: e.rateOverDuration,
        min: 0,
        max: 500,
        onChanged: (v) =>
            _editEmission((x) => x.copyWith(rateOverDuration: v < 0 ? 0 : v)),
      ),
      for (var i = 0; i < e.bursts.length; i++) _burstFields(i, e.bursts[i]),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          key: const ValueKey('emission.addBurst'),
          onPressed: () => _editEmission(
            (x) => x.copyWith(
              bursts: [
                ...x.bursts,
                const PdBurst(time: Duration.zero, count: 30),
              ],
            ),
          ),
          child: const Text('Add burst'),
        ),
      ),
    ]);
  }

  Widget _burstFields(int i, PdBurst b) {
    final id = 'emission.burst$i';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x33808080)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Burst ${i + 1}',
                  style: _fieldTextStyle.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                key: ValueKey('$id.remove'),
                tooltip: 'Remove burst',
                icon: const Icon(Icons.close, size: 16),
                visualDensity: VisualDensity.compact,
                onPressed: () => _editEmission(
                  (x) => x.copyWith(bursts: List.of(x.bursts)..removeAt(i)),
                ),
              ),
            ],
          ),
          DurationField(
            key: ValueKey('$id.time'),
            label: 'Time (s)',
            value: b.time,
            maxSeconds: 10,
            onChanged: (v) => _editBurst(i, (x) => x.copyWith(time: v)),
          ),
          IntField(
            key: ValueKey('$id.count'),
            label: 'Count',
            value: b.count,
            min: 0,
            max: 300,
            onChanged: (v) => _editBurst(i, (x) => x.copyWith(count: v)),
          ),
          BoolField(
            key: ValueKey('$id.rangeOn'),
            label: 'Random count',
            value: b.countMax != null,
            onChanged: (on) => _editBurst(
              i,
              (x) => rebuildBurst(x, countMax: on ? x.count + 10 : null),
            ),
          ),
          if (b.countMax != null)
            IntField(
              key: ValueKey('$id.countMax'),
              label: 'To',
              value: b.countMax!,
              min: 0,
              max: 300,
              onChanged: (v) => _editBurst(i, (x) => x.copyWith(countMax: v)),
            ),
          IntField(
            key: ValueKey('$id.cycles'),
            label: 'Cycles (0 = until end)',
            value: b.cycles,
            min: 0,
            max: 20,
            onChanged: (v) => _editBurst(i, (x) => x.copyWith(cycles: v)),
          ),
          DurationField(
            key: ValueKey('$id.interval'),
            label: 'Interval (s)',
            value: b.interval,
            maxSeconds: 5,
            onChanged: (v) => _editBurst(i, (x) => x.copyWith(interval: v)),
          ),
          NumberField(
            key: ValueKey('$id.probability'),
            label: 'Probability',
            value: b.probability,
            min: 0,
            max: 1,
            onChanged: (v) => _editBurst(
              i,
              (x) => x.copyWith(probability: v.clamp(0.0, 1.0).toDouble()),
            ),
          ),
        ],
      ),
    );
  }
}
