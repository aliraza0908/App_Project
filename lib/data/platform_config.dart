import 'package:cloud_firestore/cloud_firestore.dart';

/// Platform switches backed by the real Firestore document
/// config/platform — not local preferences. Admin writes here;
/// moderation and hiring screens read the same document, so a switch
/// actually changes behaviour for everyone. Missing document/fields
/// default to enabled.
class PlatformConfig {
  PlatformConfig._();

  static DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('config').doc('platform');

  static Stream<Map<String, bool>> watch() {
    try {
      return _doc.snapshots().map((snap) {
        final data = snap.data() ?? const {};
        return {
          'moderationEnabled': data['moderationEnabled'] != false,
          'hiringEnabled': data['hiringEnabled'] != false,
        };
      });
    } catch (_) {
      return Stream.value(const {
        'moderationEnabled': true,
        'hiringEnabled': true,
      });
    }
  }

  static Future<bool> update(String key, bool value) async {
    try {
      await _doc.set({
        key: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }
}
