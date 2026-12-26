import 'package:flutter/foundation.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

typedef PhotoPicker = Future<XFile?> Function(
    ImageSource source, double maxSide);
typedef PhotoCropper = Future<XFile?> Function(
    String path, int maxSide, int quality);

/// Picks a photo, lets the user crop it, and returns a compressed JPG.
/// Resizing and compression run in native code, so the UI does not hang.
/// Returns null when the user cancels picking or cropping.
Future<XFile?> pickPhoto({
  required ImageSource source,
  double maxWidth = 1200,
  int imageQuality = 75,
  PhotoPicker picker = _pick,
  PhotoCropper cropper = _crop,
}) async {
  // Shrink very large photos before the crop screen loads them.
  final picked = await picker(source, maxWidth * 2);
  if (picked == null) return null;
  // Web and desktop have no native crop screen set up.
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return picked;
  }
  return cropper(picked.path, maxWidth.round(), imageQuality);
}

Future<XFile?> _pick(ImageSource source, double maxSide) =>
    ImagePicker().pickImage(
      source: source,
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: 90,
    );

Future<XFile?> _crop(String path, int maxSide, int quality) async {
  final file = await ImageCropper().cropImage(
    sourcePath: path,
    maxWidth: maxSide,
    maxHeight: maxSide,
    compressFormat: ImageCompressFormat.jpg,
    compressQuality: quality,
    uiSettings: [
      AndroidUiSettings(toolbarTitle: 'Crop photo', lockAspectRatio: false),
      IOSUiSettings(title: 'Crop photo'),
    ],
  );
  return file == null ? null : XFile(file.path);
}
