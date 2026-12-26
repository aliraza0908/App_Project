/// Domain entity: one rating/review after a completed application.
class Review {
  const Review({
    required this.id,
    required this.applicationId,
    required this.reviewerId,
    required this.revieweeId,
    required this.rating,
    required this.text,
    this.reviewerName = '',
  });
  final String id, applicationId, reviewerId, revieweeId, text, reviewerName;
  final int rating; // 1..5
}

/// Average + count for a user from their received reviews.
({double average, int count}) ratingSummary(List<Review> reviews, String uid) {
  final mine = reviews.where((r) => r.revieweeId == uid).toList();
  if (mine.isEmpty) return (average: 0, count: 0);
  final total = mine.fold<int>(0, (sum, r) => sum + r.rating);
  return (average: total / mine.length, count: mine.length);
}
