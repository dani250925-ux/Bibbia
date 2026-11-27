# Bible AI

Bible AI is a Flutter mobile starter for Bible reading, personal study, reading
plans, audio playback, and an AI assistant. It targets Android and iOS, uses
Material 3, Riverpod, GoRouter, Firebase, and a feature-oriented Clean
Architecture layout.

> Firebase projects, Bible text/audio, and the trusted AI processing backend are
> deliberately not bundled. Configure those services with your own credentials
> and appropriately licensed content before release.

## Requirements

- Flutter 3.27+ and the matching Dart SDK
- Android Studio / Android SDK for Android builds
- Xcode and CocoaPods for iOS builds
- A Firebase project with Authentication, Cloud Firestore, Storage, and Cloud
  Messaging enabled

## Create the native platform scaffolding

This workspace contains the Flutter/Dart app source. Generate the standard
Android and iOS host projects with the installed Flutter SDK:

```powershell
flutter create --platforms=android,ios --project-name bible_ai .
```

Then resolve packages and generate localized Dart code:

```powershell
flutter pub get
flutter gen-l10n
```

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

## Firebase setup

1. Create Android and iOS apps in Firebase using the Android application ID
   `com.example.bible_ai` (or update it in the generated Android project) and
   your iOS bundle ID.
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
no credentials or API keys are embedded in this repository.

## Firestore content contract

Bible content is read from public, read-only collections. Import content you
have permission to distribute; no Bible translation is bundled here.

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
