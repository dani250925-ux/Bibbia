# Bible AI

Bible AI is a Flutter mobile starter for Bible reading, personal study, reading
plans, audio playback, and an AI assistant. It targets Android and iOS, uses
Material 3, Riverpod, GoRouter, Firebase, and a feature-oriented Clean
Architecture layout.

> The approved World English Bible (WEB) asset and its provenance catalog are
> bundled locally and imported into SQLite on first launch. Firebase is optional
> for local reading and study; audio, commentaries, cross-reference datasets,
> reading-plan content, and a trusted AI processing backend are not bundled.
> Obtain source approval before adding content.

## Requirements

- Flutter 3.27+ and the matching Dart SDK
- Android Studio / Android SDK for Android builds (minimum API 24)
- Xcode and CocoaPods for iOS builds (minimum iOS 13.0; iOS release builds
  require macOS)
- A Firebase project is optional and is needed only for cloud sign-in,
  assistant, audio storage, and messaging features

## Development setup

Android and iOS host projects are already included. Keep their Firebase,
application-ID, and signing configuration; do not regenerate them.

On a Windows host used for Android/iOS or browser preview, Flutter can try to
create plugin symlinks for unrelated desktop targets during package resolution.
Disable those user-level targets first (no administrator access required):

```powershell
flutter config --no-enable-linux-desktop --no-enable-windows-desktop
```

Resolve packages and generate localized Dart code:

```powershell
flutter pub get
flutter gen-l10n
```

Windows or Linux desktop builds may still require symbolic-link support. The
Android/iOS targets and Chrome preview do not need those desktop targets.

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

## Browser preview on Windows

The Chrome preview uses SQLite compiled to WebAssembly, with its database
persisted in the browser's IndexedDB. It does not need Windows Developer Mode.
After disabling the unrelated desktop targets as described above, set up the
web SQLite worker and run the preview:

```powershell
flutter pub get
flutter pub run sqflite_common_ffi_web:setup
flutter run -d chrome --web-hostname 127.0.0.1 --web-port 8080
```

If you later need Linux or Windows desktop builds, re-enable their Flutter
targets with `flutter config --enable-linux-desktop --enable-windows-desktop`;
those native builds may require symlink privileges on Windows.

Keep the port at `8080` to reopen the same browser database; browser storage is
isolated by origin and port. The preview uses local Bible and personal data.
Firebase-dependent sign-in, notifications, and cloud audio require their web
configuration; offline audio downloads are unavailable in the browser preview.
The WebAssembly SQLite build does not include FTS4, so preview search uses a
local, case-insensitive literal-substring fallback; Android/iOS retain the
diacritic-aware FTS4 index.

The first launch validates and imports the approved WEB asset into the local
database. This import and subsequent Bible reading/search do not require a
network connection or Firebase configuration.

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
mutable, so the pinned archive hash must match exactly. The app validates the
catalog and the complete 66-book asset before importing it in a single
transaction. It checks 1,189 chapters, 31,098 text verses, and five source-noted
omitted verses, and records the source provenance in SQLite. Reopening the app
does not import duplicate rows. Reproducing the asset requires network access;
importing the bundled snapshot and reading it do not.

## Firebase setup

1. Create Android and iOS apps in Firebase using the Android application ID
   and iOS bundle ID `com.bibleai.mobile`.
2. Install and authenticate the FlutterFire CLI, then run
   `flutterfire configure`. Ensure the generated native configuration files
   are installed in the Android and iOS host projects. Firebase initializes
   when configured; missing Firebase configuration does not block the local app.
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
   current FCM token in the signed-in user's private `fcm_tokens` collection.
6. For voice questions, add Android `RECORD_AUDIO` permission and the iOS
   `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription`
   entries to the generated native projects. Set the iOS deployment target to
   13.0 or later for the Apple sign-in plugin.

When Firebase is unavailable, the app continues with local Bible and personal
study data. A cloud sign-in attempt surfaces the Firebase configuration error;
no private credentials or service-account keys are embedded in this repository.
The generated Firebase client options are public app configuration, not server
credentials.

### Firebase rules tests

The Firestore and Storage rules tests use the local Firebase Emulator Suite and
do not create cloud resources. Install Node.js and a JDK, then run:

```powershell
npm ci
npm run test:emulators
```

The Firebase CLI starts Auth, Firestore, and Storage emulators on the ports in
`firebase.json` and shuts them down after the tests.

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

Phase 3 now uses `sqflite` as the Android/iOS SQLite adapter and SQLite FTS4
with the `unicode61` tokenizer and diacritic removal for local text/phrase
search. FTS4 is the selected FTS5-equivalent because Android API 24 and iOS 13
provide system SQLite with FTS4; the exact index and accented/case-insensitive
queries are exercised in host tests. The test-only `sqflite_common_ffi` adapter
does not replace the mobile system SQLite. Native builds/device tests are not
available in the current Windows environment (Android SDK unavailable; iOS
requires macOS/Xcode).

The current SQLite schema is v3. It includes Bible content/provenance,
account-scoped preferences and reading data, bookmarks, highlights, notes, plan
progress/reminders, prayer history, cache, durable sync outbox/tombstones, and
local account namespaces. Migrations are sequential and transactional; failed
upgrades preserve the old schema and user rows. Locale preferences are migrated
from the legacy SharedPreferences key into SQLite. Core providers use local
repositories; Firebase remains an optional cloud adapter. See
[`docs/phase4-identity-sync.md`](docs/phase4-identity-sync.md) for identity,
sync, export, deletion, security, and quota limits.
No reading-plan corpus has been approved or bundled, so the Plans screen reports
that there are no offline plans rather than showing fabricated plans.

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

Deploy `firestore.indexes.json` with the Firebase CLI. The local reader and
search do not fetch Bible documents from Firestore. Keep the Firestore content
contract only for compatible cloud adapters; it is not the Bible source of
truth.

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
