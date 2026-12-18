part of particle_studio;

/// Fire-and-forget effects in the root overlay (Unity's "Stop Action:
/// Destroy"): the overlay entry is removed as soon as the last particle
/// dies, with no `removeEntry` bookkeeping in the effect itself.
class ParticleFx {
  ParticleFx._();

  /// Plays [particles] inside [rect] (root-overlay coordinates, see
  /// [rectOf]) and completes when every particle is gone. Configs must not
  /// loop forever, or it never completes.
  static Future<void> play(
    BuildContext context, {
    required List<ParticleData> particles,
    required Rect rect,
    double rotation = 0,
    double simulationSpeed = 1,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    final completer = Completer<void>();
    final controller = ParticleController();
    late final OverlayEntry entry;

    void onStateChanged() {
      if (controller.state != ParticleState.killed || completer.isCompleted) {
        return;
      }
      controller.removeListener(onStateChanged);
      if (entry.mounted) entry.remove();
      completer.complete();
    }

    controller.addListener(onStateChanged);
    entry = OverlayEntry(
      builder: (_) => Positioned.fromRect(
        rect: rect,
        child: ParticleImage(
          particlesData: particles,
          controller: controller,
          rotation: rotation,
          simulationSpeed: simulationSpeed,
        ),
      ),
    );
    overlay.insert(entry);
    return completer.future;
  }

  /// Bounds of the widget behind [key] in root-overlay coordinates, or null
  /// when it is not laid out.
  static Rect? rectOf(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final (Offset offset, Size size) = ParticleUtils.getOffsetAndSizefromKey(
      key,
      context,
    );
    return offset & size;
  }
}
