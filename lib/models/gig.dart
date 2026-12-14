import 'package:cloud_firestore/cloud_firestore.dart';

/// Allowed values for the `category` field (enum stored as a String).
const List<String> gigCategories = ['Development', 'Design', 'AI & Data', 'Writing', 'Marketing'];

/// One gig document stored at users/{uid}/gigs/{gigId}.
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
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Fields written to Firestore. Timestamps are added by the repository
  /// with FieldValue.serverTimestamp(). `titleLower` is used for the
  /// case-insensitive duplicate check.
  Map<String, dynamic> toMap() => {
        'title': title,
        'titleLower': title.toLowerCase(),
        'category': category,
        'price': price,
        'deliveryDays': deliveryDays,
        'description': description,
        'contactEmail': contactEmail,
        'isActive': isActive,
      };

  factory Gig.fromMap(String id, Map<String, dynamic> map) {
    final category = map['category'] as String?;
    return Gig(
      id: id,
      title: map['title'] as String? ?? '',
      category: gigCategories.contains(category) ? category! : gigCategories.first,
      price: (map['price'] as num?)?.toInt() ?? 0,
      deliveryDays: (map['deliveryDays'] as num?)?.toInt() ?? 1,
      description: map['description'] as String? ?? '',
      contactEmail: map['contactEmail'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
      // Null while a new server timestamp is still pending.
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// True when the editable fields are identical (used to skip empty updates).
  bool hasSameContent(Gig other) =>
      title == other.title &&
      category == other.category &&
      price == other.price &&
      deliveryDays == other.deliveryDays &&
      description == other.description &&
      contactEmail == other.contactEmail &&
      isActive == other.isActive;
}
