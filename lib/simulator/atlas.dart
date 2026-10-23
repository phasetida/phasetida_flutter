import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

class SpriteAtlas {
  SpriteAtlas(this.image, this.rects)
    : shader = ui.ImageShader(
        image,
        ui.TileMode.clamp,
        ui.TileMode.clamp,
        Float64List.fromList(const <double>[
          1,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          1,
        ]),
      );

  final ui.Image image;
  final List<ui.Rect> rects;
  final ui.ImageShader shader;

  void dispose() {
    shader.dispose();
    image.dispose();
  }
}

Future<(ui.Image, List<ui.Rect>)> buildTextureAtlas(
  List<ui.Image> images, {
  int maxWidth = 4096,
  int maxHeight = 4096,
}) async {
  final order = List<int>.generate(images.length, (i) => i);
  order.sort((a, b) => images[b].height.compareTo(images[a].height));

  var shelfY = 0;
  var shelfX = 0;
  var shelfHeight = 0;
  var atlasWidth = 0;
  final rects = List<ui.Rect?>.filled(images.length, null);

  for (final index in order) {
    final image = images[index];
    final width = image.width;
    final height = image.height;
    if (width > maxWidth || height > maxHeight) {
      throw StateError(
        'Sprite $index ($width x $height) exceeds atlas limits '
        '($maxWidth x $maxHeight)',
      );
    }
    if (shelfX + width > maxWidth) {
      shelfY += shelfHeight;
      shelfX = 0;
      shelfHeight = 0;
    }
    if (shelfY + height > maxHeight) {
      throw StateError('Texture atlas exceeds $maxWidth x $maxHeight');
    }
    rects[index] = ui.Rect.fromLTWH(
      shelfX.toDouble(),
      shelfY.toDouble(),
      width.toDouble(),
      height.toDouble(),
    );
    shelfX += width;
    shelfHeight = math.max(shelfHeight, height);
    atlasWidth = math.max(atlasWidth, shelfX);
  }

  final atlasHeight = shelfY + shelfHeight;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint();
  for (final index in order) {
    final rect = rects[index]!;
    canvas.drawImage(images[index], ui.Offset(rect.left, rect.top), paint);
  }
  final picture = recorder.endRecording();
  final atlas = await picture.toImage(atlasWidth, atlasHeight);
  picture.dispose();
  return (atlas, rects.cast<ui.Rect>());
}
