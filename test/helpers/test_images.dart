import 'dart:typed_data';
import 'dart:ui' as ui;

/// A PNG of [width] × [height] pixels filled with [color], drawn by the engine. With a
/// [cornerRadius], its corners are rounded and transparent.
Future<Uint8List> createTestPng({
  required int width,
  required int height,
  ui.Color color = const ui.Color(0xFF1565C0),
  double cornerRadius = 0,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()..color = color;
  final area = ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());

  if (cornerRadius > 0) {
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(area, ui.Radius.circular(cornerRadius)),
      paint,
    );
  } else {
    canvas.drawRect(area, paint);
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();

  return png!.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
}

/// The width and the height of an encoded image.
Future<(int, int)> sizeOfImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final size = (frame.image.width, frame.image.height);
  frame.image.dispose();
  codec.dispose();

  return size;
}
