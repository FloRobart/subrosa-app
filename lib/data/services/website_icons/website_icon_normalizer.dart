import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';

/// Provides an instance of [WebsiteIconNormalizer].
final websiteIconNormalizerProvider = Provider<WebsiteIconNormalizer>((ref) {
  return const WebsiteIconNormalizer();
});

/// Turns the bytes downloaded from a website into a [WebsiteIcon]. They are decoded by
/// the engine of the application, which proves that they are an image (ICO, PNG, JPEG,
/// GIF, WebP or BMP), then drawn centred on a transparent square and re-encoded as a
/// PNG of [Constantes.websiteIconSide] pixels: the application never keeps nor shows
/// anything else than this PNG.
class WebsiteIconNormalizer {
  const WebsiteIconNormalizer();

  /// A pixel at least this opaque (out of 255) counts as opaque.
  static const int _opaqueAlpha = 250;

  /// A wider image is a banner or a logo with its name, not an icon.
  static const double _maxAspectRatio = 2;

  /// Bytes per pixel of [ui.ImageByteFormat.rawRgba], whose last byte is the alpha.
  static const int _bytesPerPixel = 4;

  /// The icon drawn from [bytes], null when they are not an image the engine decodes
  /// (an SVG, an HTML page, a truncated file) or when the image is too small, too large,
  /// too wide or fully transparent.
  Future<WebsiteIcon?> normalize(Uint8List bytes) async {
    if (bytes.isEmpty) {
      return null;
    }

    final image = await _decode(bytes);
    if (image == null) {
      return null;
    }

    try {
      return await _squareIconOf(image);
    } finally {
      image.dispose();
    }
  }

  /// The first frame of the image. Its size is read before decoding it, so that a huge
  /// image is refused, and a large one decoded straight to a reduced size.
  Future<ui.Image?> _decode(Uint8List bytes) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;

    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (!_hasIconProportions(descriptor.width, descriptor.height)) {
        return null;
      }

      final scale = _decodingScaleOf(descriptor.width, descriptor.height);
      codec = await descriptor.instantiateCodec(
        targetWidth: (descriptor.width * scale).round(),
        targetHeight: (descriptor.height * scale).round(),
      );
      final frame = await codec.getNextFrame();

      return frame.image;
    } on Exception {
      /* Not an image the engine knows: an SVG, an HTML error page, a truncated file */
      return null;
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  bool _hasIconProportions(int width, int height) {
    final shortSide = width < height ? width : height;
    final longSide = width < height ? height : width;
    if (shortSide < Constantes.websiteIconMinSourceSide) {
      return false;
    }

    if (longSide > Constantes.websiteIconMaxSourceSide) {
      return false;
    }

    return longSide / shortSide <= _maxAspectRatio;
  }

  /// 1 for an image up to twice the final side, less for a larger one: it is decoded
  /// straight to twice the final side, enough for a smooth reduction.
  double _decodingScaleOf(int width, int height) {
    final longSide = width < height ? height : width;
    const decodedSide = Constantes.websiteIconSide * 2;
    if (longSide <= decodedSide) {
      return 1;
    }

    return decodedSide / longSide;
  }

  /// [image] fitted and centred on a transparent square, then encoded as a PNG.
  Future<WebsiteIcon?> _squareIconOf(ui.Image image) async {
    const side = Constantes.websiteIconSide;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      _centredFitOf(image.width, image.height, side.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final square = await picture.toImage(side, side);
    picture.dispose();

    try {
      final pixels = await square.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (pixels == null || _isFullyTransparent(pixels)) {
        return null;
      }

      final png = await square.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) {
        return null;
      }

      return WebsiteIcon(
        pngBytes: png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        isOpaque: _hasOpaqueCorners(pixels, side),
      );
    } finally {
      square.dispose();
    }
  }

  /// The largest rectangle with the proportions of the image that fits in the square,
  /// centred in it.
  ui.Rect _centredFitOf(int width, int height, double side) {
    final scale = side / (width > height ? width : height);
    final fittedWidth = width * scale;
    final fittedHeight = height * scale;

    return ui.Rect.fromLTWH(
      (side - fittedWidth) / 2,
      (side - fittedHeight) / 2,
      fittedWidth,
      fittedHeight,
    );
  }

  bool _isFullyTransparent(ByteData pixels) {
    for (
      var alphaOffset = _bytesPerPixel - 1;
      alphaOffset < pixels.lengthInBytes;
      alphaOffset += _bytesPerPixel
    ) {
      if (pixels.getUint8(alphaOffset) != 0) {
        return false;
      }
    }

    return true;
  }

  /// True when the four corners of the square are opaque: the icon is a full tile. The
  /// corners are read one pixel inside, where the smoothing of the edges does not reach.
  bool _hasOpaqueCorners(ByteData pixels, int side) {
    final near = 1;
    final far = side - 2;
    final corners = [(near, near), (far, near), (near, far), (far, far)];

    return corners.every((corner) {
      final (x, y) = corner;
      final alphaOffset = (y * side + x) * _bytesPerPixel + _bytesPerPixel - 1;

      return pixels.getUint8(alphaOffset) >= _opaqueAlpha;
    });
  }
}
