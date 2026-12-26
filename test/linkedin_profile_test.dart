import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/theme.dart';
import 'package:talaash_app/data/store.dart';
import 'package:talaash_app/features/applications/presentation/applications_view_model.dart';
import 'package:talaash_app/features/auth/domain/usecases/account_actions.dart';
import 'package:talaash_app/features/auth/domain/usecases/sign_in.dart';
import 'package:talaash_app/features/auth/domain/usecases/sign_up.dart';
import 'package:talaash_app/features/auth/domain/usecases/social_sign_in.dart';
import 'package:talaash_app/features/auth/presentation/auth_view_model.dart';
import 'package:talaash_app/features/gigs/presentation/gigs_view_model.dart';
import 'package:talaash_app/features/messages/presentation/messages_view_model.dart';
import 'package:talaash_app/features/student/domain/linkedin_profile.dart';
import 'package:talaash_app/features/student/presentation/profile_widgets.dart';
import 'package:talaash_app/features/student/presentation/student_home.dart';

void main() {
  group('username + public URL', () {
    test('valid usernames pass, invalid/reserved fail with a reason', () {
      expect(usernameError('ali-raza'), isNull);
      expect(usernameError('Ali-Raza2'), isNull); // normalized lowercase
      expect(usernameError(''), isNull); // optional
      expect(usernameError('ab'), contains('at least 3'));
      expect(usernameError('ali raza'), contains('lowercase'));
      expect(usernameError('-ali'), contains('lowercase'));
      expect(usernameError('ali-'), contains('hyphen'));
      expect(usernameError('ali--raza'), contains('hyphen'));
      expect(usernameError('admin'), contains('reserved'));
      expect(isValidUsername('ali-raza'), isTrue);
      expect(isValidUsername(''), isFalse);
    });

    test('suggestion and public URL forms', () {
      expect(suggestUsername('Muhammad Ali Raza'), 'muhammad-ali-raza');
      expect(suggestUsername('Al'), '');
      expect(
        publicProfileUrl(username: 'Ali-Raza', uid: 'u1'),
        'https://talaash.microx.tech/in/ali-raza',
      );
      expect(publicProfileUrl(uid: 'u1'), 'https://talaash.microx.tech/in/u1');
      expect(publicProfileUrl(), '');
    });
  });

  group('open to + contact privacy', () {
    test('only known open-to options survive', () {
      expect(sanitizeOpenTo(['Internships', 'Nope', 'Mentorship']), [
        'Internships',
        'Mentorship',
      ]);
      expect(sanitizeOpenTo(null), isEmpty);
      expect(sanitizeOpenTo('Internships'), isEmpty);
    });

    test('contact visibility honors the owner choice', () {
      expect(
        canSeeContact(
          ContactPrivacy.everyone,
          viewerIsOwner: false,
          viewerIsConnection: false,
        ),
        isTrue,
      );
      expect(
        canSeeContact(
          ContactPrivacy.connections,
          viewerIsOwner: false,
          viewerIsConnection: false,
        ),
        isFalse,
      );
      expect(
        canSeeContact(
          ContactPrivacy.connections,
          viewerIsOwner: false,
          viewerIsConnection: true,
        ),
        isTrue,
      );
      expect(
        canSeeContact(
          ContactPrivacy.onlyMe,
          viewerIsOwner: false,
          viewerIsConnection: true,
        ),
        isFalse,
      );
      expect(
        canSeeContact(
          ContactPrivacy.onlyMe,
          viewerIsOwner: true,
          viewerIsConnection: false,
        ),
        isTrue,
      );
      // Unknown / missing values default to connections-only.
      expect(ContactPrivacy.fromValue(null), ContactPrivacy.connections);
      expect(ContactPrivacy.fromValue('junk'), ContactPrivacy.connections);
    });
  });

  group('feed tabs + sort', () {
    TPost post(
      int id, {
      String? owner,
      int likes = 0,
      int comments = 0,
      DateTime? at,
    }) => TPost(
      id,
      'Author $id',
      'Post $id',
      ownerId: owner,
      likes: likes,
      comments: List.filled(comments, 'c'),
      createdAt: at,
    );

    test('recent sorts newest first, undated last', () {
      final now = DateTime(2026, 12, 25, 12);
      final posts = [
        post(1, at: now.subtract(const Duration(days: 2))),
        post(2),
        post(3, at: now),
      ];
      expect(sortFeedPosts(posts, FeedSort.recent, now: now).map((p) => p.id), [
        3,
        1,
        2,
      ]);
      // Input list is not mutated.
      expect(posts.map((p) => p.id), [1, 2, 3]);
    });

    test('top ranks engagement, fresh posts still compete', () {
      final now = DateTime(2026, 12, 25, 12);
      final oldPopular = post(
        1,
        likes: 10,
        at: now.subtract(const Duration(days: 5)),
      );
      final freshQuiet = post(2, at: now);
      final freshLiked = post(3, likes: 2, comments: 1, at: now);
      final sorted = sortFeedPosts(
        [freshQuiet, oldPopular, freshLiked],
        FeedSort.top,
        now: now,
      );
      expect(sorted.first.id, 3);
      expect(sorted.last.id, 2);
    });

    test('network tab keeps only me + followed/connected authors', () {
      final posts = [
        post(1, owner: 'me'),
        post(2, owner: 'friend'),
        post(3, owner: 'stranger'),
        post(4),
      ];
      final network = networkFeedPosts(
        posts,
        myUid: 'me',
        networkUids: {'friend'},
      );
      expect(network.map((p) => p.id), [1, 2]);
    });
  });

  group('dashboard + prompts + interests', () {
    test('dashboard sums real post impressions only', () {
      final dashboard = dashboardFor(
        profileViews: 12,
        searchAppearances: 3,
        myPosts: [
          TPost(1, 'Ali', 'a', impressions: 40),
          TPost(2, 'Ali', 'b', impressions: 2),
        ],
      );
      expect(dashboard.profileViews, 12);
      expect(dashboard.postImpressions, 42);
      expect(dashboard.searchAppearances, 3);
      expect(dashboard.hasAny, isTrue);
      expect(
        dashboardFor(
          profileViews: 0,
          searchAppearances: 0,
          myPosts: const [],
        ).hasAny,
        isFalse,
      );
    });

    test('prompts only for what is actually missing', () {
      final prompts = suggestedPrompts(
        hasPhoto: true,
        hasCover: false,
        hasHeadline: true,
        hasAbout: true,
        hasUsername: false,
        openToWork: true,
        hasServices: true,
        hasExperience: true,
      );
      expect(prompts.map((p) => p.title), [
        'Add a cover banner',
        'Claim your public URL',
      ]);
    });

    test('interests parse, dedupe and cap', () {
      expect(parseInterests('AI, startups\nAI, , Flutter'), [
        'AI',
        'startups',
        'Flutter',
      ]);
      expect(interestsFrom(['AI', 'ai', 'Design']), ['AI', 'Design']);
      expect(interestsFrom(null), isEmpty);
    });
  });

  group('profile CV text + PDF', () {
    test('CV text carries real sections, PDF bytes are a real PDF', () {
      final cv = profileCvText(
        name: 'Ali Raza',
        headline: 'Flutter developer',
        location: 'Sahiwal',
        publicUrl: 'https://talaash.microx.tech/in/ali-raza',
        skills: 'Flutter, AI',
        services: const [
          ProfileEntry(title: 'Flutter app UI', detail: 'From PKR 15,000'),
        ],
        experience: const [
          ProfileEntry(title: 'Intern', detail: 'Micro X', year: '2026'),
        ],
        interests: const ['AI'],
      );
      expect(cv, contains('Ali Raza'));
      expect(cv, contains('Services'));
      expect(cv, contains('Flutter app UI'));
      expect(cv, contains('talaash.microx.tech/in/ali-raza'));

      final pdf = profileCvPdf(cv);
      final text = ascii.decode(pdf);
      expect(text.startsWith('%PDF-1.4'), isTrue);
      expect(text, contains('(Ali Raza) Tj'));
      expect(text.trimRight().endsWith('%%EOF'), isTrue);
      // Parentheses in content are escaped, never break the stream.
      final tricky = ascii.decode(profileCvPdf('A (test) \\ line'));
      expect(tricky, contains(r'(A \(test\) \\ line) Tj'));
    });
  });

  group('store profile extras', () {
    test('editProfile + open-to + cover update local state', () {
      final store = TalaashStore();
      store.editProfile(
        'Ali',
        'About',
        'Flutter',
        5,
        nextHeadline: 'Flutter developer',
        nextServices: [const ProfileEntry(title: 'App UI')],
        nextExperience: [const ProfileEntry(title: 'Intern')],
        nextInterests: ['AI'],
        nextContactPrivacy: 'only_me',
        nextPhone: '0300-1234567',
        nextShowPhone: true,
      );
      expect(store.headline, 'Flutter developer');
      expect(store.services.single.title, 'App UI');
      expect(store.experience.single.title, 'Intern');
      expect(store.interests, ['AI']);
      expect(store.contactPrivacy, 'only_me');
      expect(store.showPhone, isTrue);

      store.setOpenTo(enabled: true, options: ['Internships', 'Junk']);
      expect(store.openToWork, isTrue);
      expect(store.openTo, ['Internships']);

      store.setCoverUrl('https://example.com/cover.jpg');
      expect(store.coverUrl, contains('cover.jpg'));
      store.dispose();
    });

    test('claimUsername validates before any network write', () async {
      final store = TalaashStore();
      expect(await store.claimUsername('admin'), contains('reserved'));
      expect(await store.claimUsername('ali-raza'), isNull);
      expect(store.username, 'ali-raza');
      expect(store.publicProfileLink, contains('/in/ali-raza'));
      store.dispose();
    });

    test('impressions/search counters dedupe and skip self', () {
      final store = TalaashStore();
      // Signed out in tests: counters are a safe no-op.
      final post = TPost(1, 'Sara', 'hi', docId: 'p1', ownerId: 'sara');
      store.recordPostImpressions([post, post]);
      expect(post.impressions, 0);
      final member = TMember(1, 'Sara', 'Flutter', 5, 0, uid: 'sara');
      store.recordSearchAppearances([member]);
      expect(member.searchAppearances, 0);
      store.dispose();
    });
  });

  group('widgets', () {
    Future<void> pump(
      WidgetTester tester,
      Widget child, {
      bool wrap = true,
    }) async {
      final store = TalaashStore()
        ..signedIn = true
        ..name = 'Ali Raza'
        ..headline = 'Flutter developer'
        ..university = 'COMSATS University'
        ..city = 'Sahiwal';
      addTearDown(store.dispose);
      await tester.pumpWidget(
        TalaashScope(
          store: store,
          authViewModel: AuthViewModel(
            signIn: SignIn(store.authRepository),
            signUp: SignUp(store.authRepository),
            sendReset: SendPasswordReset(store.authRepository),
            checkVerified: CheckEmailVerified(store.authRepository),
            signOut: SignOut(store.authRepository),
            resendVerification: ResendVerification(store.authRepository),
            deleteAccount: DeleteAccount(store.authRepository),
            signInWithGoogle: SignInWithGoogle(store.authRepository),
            signInWithApple: SignInWithApple(store.authRepository),
            signInWithGitHub: SignInWithGitHub(store.authRepository),
            completeSocialSignUp: CompleteSocialSignUp(store.authRepository),
          ),
          gigsViewModel: GigsViewModel(store.gigRepository),
          applicationsViewModel: ApplicationsViewModel(store),
          messagesViewModel: MessagesViewModel(store),
          child: MaterialApp(
            theme: Pal.theme,
            home: wrap ? Scaffold(body: ListView(children: [child])) : child,
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('dashboard + open-to + prompts render real numbers', (
      tester,
    ) async {
      await pump(
        tester,
        Column(
          children: [
            const ProfileDashboardCard(
              dashboard: ProfileDashboard(
                profileViews: 12,
                postImpressions: 42,
                searchAppearances: 3,
              ),
            ),
            const OpenToCard(
              enabled: true,
              options: ['Internships'],
              note: '',
              editable: true,
            ),
            SuggestedPromptsCard(
              prompts: suggestedPrompts(
                hasPhoto: false,
                hasCover: true,
                hasHeadline: true,
                hasAbout: true,
                hasUsername: true,
                openToWork: true,
                hasServices: true,
                hasExperience: true,
              ),
              onAction: (_) {},
            ),
          ],
        ),
      );
      expect(find.text('Your dashboard'), findsOneWidget);
      expect(find.text('Private to you'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('Post impressions'), findsOneWidget);
      expect(find.text('Search appearances'), findsOneWidget);
      expect(find.text('Open to work'), findsOneWidget);
      expect(find.text('Add a profile photo'), findsOneWidget);
    });

    testWidgets('home shows summary, composer, tabs and sort', (tester) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, const StudentHomePage(), wrap: false);
      expect(find.text('Ali Raza'), findsWidgets);
      expect(find.text('Start a post'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
      expect(find.text('Photo'), findsOneWidget);
      expect(find.text('Article'), findsOneWidget);
      expect(find.text('For you'), findsOneWidget);
      expect(find.text('Network'), findsWidgets);
      expect(find.text('Sort by:'), findsOneWidget);
      expect(find.text('Connections'), findsOneWidget);
    });
  });

  group('expansion logic', () {
    test('reactions label + counts', () {
      expect(reactionLabel('celebrate'), 'Celebrate');
      expect(reactionLabel(null), 'Like');
      expect(reactionCounts({'a': 'like', 'b': 'love', 'c': 'like'}), {
        'like': 2,
        'love': 1,
      });
    });

    test('mentions extracted lowercase deduped', () {
      expect(extractMentions('Hi @Ali-Raza and @ali-raza, cc @sara.k'), [
        'ali-raza',
        'sara',
      ]);
      expect(extractMentions('no mentions'), isEmpty);
    });

    test('notification filters classify by type/route/title', () {
      expect(
        classifyNotification(type: 'mention'),
        NotificationFilter.mentions,
      );
      expect(
        classifyNotification(route: '/opportunities'),
        NotificationFilter.opportunities,
      );
      expect(
        classifyNotification(type: 'post_comment'),
        NotificationFilter.myPosts,
      );
      expect(
        notificationMatchesFilter(NotificationFilter.all, type: 'x'),
        isTrue,
      );
      expect(
        notificationMatchesFilter(
          NotificationFilter.mentions,
          title: 'Ali mentioned you',
        ),
        isTrue,
      );
    });

    test('catch-up: birthday opt-in, job change window, anniversary', () {
      final now = DateTime(2026, 12, 25);
      expect(
        isBirthdayToday(month: 12, day: 25, showBirthday: true, now: now),
        isTrue,
      );
      expect(
        isBirthdayToday(month: 12, day: 25, showBirthday: false, now: now),
        isFalse,
      );
      expect(isRecentJobChange(DateTime(2026, 12, 10), now: now), isTrue);
      expect(isRecentJobChange(DateTime(2026, 10, 1), now: now), isFalse);
      expect(anniversaryYears(DateTime(2024, 12, 25), now: now), 2);
      expect(anniversaryYears(DateTime(2024, 12, 24), now: now), 0);
    });

    test('poll results count real votes only', () {
      final r = pollResults(['A', 'B'], {'u1': 0, 'u2': 0, 'u3': 1, 'u4': 9});
      expect(r.counts, [2, 1]);
      expect(r.total, 3);
    });

    test('connection pair id is order-independent', () {
      expect(connectionPairId('b', 'a'), 'a_b');
      expect(connectionPairId('a', 'b'), 'a_b');
    });

    test('opportunity prefs match type + city', () {
      expect(
        opportunityMatchesPrefs(
          type: 'job',
          city: 'Lahore',
          preferredTypes: ['job'],
          preferredCity: 'lahore',
        ),
        isTrue,
      );
      expect(
        opportunityMatchesPrefs(
          type: 'gig',
          city: 'Lahore',
          preferredTypes: ['job'],
          preferredCity: '',
        ),
        isFalse,
      );
      expect(
        opportunityMatchesPrefs(
          type: 'gig',
          city: 'Karachi',
          preferredTypes: [],
          preferredCity: '',
        ),
        isTrue,
      );
    });

    test('recent searches dedupe + cap, presence labels honest', () {
      expect(pushRecentSearch(['Flutter'], 'flutter'), ['flutter']);
      expect(pushRecentSearch([], '  '), isEmpty);
      final now = DateTime(2026, 12, 25, 12);
      expect(presenceLabel(null, now: now), '');
      expect(
        presenceLabel(now.subtract(const Duration(minutes: 2)), now: now),
        'Active now',
      );
      expect(
        presenceLabel(now.subtract(const Duration(hours: 3)), now: now),
        'Active 3h ago',
      );
      expect(
        presenceLabel(now.subtract(const Duration(days: 30)), now: now),
        '',
      );
    });
  });
}
