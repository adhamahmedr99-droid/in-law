/// Non-web fallback. The app ships on the web; on any other platform the
/// picker reports that images cannot be chosen rather than pretending.
class PickedImage {
  const PickedImage({required this.base64, required this.width, required this.height});
  final String base64;
  final int width;
  final int height;
}

Future<PickedImage?> pickAndResizeImage({
  required int maxWidth,
  required int maxHeight,
  required int maxChars,
  int maxSourceBytes = 12 * 1024 * 1024,
}) async {
  throw Exception('not-supported');
}
