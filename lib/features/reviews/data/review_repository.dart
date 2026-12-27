import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/review.dart';

/// reviews/{applicationId}_{reviewerId} — deterministic id enforces
/// one review per person per application (also in firestore.rules).
class ReviewRepository {
  ReviewRepository({FirebaseFirestore? firestore}) : _dbOverride = firestore;
  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  Stream<List<Review>> watchReviews() => _db
      .collection('reviews')
      .limit(200)
      .snapshots()
      .map(
        (snap) => snap.docs.map((d) {
          final m = d.data();
          return Review(
            id: d.id,
            applicationId: m['applicationId'] as String? ?? '',
            reviewerId: m['reviewerId'] as String? ?? '',
            revieweeId: m['revieweeId'] as String? ?? '',
            rating: (m['rating'] as num?)?.toInt() ?? 0,
            text: m['text'] as String? ?? '',
            reviewerName: m['reviewerName'] as String? ?? '',
          );
        }).toList(),
      );

  Future<void> submit(Review review) => _db
      .collection('reviews')
      .doc('${review.applicationId}_${review.reviewerId}')
      .set({
        'applicationId': review.applicationId,
        'reviewerId': review.reviewerId,
        'revieweeId': review.revieweeId,
        'rating': review.rating,
        'text': review.text,
        'reviewerName': review.reviewerName,
        'createdAt': FieldValue.serverTimestamp(),
      });
}
