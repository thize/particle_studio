part of particle_studio;

/// Decodes particle textures directly from a Flutter asset bundle.
extension RootBundleImage on AssetBundle {
  /// Decodes [key] straight from an ImmutableBuffer (no copy into the Dart
  /// heap); the codec is released once the frame is read.
  Future<ui.Image> loadImage(String key) async {
    final buffer = await loadBuffer(key);
    final codec = await ui.instantiateImageCodecFromBuffer(buffer);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }
}
