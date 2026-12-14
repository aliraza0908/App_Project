import '../../../shared/models/app_entities.dart';

enum GigSort { newest, priceLow, priceHigh }

/// Pure gig search/filter/sort logic (unit-tested). Search matches
/// title, description, category and owner name.
List<TGig> filterGigs(
  List<TGig> gigs, {
  String query = '',
  String category = 'All',
  int? maxPrice,
  GigSort sort = GigSort.newest,
}) {
  final q = query.trim().toLowerCase();
  final result = gigs.where((g) {
    if (category != 'All' && g.category != category) return false;
    if (maxPrice != null && g.price > maxPrice) return false;
    if (q.isEmpty) return true;
    return '${g.title} ${g.description} ${g.category} ${g.owner}'
        .toLowerCase()
        .contains(q);
  }).toList();
  switch (sort) {
    case GigSort.priceLow:
      result.sort((a, b) => a.price.compareTo(b.price));
    case GigSort.priceHigh:
      result.sort((a, b) => b.price.compareTo(a.price));
    case GigSort.newest:
      break; // store list is already newest-first from Firestore
  }
  return result;
}
