# Talaash — Software Architecture

> Ye document presentation ke liye hai: har section mein pehle concept,
> phir **Talaash mein kahan use hua** (exact file paths ke saath).

## 1. Flutter Software Architecture (Overall Picture)

Talaash ek **feature-first** Flutter app hai jis mein do mashhoor patterns
combine kiye gaye hain:

- **MVVM** (Model–View–ViewModel) — presentation layer ke andar:
  screen (View) sirf UI dikhati hai, state aur actions ViewModel ke paas hain.
- **Clean Architecture** — poori app ki layering:
  `presentation → domain ← data`. Domain sab se andar hai aur kisi
  framework (Flutter/Firebase) ko nahi janta.

Backend Firebase hai: **Firebase Auth** (accounts) + **Cloud Firestore**
(real-time database). Koi demo/seed data nahi — app khali lists se start
hoti hai aur sign-in ke baad Firestore streams se real data hydrate hota hai.

```
┌─────────────────────────────────────────────────────────────┐
│ PRESENTATION   Views (widgets) + ViewModels (ChangeNotifier)│
│                lib/features/*/presentation/                  │
├─────────────────────────────────────────────────────────────┤
│ DOMAIN         Entities + Use Cases + Repository INTERFACES  │
│                lib/features/*/domain/   (pure Dart)          │
├─────────────────────────────────────────────────────────────┤
│ DATA           Models (DTO) + Datasources + Repository IMPLS │
│                lib/features/*/data/  →  Firebase            │
└─────────────────────────────────────────────────────────────┘
        core/   theme, routing, validators, utils
        shared/ reusable widgets + shared presentation models
        data/   secondary features ke repositories + app store
```

**Dependency rule:** teer (arrow) hamesha andar ki taraf hai.
Presentation domain ko janti hai, data domain ko implement karti hai,
lekin **domain kisi ko nahi janta** — is liye business logic Firebase
badalne par bhi nahi badalti, aur unit-test ho sakti hai.

Chaaron core features — **auth, gigs, applications, messages** — full
teen layers mein hain. Baqi screens (student/client/admin) feature
folders ke `presentation/` mein organized hain aur shared store +
`lib/data/` repositories use karti hain (Section 4).

## 2. MVVM — View / ViewModel / Model

| Role | Matlab | Talaash mein |
|---|---|---|
| **View** | Widget jo UI render kare, taps forward kare. Business logic nahi. | `lib/features/gigs/presentation/my_gigs.dart`, `gig_form.dart` |
| **ViewModel** | `ChangeNotifier` class: screen ki state (loading/error/lists) + actions. View ko `notifyListeners()` se update karta hai. | `lib/features/gigs/presentation/gigs_view_model.dart` |
| **Model** | Data ki shape: domain entity + Firestore DTO. | `domain/entities/gig.dart`, `data/models/gig_model.dart` |

### Practical example — Gigs feature end-to-end

1. **View** `my_gigs.dart` sirf `TalaashScope.gigs(context)` se
   `GigsViewModel` leta hai, `watchMyGigs()` stream ko `StreamBuilder`
   mein dikhata hai, delete tap par `viewModel.deleteGig(id)` call karta hai.
   View ko Firestore ka naam tak nahi pata.
2. **ViewModel** `gigs_view_model.dart` use cases ko call karta hai:
   `WatchMyGigs`, `CreateGig`, `UpdateGig`, `DeleteGig`
   (`domain/usecases/gig_usecases.dart`).
3. **Model** `Gig` entity pure Dart hai; `GigModel` usi ko extend karke
   Firestore `toMap()/fromMap()` deta hai.

Baaki ViewModels:

- `lib/features/auth/presentation/auth_view_model.dart` — loading/error
  state, sign-in/sign-up/reset/verify actions. Views:
  `lib/shared/widgets/editors.dart` (`AuthEditor`) + auth screens.
- `lib/features/applications/presentation/applications_view_model.dart`
- `lib/features/messages/presentation/messages_view_model.dart`
- Secondary features ke liye shared ViewModel/state holder:
  `lib/data/store.dart` (`TalaashStore extends ChangeNotifier`),
  jo `TalaashScope` (`lib/data/app_scope.dart`, ek `InheritedNotifier`)
  ke zariye har View ko milta hai. Jab store `notifyListeners()` karta
  hai, dependent widgets rebuild ho jate hain — yehi MVVM ka
  data-binding hai, bina kisi state-management package ke.

**Faida (presentation point):** View dumb hai, is liye UI change karne se
logic nahi tootti; ViewModel test ho sakta hai bina widget pump kiye.

## 3. Clean Architecture — Layers, Entities, Use Cases, Repositories

### 3.1 Presentation layer
`lib/features/<feature>/presentation/` — Views + ViewModels.
Sirf domain (entities/use cases) aur core/shared ko import karti hai,
Firebase ko kabhi nahi.

### 3.2 Domain layer (sab se andar, pure Dart)
`lib/features/<feature>/domain/`

- **Entities** — business objects, koi Firebase type nahi:
  `auth/domain/entities/app_user.dart`,
  `gigs/domain/entities/gig.dart`,
  `applications/domain/entities/application.dart`,
  `messages/domain/entities/chat.dart` (`ChatThread`, `ChatMessage`).
- **Use cases** — ek class = ek business action, `call()` se chalti hai:
  `auth/domain/usecases/sign_in.dart` (`SignIn`),
  `sign_up.dart`, `account_actions.dart`;
  `gigs/domain/usecases/gig_usecases.dart`;
  `applications/domain/usecases/application_usecases.dart`
  (`ApplyToTarget`, `UpdateApplicationStatus`, ...);
  `messages/domain/usecases/message_usecases.dart`
  (`WatchThreads`, `SendMessage`, `StartChat`, ...).
- **Repository interfaces** — abstract classes, contract define karti hain:
  `auth/domain/repositories/auth_repository.dart`,
  `gigs/domain/repositories/gig_repository.dart`,
  `applications/domain/repositories/application_repository.dart`,
  `messages/domain/repositories/message_repository.dart`.

### 3.3 Data layer
`lib/features/<feature>/data/`

- **Models (DTOs)** — entity + Firestore mapping:
  `gigs/data/models/gig_model.dart` (`GigModel extends Gig`),
  `applications/data/models/application_model.dart`,
  `messages/data/models/message_model.dart`.
  **Entity vs Model:** entity business ki zuban bolti hai
  (`createdAt` ek `DateTime` hai); model database ki zuban
  (Firestore `Timestamp`, `titleLower` jaisi query fields).
  Database badle to sirf model badlega, entity nahi.
- **Datasources** — asal Firebase calls, sirf yahan:
  `auth/data/datasources/firebase_auth_datasource.dart`,
  `gigs/data/datasources/gig_firestore_datasource.dart`,
  `applications/data/datasources/application_firestore_datasource.dart`,
  `messages/data/datasources/message_firestore_datasource.dart`.
- **Repository implementations** — interface ko datasource se jodti hain:
  `auth/data/repositories/auth_repository_impl.dart`, waghera.
  Yehi **Repository Pattern** hai: upar wali layers ko nahi pata data
  Firestore se aa raha hai, cache se, ya test fake se.

### 3.4 Dependency Injection (composition root)
`lib/main.dart` object graph haath se banata hai — koi DI framework nahi:

```
FirebaseAuthDatasource → AuthRepositoryImpl → SignIn/SignUp/... → AuthViewModel
GigFirestoreDatasource → GigRepositoryImpl → GigsViewModel
        ↓ sab TalaashScope (InheritedNotifier) se Views tak
```

Isi wajah se tests mein fake repository de kar ViewModel test ho sakta hai.

## 4. Organized Code with App Architecture

### Folder tree

```
lib/
  main.dart                  # composition root (DI) + app start
  firebase_options.dart      # Firebase client config (generated)
  core/
    theme.dart               # colors + ThemeData (Pal)
    router.dart              # 52 named routes (Nav)
    validators.dart          # form validation rules
    utils.dart               # shared helpers
  features/
    auth/                    # FULL Clean Architecture
      domain/{entities,repositories,usecases}/
      data/{datasources,models,repositories}/
      presentation/          # auth_view_model.dart + 8 screens
    gigs/                    # FULL Clean Architecture
      domain/ data/ presentation/   # gigs_view_model + gig screens
    applications/            # FULL Clean Architecture
      domain/ data/ presentation/
    messages/                # FULL Clean Architecture
      domain/ data/ presentation/
    student/presentation/    # baqi student screens
    client/presentation/     # baqi client screens
    admin/presentation/      # admin screens
  data/
    store.dart               # TalaashStore: shared state + hydration
    app_scope.dart           # TalaashScope (InheritedNotifier)
    matching.dart            # explainable talent ranking (rule-based)
    post_repository.dart  project_repository.dart
    notification_repository.dart  portfolio_repository.dart
    saved_repository.dart  user_repository.dart  report_repository.dart
  shared/
    widgets/                 # pieces.dart, media.dart, search.dart, editors.dart
    models/app_entities.dart # TPost/TGig/TProject/... presentation models
```

### Naming conventions
- Files: `snake_case.dart`; classes: `PascalCase`.
- ViewModel: `<Feature>ViewModel`; use case: verb phrase (`CreateGig`);
  interface: `<Feature>Repository`; implementation: `<Feature>RepositoryImpl`;
  datasource: `<Feature>FirestoreDatasource`; DTO: `<Entity>Model`.
- Screen file = route ka naam (`my_gigs.dart` → route `/my_gigs`,
  `lib/core/router.dart` mein registered).

### Naya feature add karna (step-by-step)
1. `lib/features/<name>/domain/entities/` mein entity banao (pure Dart).
2. `domain/repositories/<name>_repository.dart` mein abstract interface.
3. `domain/usecases/` mein har action ke liye ek use-case class.
4. `data/models/<name>_model.dart` mein DTO (`fromMap/toMap`).
5. `data/datasources/<name>_firestore_datasource.dart` mein Firestore calls.
6. `data/repositories/<name>_repository_impl.dart` interface implement kare.
7. `presentation/<name>_view_model.dart` (`ChangeNotifier`) + screens.
8. `lib/main.dart` mein graph banao, `TalaashScope` mein expose karo.
9. `firestore.rules` mein collection ke rules add karo (owner/participant).
10. Route `lib/core/router.dart` mein register karo.

## 5. Data Flow — Create Gig (real flow)

```
[View]        gig_form.dart — form validate (core/validators.dart),
              "Create" tap
   │
[ViewModel]   gigs_view_model.dart — createGig(gig)
   │
[UseCase]     domain/usecases/gig_usecases.dart — CreateGig.call(gig)
   │
[Repository]  domain/repositories/gig_repository.dart — abstract contract
   │            (presentation ko implementation nahi pata)
[Repo Impl]   data/repositories/gig_repository_impl.dart
   │
[Datasource]  data/datasources/gig_firestore_datasource.dart
              duplicate-title check, phir ek batch write:
                users/{uid}/gigs/{id}   (owner ki apni copy)
                gigs/{id}               (public discovery mirror)
   │
[Firestore]   firestore.rules validGig() se server-side validation;
              galat data reject
   │
[Wapas]       watchMyGigs() stream → StreamBuilder rebuild (My Gigs)
              watchPublicGigs() stream → TalaashStore hydration
              → Discover Gigs har signed-in user ko naya gig dikhata hai
```

Doosra flow (secondary feature, masalan Create Post):
`View → TalaashStore.createPost() → PostRepository → posts/{id}` aur
wapas stream hydration se feed update. Store optimistic update karta hai
(pehle local list, phir Firestore stream confirm karti hai).

### Firestore collection schema

| Collection | Matlab | Read | Write |
|---|---|---|---|
| `users/{uid}` | profile (name/email/role/about/skills/semester) | signed-in | owner |
| `users/{uid}/gigs/{id}` | owner ke gigs (full form) | owner | owner, `validGig()` |
| `gigs/{id}` | public gig listing (mirror) | signed-in | owner |
| `projects/{id}` | client project briefs | signed-in | owner |
| `posts/{id}` | community feed | signed-in | author; doosre sirf like/comment |
| `applications/{id}` | gig/project applications (`applicantId`, `ownerId`, `status`) | applicant + owner + admin | applicant create; owner status |
| `chats/{id}` + `messages/` | 1-to-1 chat (`participantIds`) | participants | participants |
| `users/{uid}/notifications/{id}` | alerts | owner | signed-in create, owner read |
| `users/{uid}/portfolio/{id}` | showcase projects | signed-in | owner |
| `users/{uid}/saved/{id}` | bookmarks | owner | owner |
| `users/{uid}/relations/{id}` | connect/shortlist/block flags | owner | owner |
| `reports/{id}` | safety reports | reporter + admin | reporter create, admin resolve |

Rules file: `firestore.rules` (repo root) — deploy karna zaroori hai,
warna nayi collections permission-denied dengi.

## 6. Presentation Talking Points

- "Talaash **feature-first** hai: har feature ka apna folder, us ke andar
  **Clean Architecture** ki teen layers — presentation, domain, data."
- "**Dependency rule:** domain layer pure Dart hai, Firebase ko nahi
  janti. Kal ko backend badalna ho to sirf data layer badlegi."
- "Presentation mein **MVVM** hai: View sirf UI, ViewModel
  (`ChangeNotifier`) state aur actions sambhalta hai — masalan
  `GigsViewModel` aur `AuthViewModel`."
- "**Repository pattern:** domain mein abstract interface hai,
  data mein Firestore implementation. Isi liye testing mein fake
  repository inject ho sakta hai."
- "**Use cases** har business action ko ek class mein rakhtay hain —
  `CreateGig`, `ApplyToTarget`, `SendMessage` — code parhna aur
  explain karna asaan hai."
- "**Entity vs Model:** entity business object hai, model database
  DTO hai jo Firestore `Timestamp` waghera handle karta hai."
- "Data **real** hai: koi demo/seed data nahi. Sign-in par Firestore
  streams se posts, gigs, projects, applications, chats hydrate hotay
  hain; khali account par empty states nazar aatay hain."
- "Security sirf app mein nahi, **Firestore rules** mein bhi hai:
  owner-only writes, participant-only chats, server-side validation."
- "DI haath se `main.dart` (composition root) mein hai — koi framework
  magic nahi, poora object graph ek jagah nazar aata hai."
- "Talent matching rule-based aur explainable hai, AI claim nahi —
  score ki wajah screen par likhi aati hai."

## Honest limitations (poochha jaye to)

- Chaar core features full layered hain; secondary features shared
  store + `lib/data/` repositories use kartay hain (waqt ki wajah se
  pragmatic choice, structure waisa hi rakha hai ke baad mein layer ho sakein).
- Video upload abhi nahi; images Cloudinary unsigned upload se jati hain (Firebase Blaze nahi liya).
- Escrow funding is manual via JazzCash/Easypaisa with admin
  verification (details below); card payments (Stripe) are a future,
  disabled option until a backend exists (secret key never in the app).
- Push notifications ka client tayyar hai; bhejne ke liye Cloud
  Functions (Blaze) ya backend chahiye.

## Improvements (Dec 2026)

- **Media upload** — `lib/features/media/`: domain `MediaRepository`
  interface, data `CloudinaryMediaRepository` (unsigned preset,
  folder `talaash/{uid}/...`, progress stream, 5 MB + image-type
  limits; config `lib/core/config/cloudinary_config.dart`). Profile,
  post, gig aur portfolio images; pick-time resize (1200px, q75).
- **Push notifications** — `lib/features/notifications/`: FCM +
  flutter_local_notifications, token `users/{uid}.fcmToken(s)`,
  foreground local notification, tap routing via `data.route`,
  web service worker. Notification documents (application/message
  events) pehle se likhe jatay hain — sender Cloud Function unhi par
  trigger hoga.
- **Search/filters** — `lib/features/gigs/domain/gig_filter.dart`
  pure, unit-tested logic: keyword (title/description/category/owner),
  category, budget cap, price sort.
- **Ratings/reviews** — `lib/features/reviews/`: completed application
  par dono sides 1–5 stars + text; deterministic doc id
  `{applicationId}_{reviewerId}` + rules (sirf participants, sirf
  Completed) duplicate/fake reviews roktay hain. Profile/member cards
  par average + count.
- **Payments escrow** — `lib/features/payments/`: domain
  `PaymentGateway` abstraction, `pending -> funded -> released/refunded`
  state machine (unit-tested), test-mode gateway (labelled, no real
  charge) aur Stripe-ready gateway jo backend ko call karta hai.
  Secret key kabhi app mein nahi.
- **Manual JazzCash/Easypaisa payments** — `lib/features/payments/`:
  the payer sends the escrow amount to 0333-6868936 (account title:
  Muhammad Ali Raza) and submits the Transaction ID (TID) plus an
  optional screenshot (`payments/{applicationId}/{uid}/...` in
  Storage). State machine: `pending -> pending_verification ->
  funded -> released/refunded`; an admin can reject back to `pending`
  with a note. Proof fields on `applications/{id}`: `paymentMethod`,
  `paymentNumber`, `tid`, `screenshotUrl`, `submittedBy`,
  `submittedAt`, `verifiedBy`, `verifiedAt`, `rejectionNote`.
  `firestore.rules`: only the payer (application owner) can submit a
  TID and can never self-fund; only `users/{uid}.role == 'admin'`
  (assigned manually in Firebase Console) can verify/reject.
  Admin UI: Admin -> Payment verification. Stripe is shown as a
  disabled future option.
- **UX** — 3-screen onboarding (once, persisted), dark mode
  (system/light/dark, persisted), shimmer loading skeletons,
  illustrated empty states with CTAs, profile completeness bar.
