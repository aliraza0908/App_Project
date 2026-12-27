import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/data/store.dart';

void main() {
  test('Store starts empty: no seeded/demo content', () {
    final store = TalaashStore();
    expect(store.posts, isEmpty);
    expect(store.gigs, isEmpty);
    expect(store.projects, isEmpty);
    expect(store.members, isEmpty);
    expect(store.applications, isEmpty);
    expect(store.chats, isEmpty);
    expect(store.reports, isEmpty);
    expect(store.alerts, isEmpty);
    expect(store.portfolio, isEmpty);
    store.dispose();
  });

  test('Likes and bookmarks affect only the selected post', () {
    final store = TalaashStore();
    store.createPost('First update', 'Update');
    store.createPost('Second update', 'Update');
    final a = store.posts[0], b = store.posts[1];
    final likesBefore = b.likes;
    store.toggleLike(a);
    expect(a.liked, true);
    expect(b.likes, likesBefore);
    store.togglePostSave(a);
    expect(a.saved, true);
    expect(b.saved, false);
    store.dispose();
  });

  test('Editing a gig changes an item instead of creating a duplicate', () {
    final store = TalaashStore();
    store.createGig(
      'Flutter UI',
      'Development',
      12000,
      'A gig description with length',
    );
    final count = store.gigs.length;
    final gig = store.gigs.first;
    store.editGig(
      gig,
      'Improved Flutter UI',
      'Development',
      22000,
      'An edited description with valid length',
    );
    expect(store.gigs.length, count);
    expect(gig.price, 22000);
    store.dispose();
  });

  test('Portfolio and chat actions change local state', () {
    final store = TalaashStore();
    store.addPortfolio(
      'Design System',
      description: 'Design tokens and UI patterns',
    );
    expect(
      store.portfolioDetails['Design System'],
      'Design tokens and UI patterns',
    );
    store.sendMessage('Hello, I am interested in this gig.');
    expect(store.chats.last.mine, true);
    store.dispose();
  });
}
