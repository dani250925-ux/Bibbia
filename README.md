# Bible AI

Bible AI is a Flutter mobile starter for Bible reading, personal study, reading
plans, audio playback, and an AI assistant. It targets Android and iOS, uses
Material 3, Riverpod, GoRouter, Firebase, and a feature-oriented Clean
Architecture layout.

> A public-domain WEB text asset and its provenance catalog are bundled
> locally; wiring the reader to this asset is scheduled for Phase 3. Firebase
> projects, audio, commentaries, cross-reference datasets, and the trusted AI
> processing backend are not bundled. Configure cloud services with your own
> credentials and obtain source approval before adding content.

## Requirements

- Flutter 3.27+ and the matching Dart SDK
- Android Studio / Android SDK for Android builds (minimum API 24)
- Xcode and CocoaPods for iOS builds (minimum iOS 13.0; iOS release builds
  require macOS)
- A Firebase project with Authentication, Cloud Firestore, Storage, and Cloud
  Messaging enabled

## Development setup

Android and iOS host projects are already included. Keep their Firebase,
application-ID, and signing configuration; do not regenerate them.

Resolve packages and generate localized Dart code:

```powershell
flutter pub get
flutter gen-l10n
```

On Windows, Flutter plugins need symbolic-link support. Enable Windows
Developer Mode before resolving/building plugins if Flutter reports that
symlinks are unavailable.

Deploy the Firestore and Storage rules and composite indexes after selecting a
Firebase project:

```powershell
firebase deploy --only firestore:rules,firestore:indexes,storage
```

Run the app and checks:

```powershell
flutter run
flutter analyze
flutter test
```

## Bible source import

The app bundle includes the 66-book World English Bible source snapshot at
`assets/bible/engwebp.json.gz`. Its exact source URL, snapshot checksum,
public-domain notice, attribution, and transformation notes are in
[`tools/bible/sources.lock.json`](tools/bible/sources.lock.json) and
[`tools/bible/CONTENT_SOURCES.md`](tools/bible/CONTENT_SOURCES.md).

To reproduce the asset, run from `tools/bible`:

```powershell
npm ci
npm test
npm run build-assets
```

The importer downloads only a source explicitly approved in the lock, checks
the archive size and SHA-256, validates all canonical books and chapters, and
swaps generated assets only after the entire import passes. The source URL is
mutable, so the pinned archive hash must match exactly. The client repository
has not yet been switched to read this bundled asset; that is tracked in Phase
3. Importing requires network access, but reading the bundled text does not.

## Firebase setup

1. Create Android and iOS apps in Firebase using the Android application ID
   and iOS bundle ID `com.bibleai.mobile`.
2. Install and authenticate the FlutterFire CLI, then run
   `flutterfire configure`. Ensure the generated native configuration files
   are installed in the Android and iOS host projects. `main.dart` initializes
   the default native Firebase app.
3. Enable Email/Password, Google, and Apple in Firebase Authentication. Configure
   the Google OAuth client IDs and URL scheme for iOS. Enable Apple sign-in on
   the Apple developer identifier and in Xcode's Sign In with Apple capability.
   Android Apple sign-in uses Apple's web flow; set the Apple Services ID and
   Firebase auth-handler URL as `APPLE_SERVICE_ID` and `APPLE_REDIRECT_URI`
   Dart defines when building Android.
4. Create Firestore and Storage. Review and deploy the root
   `firestore.rules` and `storage.rules` files; do not use open development
   rules in production.
5. Add the Android/iOS Firebase Messaging configuration and APNs credentials.
   The profile screen requests notification permission and registers the
   current FCM token to the signed-in user's document.
6. For voice questions, add Android `RECORD_AUDIO` permission and the iOS
   `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription`
   entries to the generated native projects. Set the iOS deployment target to
   13.0 or later for the Apple sign-in plugin.

Missing Firebase configuration is shown as an explicit startup setup screen;
no private credentials or service-account keys are embedded in this repository.
The generated Firebase client options are public app configuration, not server
credentials.

Release signing keys are intentionally not included or configured with the
debug certificate. Configure signing credentials in the protected release
pipeline before publishing.

The Android package and iOS bundle identifier are both `com.bibleai.mobile`.
Register those exact IDs in Firebase and Apple/Google sign-in before enabling
the corresponding native integrations. The checked-in FlutterFire options
currently configure web only, so native Firebase setup remains required.

## Phase 1 design and product decisions

- The supported clients are Android API 24+ and iOS 13.0+. The initial UI
  locales are Italian, English, Spanish, French, German, Portuguese, and Arabic.
- The app may be distributed in Android/iOS store territories, subject to store
  availability and applicable law. Bible editions and reference resources are
  not assumed legal in every territory; Phase 2 must document distribution
  rights before bundling each source.
- The WEB 2020 stable text is bundled under the public-domain dedication
  documented by eBible.org. Luzzi Riveduta (1927), Diodati 1649, and KJV remain
  blocked: the exact Italian source editions/provenance are not cleared, and
  the KJV UK digital-use status is unresolved. See
  [`tools/bible/CONTENT_SOURCES.md`](tools/bible/CONTENT_SOURCES.md). No
  commentary, cross-reference dataset, font file, or media is bundled.
- Firebase is optional cloud account/sync infrastructure, never the source of
  truth for core offline reading. No paid AI or search API is part of the
  product. Firebase free-tier quotas are not a lifetime zero-cost guarantee;
  local functionality must remain available when cloud service is disabled.
- Local private content belongs to the device's active local profile until the
  user deletes it. A cloud-linked identity is explicit; account linking must
  not silently merge or expose records. Deletion of pending cloud data must be
  verified after reconnection; implementation is tracked in Phase 4.
- Light mode uses warm paper `#F7F3E9`, surface `#FFFCF5`, and ink `#2A2823`;
  Dark mode uses charcoal `#17191B` / `#202326`, not black backgrounds.
  Bible prose uses the OS-provided generic serif and UI uses Flutter/platform
  sans-serif defaults. No font files are bundled or downloaded; therefore no
  third-party font redistribution is introduced in Phase 1.

The current search screen calls the existing Firebase-backed repository; it is
not yet offline search. Phase 3 must move it to local SQLite/FTS before it can
meet the offline product requirement.

## Firestore content contract

The checked-in read-only Firestore schema below is the existing cloud content
contract; it is not the source of truth for Phase 3 offline data. The bundled
WEB snapshot is the only approved Bible text at this phase. Do not populate
Firestore with any other edition unless its redistribution rights are recorded
and approved.

```text
bible_translations/{translationId}
  name: string
  languageCode: string
  position: number

bible_books/{translationId}_{bookId}
  translationId: string
  bookId: string
  name: string
  testament: "old" | "new"
  chapterCount: number
  position: number

bible_verses/{translationId}_{bookId}_{chapter}_{number}
  translationId: string
  bookId: string
  bookName: string
  chapter: number
  number: number
  text: string
  audioUrl?: string

daily_content/verse_of_the_day
  bookId, bookName, chapter, number, text

reading_plans/{planId}
  title: string
  description: string
  durationDays: 7 | 30 | 90
  dayCount: number
```

Deploy `firestore.indexes.json` with the Firebase CLI. The reader's text search
currently fetches up to 5,000 indexed verse
documents and filters them on-device; for a production-scale corpus, replace
this with a dedicated full-text search service.

Audio URLs should point to Firebase Storage assets (for example
`gs://<bucket>/audio/genesis_1.mp3`). The app plays a chapter URL and can save
that asset to the app documents directory for offline playback. Storage access
and content licensing are the operator's responsibility.

## AI assistant integration

The app never calls a model provider directly and has no client-side AI secret.
After sign-in, a question creates a pending document at
`users/{uid}/assistant_requests/{requestId}`. A trusted Firebase Cloud Function
or other server-side worker must process it and update that same document with:

```text
status: "completed"
answer: string
citations: string[]
```

On failure, set `status: "failed"` and a user-safe `error` message. The app
waits up to 90 seconds. Build retrieval and citation validation against your
licensed Bible corpus in that trusted backend; never accept model-generated
references without verifying they exist in the source text. Firestore rules
allow clients to create pending requests but not edit responses.

Voice questions use the device speech-recognition service and send the
recognized text through the same assistant request flow.

## Structure

```text
lib/
  core/                 Firebase providers, router, services, theme
  features/
    assistant/          request/reply contracts and chat UI
    auth/               Firebase auth repository and login UI
    bible/              book/verse models, repository, reader UI
    home/               home dashboard
    plans/               reading plan model, repository, progress UI
    profile/             profile and saved verse UI
  l10n/                 ARB translations for it, en, es, fr, de, pt, ar
test/                    focused model tests
```

The data layer depends on Firebase SDKs; presentation screens depend on domain
repository contracts through Riverpod providers. Routes are declared with
GoRouter. The locale selector persists its choice locally; extend the ARB files and the
language list in the profile screen to add locales.

## Current MVP boundaries

- The included app source provides the core screen flows and Firebase
  repository integration; Firebase configuration and content are project-owned.
- Assistant request processing is a server-side integration point, not an
  embedded model implementation.
- Reading plans are loaded from Firestore; create plan documents before use.
- Saved verses and notes are private to the signed-in user. Chapter reads update
  their last-read position and reading streak.
- Production hardening still requires device testing, deployed rules/indexes,
  provider-specific OAuth setup, and review of content licenses and privacy
  disclosures.
