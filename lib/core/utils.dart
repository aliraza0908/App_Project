/// Small shared helpers (core layer: no feature knowledge here).

/// Stable positive int id for a Firestore document id. The presentation
/// layer of the secondary features keys lists by int; the real identity
/// is always the document id kept alongside it.
int stableIntId(String docId) => docId.hashCode & 0x3fffffff;

/// "10:24" style label for a message timestamp.
String timeLabel(DateTime? value) {
  if (value == null) return 'Now';
  final h = value.hour.toString().padLeft(2, '0');
  final m = value.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
