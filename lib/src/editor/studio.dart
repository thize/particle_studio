part of '../../particle_editor.dart';

const _accent = Color(0xffb4a0ff),
    _surface = Color(0xff191b24),
    _line = Color(0xff303240),
    _mint = Color(0xff68dec7);
const _caption = TextStyle(
  color: Color(0xffa6aabb),
  fontSize: 11,
  fontWeight: FontWeight.w600,
  letterSpacing: 1.2,
);
ThemeData _studioTheme(BuildContext context) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: _accent,
        brightness: Brightness.dark,
      ).copyWith(
        surface: _surface,
        primary: _accent,
        onPrimary: const Color(0xff231955),
        outlineVariant: _line,
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: _surface,
    fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
    visualDensity: VisualDensity.compact,
    dividerColor: _line,
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xff14151d),
      surfaceTintColor: Colors.transparent,
    ),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(iconSize: WidgetStatePropertyAll(19)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Color(0xff10121b),
      isDense: true,
      border: OutlineInputBorder(borderSide: BorderSide.none),
    ),
    sliderTheme: const SliderThemeData(
      trackHeight: 3,
      inactiveTrackColor: _line,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 5),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      tilePadding: EdgeInsets.symmetric(horizontal: 9),
      shape: Border(bottom: BorderSide(color: _line)),
      collapsedShape: Border(bottom: BorderSide(color: _line)),
    ),
  );
}

extension _Workbench on _ParticleEditorViewState {
  String _name(int i) => _names[_systems[i]] ?? 'System ${i + 1}';
  Future<void> _rename(BuildContext context, int i) async {
    final data = _systems[i];
    var name = _name(i);
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Rename system'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          onChanged: (v) => name = v,
          onFieldSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, name),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    if (mounted && result != null && result.trim().isNotEmpty) {
      _refresh(() => _names[data] = result.trim());
    }
  }

  void _moduleMenu(String action) {
    if (action == 'copy') {
      _clipboard = _targetOf(_systems, _selected, _path);
      return;
    }
    final source = action.startsWith('reset')
        ? const ParticleData()
        : _clipboard;
    if (source == null) return;
    _editTarget(
      (d) => switch (action.split('.').last) {
        'emission' => d.copyWith(emission: source.emission),
        'motion' => d.copyWith(movement: source.movement),
        'children' => d.copyWith(subEmitters: source.subEmitters),
        _ => d.copyWith(settings: source.settings),
      },
    );
  }

  Widget _hierarchy(BuildContext context) => Container(
    width: 214,
    decoration: const BoxDecoration(
      border: Border(right: BorderSide(color: _line)),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 10, 8, 10),
          child: Row(
            children: [
              const Expanded(child: Text('HIERARCHY', style: _caption)),
              IconButton(
                key: const ValueKey('system.add'),
                tooltip: 'Add system',
                onPressed: _addSystem,
                icon: const Icon(Icons.add, color: _accent),
              ),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            itemCount: _systems.length,
            onReorderItem: (i, j) {
              final next = List.of(_systems);
              final d = next.removeAt(i);
              next.insert(j, d);
              _select(next.indexOf(_systems[_selected]));
              _commit(next);
            },
            itemBuilder: (context, i) {
              final d = _systems[i];
              return Container(
                key: ValueKey('system.$i'),
                margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: i == _selected ? const Color(0xff332e50) : null,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ReorderableDragStartListener(
                          index: i,
                          child: const Icon(
                            Icons.drag_indicator,
                            size: 15,
                            color: Colors.grey,
                          ),
                        ),
                        InkWell(
                          onTap: () => _refresh(
                            () => _selectedGroup[d] = _selectedGroup[d] != true,
                          ),
                          child: Tooltip(
                            message: 'Link edits across checked systems',
                            child: Icon(
                              _selectedGroup[d] == true
                                  ? Icons.check_box
                                  : Icons.grain,
                              color: _accent,
                              size: 18,
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => _select(i),
                            onDoubleTap: () => _rename(context, i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 6,
                              ),
                              child: Text(
                                _name(i),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Solo',
                          onPressed: () =>
                              _refresh(() => _solo[d] = _solo[d] != true),
                          icon: Icon(
                            Icons.headphones_outlined,
                            color: _solo[d] == true ? _mint : null,
                            size: 16,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Visibility',
                          onPressed: () =>
                              _refresh(() => _muted[d] = _muted[d] != true),
                          icon: Icon(
                            _muted[d] == true
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                    for (final birth in [true, false])
                      for (final slot in [
                        _SubSlot(birth),
                        for (
                          var k = 0;
                          k <
                              (birth
                                      ? d.subEmitters.births
                                      : d.subEmitters.deaths)
                                  .length;
                          k++
                        )
                          _SubSlot(birth, k),
                      ])
                        if (_slotOf(d.subEmitters, slot) != null)
                          TextButton.icon(
                            onPressed: () {
                              _select(i);
                              _enter(slot);
                            },
                            icon: const Icon(
                              Icons.subdirectory_arrow_right,
                              size: 14,
                            ),
                            label: Text(_slotLabel(slot)),
                          ),
                  ],
                ),
              );
            },
          ),
        ),
        const Divider(height: 1),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Rename',
              onPressed: () => _rename(context, _selected),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              key: const ValueKey('system.duplicate'),
              tooltip: 'Duplicate',
              onPressed: _duplicateSystem,
              icon: const Icon(Icons.copy_all),
            ),
            IconButton(
              key: const ValueKey('system.remove'),
              tooltip: 'Remove',
              onPressed: _systems.length > 1 ? _removeSystem : null,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        const Divider(height: 1),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Double-click to rename. Drag to reorder. Link systems to edit them together.',
            style: TextStyle(fontSize: 12, height: 1.5, color: Colors.white54),
          ),
        ),
      ],
    ),
  );
  Future<void> _project(BuildContext context) async {
    String source = '';
    String? error;
    try {
      source = ParticleProject.encode(
        _systems,
        names: List.generate(_systems.length, _name),
      );
    } on FormatException catch (e) {
      error = e.message;
    }
    final text = TextEditingController(text: source);
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: const Text('Project JSON'),
          content: SizedBox(
            width: 550,
            child: TextField(
              controller: text,
              maxLines: 10,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
              decoration: InputDecoration(
                errorText: error,
                hintText: 'Paste a Particle Studio project',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: text.text)),
              child: const Text('Copy JSON'),
            ),
            if (widget.onSave != null)
              TextButton(
                onPressed: () {
                  try {
                    ParticleProject.decode(text.text);
                    widget.onSave!(text.text);
                    Navigator.pop(c);
                  } on FormatException {
                    update(() => error = 'Invalid project');
                  }
                },
                child: const Text('Save'),
              ),
            if (kIsWeb)
              TextButton(
                onPressed: () => Clipboard.setData(
                  ClipboardData(
                    text: Uri.base
                        .replace(
                          fragment:
                              'studio=${base64Url.encode(utf8.encode(text.text))}',
                        )
                        .toString(),
                  ),
                ),
                child: const Text('Copy link'),
              ),
            FilledButton(
              onPressed: () {
                try {
                  _open(_decodeProject(text.text));
                  Navigator.pop(c);
                } catch (_) {
                  update(() => error = 'Invalid or unsupported project');
                }
              },
              child: const Text('Load project'),
            ),
          ],
        ),
      ),
    );
  }
}
