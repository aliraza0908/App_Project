import '../../../shared/models/app_entities.dart';
import '../../../shared/search_match.dart';

enum GigSort { newest, priceLow, priceHigh }

/// Pure gig search/filter/sort logic (unit-tested). Search matches
/// title, description, category and owner name. A multi-word query
/// matches when every word appears somewhere in those fields, in any
/// order (so "ui flutter ali" finds Ali's Flutter UI gig).
List<TGig> filterGigs(
  List<TGig> gigs, {
  String query = '',
  String category = 'All',
  int? maxPrice,
  GigSort sort = GigSort.newest,
}) {
  final result = gigs.where((g) {
    if (category != 'All' && g.category != category) return false;
    if (maxPrice != null && g.price > maxPrice) return false;
    return matchesAllWords(
      '${g.title} ${g.description} ${g.category} ${g.owner}',
      query,
    );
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
