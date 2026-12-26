import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:talaash_app/shared/pick_photo.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('large photo is limited, cropped and compressed', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final result = await pickPhoto(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 75,
      picker: (source, maxSide) async {
        expect(maxSide, 2400);
        return XFile('big.jpg');
      },
      cropper: (path, maxSide, quality) async {
        expect(path, 'big.jpg');
        expect(maxSide, 1200);
        expect(quality, 75);
        return XFile('small.jpg');
      },
    );
    expect(result?.path, 'small.jpg');
  });

  test('cancelling the picker does not open the cropper', () async {
    final result = await pickPhoto(
      source: ImageSource.gallery,
      picker: (_, _) async => null,
      cropper: (_, _, _) async => fail('cropper should not open'),
    );
    expect(result, isNull);
  });

  test('cancelling the crop uploads nothing', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final result = await pickPhoto(
      source: ImageSource.gallery,
      picker: (_, _) async => XFile('big.jpg'),
      cropper: (_, _, _) async => null,
    );
    expect(result, isNull);
  });
}
