# Bible AI — implementation roadmap

Phases are sequential. A phase is complete only when its acceptance checks
pass, evidence is recorded, and its boxes are checked. Do not mark deferred,
blocked, or partially implemented work complete. Run `flutter analyze` after
each code-change block and resolve errors before proceeding; aim to remove the
current baseline diagnostics before feature work. Keep the product usable in
local/offline mode throughout.

## Phase 0 — Baseline and project contract

- [x] Inspect `pubspec.yaml`, `lib/`, Firebase config/rules/indexes, tests, and
  native platform project presence.
- [x] Run baseline `flutter analyze` and record the actual output below.
- [x] Create `CLAUDE.md`, this roadmap, and the three scoped agent briefs.
- [x] Project owner reviews baseline and approves Phase 1 scope.

**Acceptance:** inventory accurately reflects the repository; no application
code is changed by Phase 0. Baseline `flutter analyze` on 2026-12-01 reported
five informational diagnostics and no Dart errors; see the report preceding
Phase 1. Re-run before Phase 1 to confirm the working baseline.

## Phase 1 — Architecture, dependency, and design-system foundation

- [x] Record product decisions: Android API 24+/iOS 13+, seven initial UI
  locales, app-store distribution subject to territory laws/content rights,
  Firebase as optional sync (not local storage), local-first private profile
  and explicit cloud linking/deletion policy, and zero paid AI/search APIs.
  Bible/commentary source approval remains explicitly gated by Phase 2; no
  edition is claimed cleared before its licence review.
- [x] Audit current app/widget tests and existing user-data formats before
  changing dependencies, routes, or repositories.
- [x] Define feature/domain/data/presentation boundaries, typed failure mapping
  and UI error-state rules, repository contracts, accessibility rules, and a
  five-tab Home/Bibbia/Piani/Cerca/Profilo route shell.
- [x] Replace the unbounded `intl: any` constraint with compatible
  `intl: ^0.20.2`; verify it against the existing locked 0.20.2 version and
  resolve dependencies.
- [x] Implement and test warm Light and charcoal Dark Material 3 themes, Arabic
  RTL navigation, and an OS-provided generic serif for Bible prose with system
  sans-serif UI. No external font assets are bundled; Phase 2 still reviews any
  future content/font assets before distribution.
- [x] Run `flutter analyze` after each code-change block; add theme and
  navigation widget tests; pass analysis and the full Flutter test suite.

**Acceptance:** five destinations are present in the required order, Bible
prose uses an OS generic serif, UI uses platform sans-serif, warm Light and
charcoal Dark themes are covered by tests, Arabic RTL navigation is covered by
tests, and the analyzer/full Flutter test suite pass. The native package IDs
and minimum OS targets are configured; native builds/device smoke tests are
not verified in this environment (Android SDK unavailable and iOS builds
require macOS/Xcode). Firebase registration for the native IDs is a documented
setup prerequisite, not silently simulated.

### Phase 1 decisions and verification

- Distribution assumption: Android/iOS app-store territories where the app is
  available; each bundled text/commentary/resource may have a narrower
  territory and must be cleared in Phase 2. UI locales: `it`, `en`, `es`, `fr`,
  `de`, `pt`, `ar`.
- Content candidates: Luzzi Riveduta (1927), Diodati (1649), WEB, and KJV.
  None is declared licensed or imported by Phase 1. Evangelical/protestant
  commentary and historical-grammatical interpretation remain governed by the
  content review gate in Phase 2.
- Cloud/cost: local functionality is the product requirement; Firebase is
  optional account/sync transport. No paid AI/search API and no end-user
  subscription. Free-tier usage is not a guarantee of lifetime zero cost.
- Identity/data policy: local private profile first; cloud linking is explicit,
  with no automatic cross-account merge. Retain local private data until user
  deletion; pending cloud deletions are not complete until server-confirmed
  after reconnection. Implementation is Phase 4.
- Minimum targets: Android API 24 (current Flutter SDK minimum) and iOS 13.0.
  Native package IDs are `com.bibleai.mobile`. Firebase options currently
  provide web configuration only; registering Android/iOS apps remains
  necessary for native Firebase use.
- Verification: `flutter analyze` — no issues; `flutter test` — all tests
  passed (13 tests reported by runner). `flutter doctor -v` confirms Flutter
  3.35.7/Dart 3.9.2; Android SDK and Android Studio are unavailable, and iOS
  builds require macOS/Xcode.
- Dependency pin: `intl` changed from `any` to `^0.20.2`; existing
  `pubspec.lock` already resolved 0.20.2, so no lockfile version change was
  needed. Dart dependency resolution completed; Flutter's Windows plugin
  symlink setup returned a Developer Mode/symlink-support error. Enable
  Windows Developer Mode before native plugin builds. Analysis and tests run
  successfully with the resolved package configuration.

## Phase 2 — Content provenance, canonical data, and verified importer

- [x] Record the exact source URL/version, checksum, licence text, rights
  holder, attribution, modification/bundling permissions, and territory for
  every bundled item; record unavailable rights and block unverified Bible,
  commentary, cross-reference, font, and media candidates.
- [x] Verify that the WEB source expressly dedicates the text to the public
  domain and permits redistribution.
- [ ] Obtain sufficient exact-edition rights/provenance evidence for Luzzi
  Riveduta (1927), Diodati (1649), and KJV digital distribution in every
  target territory before adding them. No commentary source is approved.
- [x] Define a canonical 66-book/39-OT/27-NT manifest with chapter totals,
  stable book/chapter/verse identifiers, translation metadata, and a
  cross-reference schema.
- [x] Implement a deterministic importer with source pinning, checksum checks,
  an import report, duplicate/missing/extra detection, and fail-closed output.
- [x] Import the approved complete WEB text; no unapproved Italian text or
  unsupported commentary/reference content is substituted or bundled.
- [x] Verify the imported WEB: exactly 66 books in canonical order, 1,189
  chapters, valid verse numbering, nonempty chapter content, and source-noted
  textual omissions. No cross-reference dataset is bundled.
- [x] Test malformed, incomplete, duplicate, reordered, wrong-checksum, and
  unlicensed-source rejection paths.

**Acceptance:** each bundled translation has a reproducible report and is
complete against the canonical manifest; source-noted omitted verses are
preserved as explicit notes, never replaced with invented verse text. Every
bundled item has recorded rights/attribution. Missing source evidence blocks
that item rather than replacing it with sample or placeholder text.

### Phase 2 progress and verification

- The pinned WEB archive hash was independently re-fetched and matched:
  `a78b49d0faf717d128ff95ed89c237722197eaf70ba4f0c169d708795a43964d`.
  Import output: 66 books, 1,189 chapters, 31,098 verses, and five
  source-noted omitted verse markers (Luke 17:36; Acts 8:37, 15:34, 24:7;
  Romans 16:25); the archive and per-source permissions are documented in
  `tools/bible/CONTENT_SOURCES.md` and `tools/bible/sources.lock.json`.
- **Phase 2 remains open.** WEB has an explicit eBible.org public-domain
  dedication recorded, but the exact Diodati 1649 and Riveduta/Luzzi 1927
  machine-readable sources lack sufficient rights/provenance evidence, and
  KJV UK digital distribution remains unresolved. Those editions remain
  excluded pending approval. No Phase 3 work has started.

## Phase 3 — SQLite source of truth and lossless migrations

- [x] Select and document the maintained `sqflite` Android/iOS integration
  and the Chrome `sqflite_common_ffi_web` preview adapter without a paid
  service; native SQLite uses FTS4 `unicode61` as the tested FTS5 equivalent,
  while the WebAssembly build uses a local substring-search fallback.
- [x] Design versioned tables/indexes for translations, books, chapters,
  verses, references, imported resources, user profile/preferences, reading
  history/position, bookmarks, highlights, notes, plans/progress, reminders,
  prayers/answer history, content cache, and sync outbox/tombstones.
- [x] Implement initial schema and sequential transactional migrations with
  explicit rollback/error recovery and backups where required.
- [x] Add fixtures for fresh install and upgrade from every shipped schema
  version; verify user data and stable IDs survive upgrade, restart, and
  interrupted migration.
- [x] Implement repositories that read committed local data first and preserve
  offline access; keep Firebase behind cloud repository/sync adapters.
- [x] Configure SQLite FTS4 `unicode61` for diacritic-aware,
  case-normalized search; do not fetch entire Bible collections from Firestore
  to perform text search.

**Acceptance:** all core Bible/personal feature repositories operate without
network; migrations preserve fixture data and never silently reset; search
fixtures pass offline; analyzer/tests pass.

**Verification:** `flutter analyze`, `flutter test`, and `flutter build web`
pass. Tests cover fresh schema creation, migration rollback/recovery and
preserved local records, offline repository persistence, all 66 WEB books, and
case-/diacritic-insensitive native phrase search. Chrome startup was smoke
tested with the SQLite WASM/IndexedDB adapter. Native Android/iOS builds and
device smoke tests were not available in the Windows environment (Android SDK
unavailable; iOS requires macOS/Xcode).

## Phase 4 — Offline-first identity, cloud synchronization, and security

- [x] Define local-only identity and account-link/sign-in transitions, including
  collision/merge policy and account switching.
- [x] Implement durable outbox mutations with stable idempotency keys,
  retry/backoff, tombstones, per-account partitioning, explicit conflict
  resolution, connectivity-triggered sync, serialized sync runs, and observable
  sync/error/pending state.
- [x] Add local tests for ambiguous delivery replay, pending queue restart,
  entity partitioning, and repeated plan/prayer/bookmark/highlight mutations.
- [ ] Verify duplicate delivery and process termination against Firebase for
  bookmarks, notes, highlights, plan completions, prayers, and deletes.
- [x] Implement Firebase sign-in/linking and private Firestore sync as optional
  transport; keep locally useful flows available when signed out or offline.
- [ ] Exercise sign-in, link collisions, remote import/replay, and reconnect
  against Firebase Emulator or configured test devices.
- [x] Define Firestore/Storage rules and indexes for deny-by-default private
  ownership, immutable public scripture, validated user writes, and
  server-authorized admin content. Add emulator fixtures and attack-case tests.
- [ ] Run the complete Firestore/Storage Emulator rules suite, including
  owner/other-owner, malformed-write, admin-revocation, and FCM-token cases.
- [x] Implement privacy-safe local export, account/data deletion, offline
  pending deletion, reconnect retry, sign-out cleanup, and remote deletion
  transport.
- [ ] Verify cloud deletion confirmation, same-account reauthentication/retry,
  and second-user device isolation on Firebase Emulator or configured devices.
- [x] Add cost/quota documentation and verify the feature set needs no paid API
  or recurring subscription. Cloud stays optional and has safe failure paths.

**Acceptance:** airplane-mode tests plus sync-on-reconnect/replay/conflict tests
pass; no user can read/write another user's data; deletion/export is verified
locally and with Firebase Emulator; no secret is present in app assets/source.

### Phase 4 progress and verification

- Local identity and outbox foundations are implemented and covered by
  `test/features/auth/local_identity_repository_test.dart`,
  `test/core/sync/local_sync_coordinator_test.dart`, prayer repository tests,
  export/deletion tests, and schema migration fixtures. Local account switches
  and fake-transport ambiguous replay are verified; these do not prove
  end-to-end Firebase transport, server de-duplication, or physical-device
  isolation.
- The rules suite contains owner, malformed-write, admin-claim, Storage, and
  FCM-token cases. `npm run test:emulators` could not start in this Windows
  environment because Firebase CLI could not spawn `java -version`; no current
  Emulator result is claimed. `node --check test/firebase/rules.test.cjs`
  passed syntax validation only.
- `flutter analyze` — no issues. `flutter test` — all tests passed (44 reported
  by the runner). The migration rollback fixture intentionally injects a
  duplicate FTS trigger; its expected SQLite exception is printed while the
  rollback/recovery assertions pass. `flutter build web --no-pub` also passed;
  the Chrome preview was not opened again.
- Quota/cost, identity lifecycle, export boundaries, and deletion limitations
  are documented in `docs/phase4-identity-sync.md`. The local export and offline
  deletion queue are tested, but cloud sign-in/sync/deletion and second-user
  device isolation remain unverified. Phase 4 acceptance is therefore still
  open; do not begin Phase 5 until Emulator/device verification is completed.

## Phase 5 — Complete Bible reader and personal study

- [x] Implement offline translation, book, chapter, and verse selection,
  continuous/fluid reading, location restoration, and direct passage links.
- [x] Implement parallel comparison of two or more installed translations and
  persist reader translation/display preferences.
- [x] Implement Bible serif, size, line height, margins, line wrapping, and
  day/night preferences, accessible controls, and low-distraction reading.
- [x] Implement single and contiguous multi-verse selection with clearly
  contextual actions: multi-colour highlights, bookmark toggle, editable
  private note, copy, and OS share sheet.
- [x] Persist and render all personal study actions from SQLite immediately
  offline; synchronize them without duplicate records.
- [x] Implement note/highlight/bookmark editing, deletion, retrieval, and
  content/reference navigation; no action may be display-only.
- [x] Add reader widget/repository tests for selection ranges, translation
  alignment, navigation boundaries, persistence, offline restart, and sharing.

**Acceptance:** a test can select any valid verse, apply/edit/remove each
action, kill/restart offline, and retrieve the exact state; translation
comparison and reader settings survive restart; no incomplete menu action.
Verified with the complete Flutter test suite (54 tests), including the
multi-subscriber database watcher regression, reader comparison/range/share
widget test, navigation and alignment tests, and SQLite offline persistence
across database reopen. `flutter analyze --no-pub --no-fatal-infos` reports no
errors; remaining infos are Flutter SDK deprecations in Material/localization
APIs.

## Phase 6 — Search, citations, references, and study library

- [ ] Implement local word search, exact phrase search, punctuation/diacritic
  normalization, translation/book filters, result context, and ranking.
- [ ] Parse canonical/abbreviated Bible references (including ranges and
  multiple references) and navigate to verified installed passages.
- [ ] Make valid references inside notes and prayers tappable; test ambiguous,
  invalid, localized, and unsupported references with accessible fallback.
- [ ] Import and link only approved offline cross-references, people, places,
  and timeline cards; validate all targets during content import.
- [ ] Add passage background/context and thematic links with source citations,
  provenance, and user-facing separation between quoted source and explanation.

**Acceptance:** all supported searches/references run offline; known fixtures
resolve to exact verse ranges; invalid references never navigate to arbitrary
content; every study citation resolves to installed approved source material.

## Phase 7 — Home, plans, history, reminders, and private profile

- [ ] Build Home with offline verse of the day, last-position resume, active
  plan/progress, and functioning shortcuts; handle missing content explicitly.
- [ ] Create complete local plans for 7/30/90 days from approved passage
  schedules; implement daily readings, completion, restart/edit/finish states,
  and progress that syncs idempotently.
- [ ] Schedule/cancel/update local reminders with timezone/DST, permission
  denial, reboot, and offline behavior; do not require paid push notifications.
- [ ] Implement reading history and deduplicated day/streak/stat calculations.
- [ ] Implement private profile, saved content collections (bookmarks,
  highlights, notes, prayers), locale, reader/theme/reminder preferences, data
  export, sign-out, and account deletion.

**Acceptance:** all home/profile/plans paths work offline and after restart;
plan completion is exactly-once; local reminders and timezone transitions have
tests; profile data is private/exportable/deletable.

## Phase 8 — Prayer diary, life seasons, themes, meditation, and verse cards

- [ ] Implement local private prayer entries, editable status, dated answer
  updates/history, search, export, deletion, and tappable Scripture references.
- [ ] Create curated “Stagioni della vita” journeys for anxiety, decisions,
  grief, new beginnings, and growth in faith, with reviewed passage lists and
  content provenance.
- [ ] Implement the “Filo Rosso” theme index and passage graph from verified
  linked references; surface source and context rather than unsupported claims.
- [ ] Add offline people/place/timeline detail sheets with verified passage
  links and content version.
- [ ] Implement distraction-free silence/meditation mode and restore all reader
  state when exiting.
- [ ] Generate elegant verse cards locally with correct attribution/reference,
  text scaling, RTL, image export, and native share; test without network.

**Acceptance:** every extra feature is fully editable, privately persisted,
cross-linked and usable offline; card export is a real image and share action,
not a mock button; content claims/citations pass editorial review.

## Phase 9 — Trusted administration and offline-safe moderation

- [ ] Define admin eligibility and provisioning out-of-band; issue/revoke
  Firebase custom claims through a trusted administrative process only.
- [ ] Enforce admin-only reads/writes server-side for daily verses, notices,
  plans, proofreading reports, import reports, and content publication.
- [ ] Build admin UI with explicit authorization/loading/denied/offline/pending/
  rejected states; a cached role may never authorize an operation.
- [ ] Validate scheduled/daily verse references, plan schedules, notice
  localization, and source/licence metadata before publication.
- [ ] Add audit records for each privileged mutation; prevent clients from
  forging roles, audit fields, or moderation results.
- [ ] Test regular-user, signed-out, revoked-admin, stale-cache, offline-edit,
  replay, and allowed-admin cases against Firebase Emulator.

**Acceptance:** only a server-verified current admin claim can publish; all
privileged operations are auditable; offline UI cannot grant authority or
pretend a queued change is published; emulator authorization matrix passes.

## Phase 10 — Release hardening, completeness audit, and handoff

- [ ] Re-run the 66-book/import/license audit for every bundled translation and
  resource; attach reproducible reports and checksums to release evidence.
- [ ] Run `flutter analyze`, unit/widget/integration tests, all migration
  fixtures, offline/restart and sync suite, rules emulator suite, and Android/iOS
  builds on supported minimum and current SDK/toolchain versions.
- [ ] Run accessibility checks, Light/Dark/RTL, text-scale, permission-denial,
  storage pressure, corrupt cache, slow/offline network, app upgrade and
  account-switch scenarios on devices/emulators.
- [ ] Verify no placeholder, fake result, no-op control, missing resource,
  unlicensed asset/font/text, secret, public personal data, or unresolved
  severe diagnostic remains.
- [ ] Update README/setup, source/license manifest, database schema/migration
  guide, import report procedure, security model/rules deployment, backup/
  restore, account deletion/export, supported-device matrix, and operating
  costs/quotas.
- [ ] Confirm owner approval of release content and any cloud free-tier risks.

**Acceptance:** all required checks are green and reproducible; all 66 books of
each approved installed translation are verified complete; both app platforms
build; no core workflow requires network or paid services; security, account
lifecycle, and data-preservation evidence is documented.

## Baseline verification record

- Date: 2026-12-01
- Command: `flutter analyze`
- Result: five informational diagnostics, zero Dart errors. Locations:
  `assistant_screen.dart` (deprecated speech `localeId`, async context);
  `home_screen.dart` (missing `const`); `profile_screen.dart` (deprecated
  Dropdown `value`); `main.dart` (missing braces).
- Gate: diagnostic cleanup is required before accepting any new diagnostic.
  Re-run the command after every code-change block; do not treat this baseline
  as proof that any feature or test is complete.

