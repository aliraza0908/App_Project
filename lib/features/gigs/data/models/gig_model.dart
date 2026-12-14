import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/gig.dart';

/// Data model (DTO): knows the Firestore document shape and converts
/// to/from the [Gig] domain entity. Entities stay Firebase-free.
class GigModel extends Gig {
  const GigModel({
    super.id,
    required super.title,
    required super.category,
    required super.price,
    required super.deliveryDays,
    required super.description,
    required super.contactEmail,
    super.isActive,
    super.imageUrl,
    super.ownerId,
    super.ownerName,
    super.createdAt,
    super.updatedAt,
  });

  factory GigModel.fromEntity(Gig gig) => GigModel(
        id: gig.id,
        title: gig.title,
        category: gig.category,
        price: gig.price,
        deliveryDays: gig.deliveryDays,
        description: gig.description,
        contactEmail: gig.contactEmail,
        isActive: gig.isActive,
        imageUrl: gig.imageUrl,
        ownerId: gig.ownerId,
        ownerName: gig.ownerName,
        createdAt: gig.createdAt,
        updatedAt: gig.updatedAt,
      );

  /// Fields written to users/{uid}/gigs. Timestamps are added by the
  /// datasource with FieldValue.serverTimestamp(). `titleLower` is used
  /// for the case-insensitive duplicate check.
  Map<String, dynamic> toMap() => {
        'title': title,
        'titleLower': title.toLowerCase(),
        'category': category,
        'price': price,
        'deliveryDays': deliveryDays,
        'description': description,
        'contactEmail': contactEmail,
        'isActive': isActive,
        'imageUrl': imageUrl,
      };

  /// Fields written to the public top-level gigs listing.
  Map<String, dynamic> toPublicMap(String ownerId, String ownerName) => {
        'title': title,
        'category': category,
        'price': price,
        'deliveryDays': deliveryDays,
        'description': description,
        'isActive': isActive,
        'imageUrl': imageUrl,
        'ownerId': ownerId,
        'ownerName': ownerName,
      };

  factory GigModel.fromMap(String id, Map<String, dynamic> map) {
    final category = map['category'] as String?;
    return GigModel(
      id: id,
      title: map['title'] as String? ?? '',
      category: gigCategories.contains(category) ? category! : gigCategories.first,
      price: (map['price'] as num?)?.toInt() ?? 0,
      deliveryDays: (map['deliveryDays'] as num?)?.toInt() ?? 1,
      description: map['description'] as String? ?? '',
      contactEmail: map['contactEmail'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
      imageUrl: map['imageUrl'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      // Null while a new server timestamp is still pending.
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
