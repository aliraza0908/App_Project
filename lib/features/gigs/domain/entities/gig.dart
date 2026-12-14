/// Allowed values for the `category` field (enum stored as a String).
const List<String> gigCategories = ['Development', 'Design', 'AI & Data', 'Writing', 'Marketing'];

/// Domain entity: one gig. Pure Dart — Firestore mapping lives in
/// data/models/gig_model.dart, so the domain never imports Firebase.
class Gig {
  const Gig({
    this.id = '',
    required this.title,
    required this.category,
    required this.price,
    required this.deliveryDays,
    required this.description,
    required this.contactEmail,
    this.isActive = true,
    this.imageUrl = '',
    this.ownerId = '',
    this.ownerName = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String category;
  final int price;
  final int deliveryDays;
  final String description;
  final String contactEmail;
  final bool isActive;
  final String imageUrl;
  final String ownerId;
  final String ownerName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// True when the editable fields are identical (used to skip empty updates).
  bool hasSameContent(Gig other) =>
      title == other.title &&
      category == other.category &&
      price == other.price &&
      deliveryDays == other.deliveryDays &&
      description == other.description &&
      contactEmail == other.contactEmail &&
      isActive == other.isActive &&
      imageUrl == other.imageUrl;
}

/// Error with a message that is safe to show to the user.
class GigException implements Exception {
  const GigException(this.message);
  final String message;
  @override
  String toString() => message;
}
