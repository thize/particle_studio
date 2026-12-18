/// Live particle editor, a debug tool in the spirit of Unity's Particle
/// System inspector: tweak the systems with live previews, undo and redo, then
/// copy the resulting Dart code.
library;

import 'dart:async';
import 'package:flutter/gestures.dart'
    show PointerScrollEvent, DragStartBehavior;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'dart:math' as math;

import 'package:flutter/services.dart';
// Keep the SDK Material API for compatibility across Flutter versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:particle_studio/particle_studio.dart';

part 'src/editor/basic_fields.dart';
part 'src/editor/project.dart';
part 'src/editor/studio.dart';
part 'src/editor/color_picker.dart';
part 'src/editor/curve_graph.dart';
part 'src/editor/value_fields.dart';
part 'src/editor/rebuild.dart';
part 'src/editor/editor_view.dart';
part 'src/editor/editor_preview.dart';
part 'src/editor/editor_sections.dart';
part 'src/editor/editor_sections_basic.dart';
part 'src/editor/editor_sections_labels.dart';
part 'src/editor/editor_sections_motion.dart';
part 'src/editor/editor_sections_render.dart';
part 'src/editor/editor_sections_shape.dart';

/// A texture offered by the editor's sprite picker.
class ParticleEditorTexture {
  /// Display name in the texture picker.
  final String name;

  /// Asset bundle key for the texture.
  final String path;

  /// Number of frames across each row.
  final int columns;

  /// Number of rows in the sprite sheet.
  final int rows;

  /// Creates a texture entry for the sprite and trail pickers.
  const ParticleEditorTexture(
    this.name,
    this.path, {
    this.columns = 1,
    this.rows = 1,
  });

  /// Whether the texture contains multiple frames.
  bool get isSheet => columns * rows > 1;
}
