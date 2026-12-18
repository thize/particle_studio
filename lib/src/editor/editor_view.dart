part of '../../particle_editor.dart';

/// Undo steps kept.
const _maxHistory = 100;

/// Edits this close to the last saved step share its undo step, so a slider
/// drag is one undo.
const _coalesceWindow = Duration(milliseconds: 500);

/// Quiet time after an edit before the preview restarts.
const _reseekDelay = Duration(milliseconds: 300);

/// Pause before a finished one-shot effect plays again.
const _replayDelay = Duration(milliseconds: 600);

/// Shortest duration the editor keeps (zero breaks the emission rates).
const _minDuration = Duration(milliseconds: 50);

/// Layout width from which the panel sits beside the preview.
const _wideLayout = 900.0;

/// Width of the side panel in the wide layout.
const _panelWidth = 380.0;

/// Display names for built-in presets. Custom names pass through unchanged.
String _presetLabel(String name) => switch (name) {
  'sparkleBurst' => 'Sparkle burst',
  'glowLoop' => 'Glow loop',
  'sparkle' => 'Sparkle',
  'sparks' => 'Sparks',
  'fountain' => 'Fountain',
  'snow' => 'Snow',
  'smoke' => 'Smoke',
  _ => name,
};

/// Dart source of [systems], as the copy action puts it on the clipboard: one
/// system, or a list of them.
String _exportCode(List<ParticleData> systems) {
  if (systems.length == 1) return systems.first.toDart();
  final b = StringBuffer('[\n');
  for (final system in systems) {
    final indented = system
        .toDart()
        .split('\n')
        .map((line) => '  $line')
        .join('\n');
    b.write('$indented,\n');
  }
  b.write(']');
  return b.toString();
}

Duration _durationOf(double seconds) =>
    Duration(microseconds: (seconds * Duration.microsecondsPerSecond).round());

/// The system that the panel edits: the selected one, reached through [path].
ParticleData _targetOf(
  List<ParticleData> systems,
  int selected,
  List<_SubSlot> path,
) {
  var data = systems[selected];
  for (final slot in path) {
    data = _slotOf(data.subEmitters, slot) ?? data;
  }
  return data;
}

/// Live particle editor: the systems play in the preview while the panel
/// edits them. [textures] fill the sprite and trail pickers; [effects] are
/// offered by the Open menu; [onChanged] gets the systems after every change.
class ParticleEditorView extends StatefulWidget {
  /// Creates a live preview and inspector for the supplied systems.
  const ParticleEditorView({
    super.key,
    this.textures = const [],
    this.effects = const {},
    this.initialSystems,
    this.onChanged,
    this.onFrame,
    this.showMonitor = true,
    this.sessionId,
    this.onSave,
  });

  /// Textures offered for sprites and trails.
  final List<ParticleEditorTexture> textures;

  /// Effects that can be opened for editing, by name (e.g. the app's).
  final Map<String, List<ParticleData>> effects;

  /// Systems to start with (default: the first preset).
  final List<ParticleData>? initialSystems;

  /// Called with the edited systems after every change.
  final ValueChanged<List<ParticleData>>? onChanged;

  /// Optional host callback for persistent storage of versioned JSON.
  final ValueChanged<String>? onSave;

  /// A unique restoration key under a Flutter restoration scope.
  final String? sessionId;

  /// Receives the capture as PNG bytes instead of copying a data URL.
  final ValueChanged<Uint8List>? onFrame;

  /// Whether the performance monitor starts visible.
  final bool showMonitor;

  @override
  State<ParticleEditorView> createState() => _ParticleEditorViewState();
}

class _ParticleEditorViewState extends State<ParticleEditorView>
    with RestorationMixin {
  final _draft = RestorableString('');
  Timer? _saveDelay;
  @override
  String? get restorationId => widget.sessionId;
  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_draft, 'draft');
    if (_draft.value.isEmpty) return;
    try {
      _systems = _decodeProject(_draft.value);
      _visible = null;
      _sanitize();
    } on FormatException {
      _draft.value = '';
    }
  }

  void _scheduleDraft() {
    if (widget.sessionId == null) return;
    _saveDelay?.cancel();
    _saveDelay = Timer(const Duration(milliseconds: 500), () {
      try {
        _draft.value = ParticleProject.encode(
          _systems,
          names: List.generate(_systems.length, _name),
        );
      } on FormatException {
        _draft.value = '';
      }
    });
  }

  late List<ParticleData> _systems = _startSystems();
  int _selected = 0;
  List<_SubSlot> _path = const [];

  /// Earlier and later systems. Lists are replaced, never changed in place,
  /// so a stored list is a snapshot.
  final List<List<ParticleData>> _undo = [];
  final List<List<ParticleData>> _redo = [];
  DateTime? _lastPushAt;

  late final ParticleController _controller = ParticleController()
    ..addListener(_onControllerChanged);
  Timer? _reseekTimer;
  Timer? _replayTimer;

  bool _dark = true;
  bool _restartOnEdit = true;
  double _timeScale = 1;
  double _seconds = 0;
  double _boxSize = 160;
  Offset _offset = Offset.zero;
  final _scene = GlobalKey<_EditorPreviewState>();
  final _names = Expando<String>();
  final _muted = Expando<bool>();
  final _solo = Expando<bool>();
  final _selectedGroup = Expando<bool>();
  final _capture = GlobalKey();
  double _inspectorWidth = _panelWidth;
  bool _present = false, _stats = true;
  int _slide = 0;
  List<ParticleData>? _previewSlide;
  void _presentation(bool show) {
    setState(() {
      _present = show;
      _slide = 0;
      _previewSlide = null;
    });
  }

  void _changeSlide(int direction) {
    final slides = <List<ParticleData> Function()>[
      () => _previewSystems,
      for (final create in ParticlePresets.catalog.values) () => [create()],
      for (final effect in widget.effects.values)
        if (effect.isNotEmpty) () => effect,
    ];
    setState(() {
      _slide = (_slide + direction) % slides.length;
      _previewSlide = slides[_slide]();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _present) {
        _controller.simulate(Duration.zero);
        if (_controller.isPaused) _controller.resume();
      }
    });
  }

  String _query = '';
  ParticleData? _clipboard;
  Object? _lastField;
  List<ParticleData>? _visible;
  List<ParticleData> get _previewSystems {
    final anySolo = _systems.any((d) => _solo[d] == true);
    return _visible ??= [
      for (final d in _systems)
        if (_muted[d] != true && (!anySolo || _solo[d] == true)) d,
    ];
  }

  void _inheritMeta(ParticleData a, ParticleData b) {
    _names[b] = _names[a];
    _muted[b] = _muted[a];
    _solo[b] = _solo[a];
    _selectedGroup[b] = _selectedGroup[a];
  }

  @override
  void initState() {
    super.initState();
    _controller.collectTimings = _stats = widget.showMonitor;
  }

  @override
  void dispose() {
    _saveDelay?.cancel();
    _draft.dispose();
    _reseekTimer?.cancel();
    _replayTimer?.cancel();
    _controller.removeListener(_onControllerChanged);

    super.dispose();
  }

  List<ParticleData> _startSystems() {
    if (kIsWeb &&
        widget.initialSystems == null &&
        Uri.base.fragment.startsWith('studio=')) {
      try {
        final source = utf8.decode(
          base64Url.decode(Uri.base.fragment.substring(7)),
        );
        return _decodeProject(source);
      } catch (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Cannot open project link')),
            );
          }
        });
      }
    }
    final given = widget.initialSystems;
    if (given != null && given.isNotEmpty) return List.of(given);
    return [ParticlePresets.catalog.values.first()];
  }

  /// A one-shot effect that has ended plays again, so each tweak stays
  /// visible (unless it is paused).
  void _onControllerChanged() {
    if (_controller.state != ParticleState.killed || _controller.isPaused) {
      return;
    }
    _replayTimer?.cancel();
    _replayTimer = Timer(_replayDelay, () {
      if (!mounted) return;
      if (_controller.state == ParticleState.killed && !_controller.isPaused) {
        _controller.start();
      }
    });
  }

  /// Replaces the systems with [next]. The previous ones become an undo step,
  /// unless this change follows the last step closely.
  void _commit(List<ParticleData> next, {Object? field}) {
    final now = DateTime.now();
    setState(() {
      final last = _lastPushAt;
      if (field == null ||
          field != _lastField ||
          last == null ||
          now.difference(last) >= _coalesceWindow) {
        _undo.add(_systems);
        if (_undo.length > _maxHistory) _undo.removeAt(0);
        _redo.clear();
        _lastPushAt = now;
      }
      _lastField = field;
      _lastPushAt = now;
      _systems = next;
    });
    _changed();
  }

  List<ParticleData> _decodeProject(String source) {
    final next = ParticleProject.decode(source);
    final names = (jsonDecode(source) as Map)['names'];
    if (names is List) {
      for (final (i, n) in names.take(next.length).indexed) {
        if (n is String) _names[next[i]] = n;
      }
    }
    return next;
  }

  void _changed() {
    _visible = null;
    _scheduleDraft();
    widget.onChanged?.call(_systems);
    if (_restartOnEdit) _scheduleReseek();
  }

  /// After a quiet moment the preview starts over (or re-seeks to the time
  /// while paused).
  void _scheduleReseek() {
    _reseekTimer?.cancel();
    _reseekTimer = Timer(_reseekDelay, () {
      if (!mounted) return;
      if (_controller.isPaused) {
        _controller.simulate(_durationOf(_seconds));
      } else {
        _controller.simulate(Duration.zero);
      }
    });
  }

  /// Replaces the edited target: the selected system, or the sub-emitter that
  /// [_path] leads to.
  void _editTarget(ParticleData Function(ParticleData data) change) {
    final next = List<ParticleData>.of(_systems);
    next[_selected] = _replaceAlong(next[_selected], _path, 0, change);
    final old = _systems[_selected];
    _inheritMeta(old, next[_selected]);
    for (final (i, d) in _systems.indexed) {
      if (i != _selected &&
          d.emission.bursts.length == old.emission.bursts.length &&
          d.subEmitters.births.length == old.subEmitters.births.length &&
          d.subEmitters.deaths.length == old.subEmitters.deaths.length &&
          _selectedGroup[d] == true &&
          _selectedGroup[old] == true &&
          _path.isEmpty) {
        next[i] = change(d);
        _inheritMeta(d, next[i]);
      }
    }
    _commit(
      next,
      field: _activeField == null ? null : (_selected, _activeField),
    );
  }

  ParticleData _replaceAlong(
    ParticleData data,
    List<_SubSlot> path,
    int depth,
    ParticleData Function(ParticleData data) change,
  ) {
    if (depth == path.length) return change(data);
    final slot = path[depth];
    final child = _slotOf(data.subEmitters, slot);
    if (child == null) return data;
    final updated = _replaceAlong(child, path, depth + 1, change);
    return data.copyWith(
      subEmitters: _subWith(data.subEmitters, slot, updated),
    );
  }

  /// Sets the sub-emitter at [slot] of the target (null removes it).
  void _setSub(_SubSlot slot, ParticleData? child) {
    _editTarget(
      (data) =>
          data.copyWith(subEmitters: _subWith(data.subEmitters, slot, child)),
    );
  }

  void _createSub(_SubSlot slot) {
    _setSub(slot, _newSubSystem());
    _enter(slot);
  }

  void _select(int index) => setState(() {
    _selected = index;
    _path = const [];
  });

  void _enter(_SubSlot slot) => setState(() => _path = [..._path, slot]);

  /// Keeps the first [steps] levels of the path.
  void _back(int steps) => setState(() => _path = _path.sublist(0, steps));

  void _addSystem() {
    final next = [
      ..._systems,
      ParticleData(emission: const PdEmission(ratePerSecond: 20)),
    ];
    _select(next.length - 1);
    _commit(next);
  }

  void _duplicateSystem() {
    final next = List<ParticleData>.of(_systems)
      ..insert(_selected + 1, _systems[_selected].copyWith());
    _select(_selected + 1);
    _commit(next);
  }

  void _removeSystem() {
    if (_systems.length <= 1) return;
    final next = List<ParticleData>.of(_systems)..removeAt(_selected);
    _select(_selected > next.length - 1 ? next.length - 1 : _selected);
    _commit(next);
  }

  void _open(List<ParticleData> systems) {
    _select(0);
    _commit(List.of(systems));
  }

  void _undoStep() {
    if (_undo.isEmpty) return;
    setState(() {
      _redo.add(_systems);
      _systems = _undo.removeLast();
      _lastPushAt = null;
      _sanitize();
    });
    _changed();
  }

  void _redoStep() {
    if (_redo.isEmpty) return;
    setState(() {
      _undo.add(_systems);
      _systems = _redo.removeLast();
      _lastPushAt = null;
      _sanitize();
    });
    _changed();
  }

  /// Keeps the selection and the sub-emitter path valid after undo or redo.
  void _sanitize() {
    if (_selected >= _systems.length) _selected = _systems.length - 1;
    var data = _systems[_selected];
    var depth = 0;
    for (final slot in _path) {
      final child = _slotOf(data.subEmitters, slot);
      if (child == null) break;
      data = child;
      depth++;
    }
    _path = _path.sublist(0, depth);
  }

  void _seek(double seconds) {
    setState(() => _seconds = seconds);
    if (!_controller.isPaused) _controller.pause();
    _controller.simulate(_durationOf(seconds));
  }

  void _togglePause() => setState(() {
    if (_controller.isPaused) {
      _controller.resume();
    } else {
      _seconds = _controller.seconds;
      _controller.pause();
    }
  });

  void _restart() {
    setState(() => _seconds = 0);
    _controller.simulate(Duration.zero);
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _exportCode(_systems)));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Dart code copied')));
  }

  void _showCode() {
    final code = _exportCode(_systems);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dart code'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: SelectableText(
              code,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: code)),
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  List<PopupMenuEntry<List<ParticleData>>> _openItems(BuildContext context) => [
    PopupMenuItem<List<ParticleData>>(
      value: [const ParticleData()],
      child: const Text('New (empty)'),
    ),
    for (final entry in ParticlePresets.catalog.entries)
      PopupMenuItem<List<ParticleData>>(
        value: [entry.value()],
        child: Text(_presetLabel(entry.key)),
      ),
    for (final entry in widget.effects.entries)
      PopupMenuItem<List<ParticleData>>(
        value: entry.value,
        child: Text(entry.key),
      ),
  ];

  @override
  Widget build(BuildContext context) => Theme(
    data: _studioTheme(context),
    child: Builder(
      builder: (context) => CallbackShortcuts(
        bindings: {
          for (final mac in [true, false]) ...{
            SingleActivator(LogicalKeyboardKey.keyZ, control: !mac, meta: mac):
                _undoStep,
            SingleActivator(
              LogicalKeyboardKey.keyZ,
              control: !mac,
              meta: mac,
              shift: true,
            ): _redoStep,
            SingleActivator(
              LogicalKeyboardKey.keyS,
              control: !mac,
              meta: mac,
            ): () =>
                _project(context),
          },
          const SingleActivator(LogicalKeyboardKey.keyY, control: true):
              _redoStep,
          if (_present) ...{
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                _changeSlide(-1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                _changeSlide(1),
            const SingleActivator(LogicalKeyboardKey.space): _togglePause,
            const SingleActivator(LogicalKeyboardKey.keyP): () =>
                _scene.currentState?._snapshot(),
          },
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              _presentation(false),
          const SingleActivator(LogicalKeyboardKey.f9): () =>
              _presentation(!_present),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: _present
                ? null
                : AppBar(
                    automaticallyImplyLeading: false,
                    leading: Navigator.canPop(context)
                        ? const BackButton()
                        : null,
                    toolbarHeight: 54,
                    titleSpacing: 14,
                    title:
                        Navigator.canPop(context) &&
                            MediaQuery.sizeOf(context).width < 810
                        ? null
                        : Row(
                            children: [
                              const Icon(
                                Icons.blur_on,
                                color: _accent,
                                size: 29,
                              ),
                              const SizedBox(width: 9),
                              if (MediaQuery.sizeOf(context).width > 800)
                                const Flexible(
                                  child: Text(
                                    'Particle Studio',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                    actions: [
                      IconButton(
                        tooltip: 'Undo',
                        icon: const Icon(Icons.undo),
                        onPressed: _undo.isEmpty ? null : _undoStep,
                      ),
                      IconButton(
                        tooltip: 'Redo',
                        icon: const Icon(Icons.redo),
                        onPressed: _redo.isEmpty ? null : _redoStep,
                      ),
                      PopupMenuButton<List<ParticleData>>(
                        tooltip: 'Open',
                        icon: const Icon(Icons.folder_open),
                        onSelected: _open,
                        itemBuilder: _openItems,
                      ),
                      IconButton(
                        tooltip: 'Project JSON',
                        icon: const Icon(Icons.save_outlined),
                        onPressed: () => _project(context),
                      ),
                      if (MediaQuery.sizeOf(context).width > 690) ...[
                        IconButton(
                          tooltip: 'Change background',
                          icon: const Icon(Icons.contrast),
                          onPressed: () => setState(() => _dark = !_dark),
                        ),
                        IconButton(
                          tooltip: 'Monitor',
                          icon: Icon(
                            Icons.monitor_heart_outlined,
                            color: _stats ? _accent : null,
                          ),
                          onPressed: () => setState(() {
                            _controller.collectTimings = _stats = !_stats;
                          }),
                        ),
                        IconButton(
                          tooltip: 'Presentation (F9)',
                          icon: const Icon(Icons.fullscreen),
                          onPressed: () => _presentation(true),
                        ),
                        const VerticalDivider(
                          indent: 14,
                          endIndent: 14,
                          width: 30,
                        ),
                        Tooltip(
                          message: 'Code',
                          child: FilledButton.icon(
                            icon: const Icon(Icons.code),
                            label: const Text('Export Dart'),
                            onPressed: _showCode,
                          ),
                        ),
                      ] else
                        IconButton(
                          tooltip: 'Code',
                          icon: const Icon(Icons.code),
                          onPressed: _showCode,
                        ),
                      if (MediaQuery.sizeOf(context).width >= 354)
                        IconButton(
                          tooltip: 'Copy Dart code',
                          icon: const Icon(Icons.copy),
                          onPressed: _copy,
                        ),
                      const SizedBox(width: 6),
                    ],
                  ),
            body: LayoutBuilder(
              builder: (context, c) => _body(context, c.maxWidth, c.maxHeight),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _body(BuildContext context, double width, double height) {
    final wide = width >= _wideLayout;
    final tree = width >= 1180;
    final preview = _EditorPreview(
      key: _scene,
      onFrame: widget.onFrame,
      capture: _capture,
      onSlide: _changeSlide,
      slide: _slide,
      trackName: (data, i) => _names[data] ?? 'System ${i + 1}',
      stats: _stats,
      present: _present,
      onPresent: () => _presentation(true),
      onExit: () => _presentation(false),
      selected: _targetOf(_systems, _selected, _path),
      onShape: (shape) => _editTarget(
        (d) => d.copyWith(emission: d.emission.copyWith(shape: shape)),
      ),
      controller: _controller,
      systems: _previewSlide ?? _previewSystems,
      dark: _dark,
      boxSize: _boxSize,
      offset: _offset,
      timeScale: _timeScale,
      seconds: _seconds,
      restartOnEdit: _restartOnEdit,
      onMove: (offset) => setState(() => _offset = offset),
      onCenter: () => setState(() => _offset = Offset.zero),
      onBoxSize: (size) => setState(() => _boxSize = size),
      onTimeScale: (scale) => setState(() => _timeScale = scale),
      onSeek: _seek,
      onTogglePause: _togglePause,
      onRestart: _restart,
      onRestartOnEdit: (on) => setState(() => _restartOnEdit = on),
    );
    if (_present) return preview;
    final panel = _EditorPanel(
      compact: !tree,
      query: _query,
      onQuery: (s) => setState(() => _query = s),
      onReset: () => _editTarget((d) => ParticleData(events: d.events)),
      onMenu: (action) => _moduleMenu(action),

      systems: _systems,
      selected: _selected,
      path: _path,
      textures: widget.textures,
      onSelect: _select,
      onAdd: _addSystem,
      onDuplicate: _duplicateSystem,
      onRemove: _removeSystem,
      onBack: _back,
      onEnter: _enter,
      onCreateSub: _createSub,
      onRemoveSub: (slot) => _setSub(slot, null),
      onEdit: _editTarget,
    );
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tree) _hierarchy(context),
          Expanded(child: preview),
          MouseRegion(
            cursor: SystemMouseCursors.resizeColumn,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (e) => setState(
                () => _inspectorWidth = (_inspectorWidth - e.delta.dx).clamp(
                  350,
                  520,
                ),
              ),
              child: const VerticalDivider(width: 6, thickness: 1),
            ),
          ),
          SizedBox(width: _inspectorWidth, child: panel),
        ],
      );
    }
    return Column(
      children: [
        SizedBox(height: height * .49, child: preview),
        Expanded(child: panel),
      ],
    );
  }

  void _refresh(void Function() f) {
    setState(() {
      f();
      _visible = null;
    });
    _scheduleDraft();
  }
}
