/// Allowed values for the `category` field (enum stored as a String).
import '../../../product/domain/product_logic.dart';

export '../../../product/domain/product_logic.dart' show GigPackage;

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
    this.packages = const [],
    this.views = 0,
    this.applicationsCount = 0,
    this.savesCount = 0,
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
  /// Basic/Standard/Premium tiers; empty means derive defaults.
  final List<GigPackage> packages;
  final int views;
  final int applicationsCount;
  final int savesCount;

  Gig copyWith({bool? isActive}) => Gig(
        id: id,
        title: title,
        category: category,
        price: price,
        deliveryDays: deliveryDays,
        description: description,
        contactEmail: contactEmail,
        isActive: isActive ?? this.isActive,
        imageUrl: imageUrl,
        ownerId: ownerId,
        ownerName: ownerName,
        createdAt: createdAt,
        updatedAt: updatedAt,
        packages: packages,
        views: views,
        applicationsCount: applicationsCount,
        savesCount: savesCount,
      );

  List<GigPackage> get effectivePackages =>
      packages.length == 3 ? packages : defaultPackages(price, deliveryDays);

  /// True when the editable fields are identical (used to skip empty updates).
  bool hasSameContent(Gig other) =>
      title == other.title &&
      category == other.category &&
      price == other.price &&
      deliveryDays == other.deliveryDays &&
      description == other.description &&
      contactEmail == other.contactEmail &&
      isActive == other.isActive &&
      imageUrl == other.imageUrl &&
      _packagesEqual(effectivePackages, other.effectivePackages);
}

/// Error with a message that is safe to show to the user.
class GigException implements Exception {
  const GigException(this.message);
  final String message;
  @override
  String toString() => message;
}

bool _packagesEqual(List<GigPackage> a, List<GigPackage> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].name != b[i].name || a[i].price != b[i].price ||
        a[i].deliveryDays != b[i].deliveryDays ||
        a[i].revisions != b[i].revisions ||
        a[i].features.join('|') != b[i].features.join('|')) return false;
  }
  return true;
}
