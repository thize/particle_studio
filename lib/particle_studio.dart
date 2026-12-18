/// Simulates and renders configurable 2D particle systems in Flutter.
library particle_studio;

import 'dart:async';
import 'dart:typed_data' show Uint16List;
import 'dart:math';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

export 'package:vector_math/vector_math_64.dart' hide Colors;

part 'src/core/p_color.dart';
part 'src/core/p_num.dart';
part 'src/core/p_size.dart';
part 'src/core/p_vec2.dart';
part 'src/particle.dart';
part 'src/particle_controller.dart';
part 'src/particle_data/particle_data.dart';
part 'src/particle_data/src/pd_emission/pd_emission.dart';
part 'src/particle_data/src/pd_emission/pd_emission_shape.dart';
part 'src/particle_data/src/pd_events.dart';
part 'src/particle_data/src/pd_movement.dart';
part 'src/particle_data/src/pd_particle/pd_shape.dart';
part 'src/particle_data/src/pd_particle/pd_tile.dart';
part 'src/particle_data/src/pd_particle/pd_trail.dart';
part 'src/particle_data/src/pd_renderer.dart';
part 'src/particle_data/src/pd_settings.dart';
part 'src/particle_draw.dart';
part 'src/particle_emitter.dart';
part 'src/particle_emitter_simulation.dart';
part 'src/particle_emitter_spawn.dart';
part 'src/particle_fx.dart';
part 'src/particle_image_widget.dart';
part 'src/particle_painter.dart';
part 'src/particle_presets.dart';
part 'src/utils/bundle_extensions.dart';
part 'src/utils/curve_points.dart';
part 'src/utils/dart_code.dart';
part 'src/utils/ease_curve.dart';
part 'src/utils/utils.dart';
