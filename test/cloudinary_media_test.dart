import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/config/cloudinary_config.dart';
import 'package:talaash_app/features/media/data/cloudinary_media_repository.dart';
import 'package:talaash_app/features/media/domain/media_repository.dart';

void main() {
  group('CloudinaryMediaRepository', () {
    final repo = CloudinaryMediaRepository();

    test('config starts unconfigured with PENDING placeholders', () {
      // Once real values are filled in this test should be updated.
      if (CloudinaryConfig.cloudName == 'PENDING') {
        expect(CloudinaryConfig.isConfigured, isFalse);
      } else {
        expect(CloudinaryConfig.isConfigured, isTrue);
      }
    });

    test('upload fails cleanly while config is pending', () async {
      if (CloudinaryConfig.isConfigured) return;
      await expectLater(
        repo.uploadImage(
          uid: 'u1',
          folder: 'profile',
          bytes: Uint8List.fromList([1, 2, 3]),
          filename: 'photo.jpg',
        ),
        throwsA(isA<MediaException>()),
      );
    });

    test('payment screenshot upload fails cleanly while pending', () async {
      if (CloudinaryConfig.isConfigured) return;
      await expectLater(
        repo.uploadPaymentScreenshot(
          applicationId: 'app1',
          uid: 'u1',
          bytes: Uint8List.fromList([1, 2, 3]),
          filename: 'screenshot.png',
        ),
        throwsA(isA<MediaException>()),
      );
    });
  });
}
