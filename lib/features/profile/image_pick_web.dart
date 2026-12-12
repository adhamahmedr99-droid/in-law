import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// A picture that has already been decoded, cropped and re-encoded in the
/// browser. [base64] is a JPEG with no data: prefix, ready for Firestore.
class PickedImage {
  const PickedImage({required this.base64, required this.width, required this.height});
  final String base64;
  final int width;
  final int height;
}

/// Opens the file picker, accepts one image, centre-crops it to
/// [maxWidth]x[maxHeight] (never upscaled), re-encodes it as JPEG and lowers the
/// quality until it fits under [maxChars]. A cancelled picker returns null.
/// Throws Exception('not-an-image'), Exception('too-large-source'),
/// Exception('decode-failed'), Exception('too-large-after-resize').
Future<PickedImage?> pickAndResizeImage({
  required int maxWidth,
  required int maxHeight,
  required int maxChars,
  int maxSourceBytes = 12 * 1024 * 1024,
}) async {
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = 'image/*';
  input.style.display = 'none';
  // The element is attached while the picker is open so the browser keeps it
  // alive, and removed again as soon as a file is chosen or the dialog closes.
  web.document.body?.append(input);

  final chosen = Completer<web.File?>();
  input.onchange = ((web.Event _) {
    final f = input.files?.item(0);
    input.remove();
    if (!chosen.isCompleted) chosen.complete(f);
  }).toJS;
  input.oncancel = ((web.Event _) {
    input.remove();
    if (!chosen.isCompleted) chosen.complete(null);
  }).toJS;
  input.click();

  final file = await chosen.future;
  if (file == null) return null;
  if (file.size > maxSourceBytes) throw Exception('too-large-source');
  if (!file.type.startsWith('image/')) throw Exception('not-an-image');

  final url = web.URL.createObjectURL(file);
  try {
    final img = web.HTMLImageElement();
    final loaded = Completer<void>();
    img.onload = ((web.Event _) {
      if (!loaded.isCompleted) loaded.complete();
    }).toJS;
    img.onerror = ((web.Event _) {
      if (!loaded.isCompleted) loaded.completeError(Exception('decode-failed'));
    }).toJS;
    img.src = url;
    await loaded.future;

    final srcW = img.naturalWidth.toDouble();
    final srcH = img.naturalHeight.toDouble();
    if (srcW <= 0 || srcH <= 0) throw Exception('decode-failed');

    // Centre-crop the source to the target aspect ratio.
    final targetAspect = maxWidth / maxHeight;
    var cropW = srcW;
    var cropH = srcH;
    var cropX = 0.0;
    var cropY = 0.0;
    if (srcW / srcH > targetAspect) {
      cropW = srcH * targetAspect;
      cropX = (srcW - cropW) / 2;
    } else {
      cropH = srcW / targetAspect;
      cropY = (srcH - cropH) / 2;
    }

    // Never upscale: if the source is smaller than the target box, keep it.
    var outW = cropW.round();
    var outH = cropH.round();
    if (outW > maxWidth) {
      outW = maxWidth;
      outH = (maxWidth / targetAspect).round();
    }

    PickedImage? attempt(int w, int h, double quality) {
      final canvas = web.HTMLCanvasElement()
        ..width = w
        ..height = h;
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
      if (ctx == null) throw Exception('decode-failed');
      final s = w / cropW;
      // Draw the whole picture shifted so the crop window lands on the canvas;
      // the canvas clips whatever falls outside it.
      ctx.drawImage(img, -cropX * s, -cropY * s, srcW * s, srcH * s);
      final dataUrl = canvas.toDataURL('image/jpeg', quality.toJS);
      final comma = dataUrl.indexOf(',');
      if (comma < 0) return null;
      final b64 = dataUrl.substring(comma + 1);
      if (b64.length > maxChars) return null;
      return PickedImage(base64: b64, width: w, height: h);
    }

    for (final quality in <double>[0.86, 0.72, 0.6]) {
      final ok = attempt(outW, outH, quality);
      if (ok != null) return ok;
    }
    final smaller = attempt((outW * 0.7).round(), (outH * 0.7).round(), 0.6);
    if (smaller != null) return smaller;
    throw Exception('too-large-after-resize');
  } finally {
    web.URL.revokeObjectURL(url);
  }
}
