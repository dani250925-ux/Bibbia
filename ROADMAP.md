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
- [ ] Project owner reviews baseline and approves Phase 1 scope.

**Acceptance:** inventory accurately reflects the repository; no application
code is changed by Phase 0. Baseline `flutter analyze` on 2026-12-01 reported
five informational diagnostics and no Dart errors; see the report preceding
Phase 1. Re-run before Phase 1 to confirm the working baseline.

## Phase 1 — Architecture, dependency, and design-system foundation

- [ ] Confirm product decisions: supported regions, eligible translation and
  commentary licences, Firebase optional-sync policy, identity/linking behavior,
  data retention, and supported minimum Android/iOS versions.
- [ ] Audit current app/widget tests and existing user-data formats before
  changing dependencies, routes, or repositories.
- [ ] Define feature/domain/data/presentation boundaries, error/result types,
  repository contracts, routing, five-tab navigation, and accessibility rules.
- [ ] Replace unbounded dependency constraints (including `intl: any`) with
  compatible, pinned/tested constraints; update lockfile deliberately.
- [ ] Implement and test a cohesive warm Light and charcoal Dark Material 3
  design system, RTL/Arabic, text scaling, and licensed serif/sans typography.
- [ ] Run `flutter analyze` after each change block; add design-system widget
  tests; pass analyze and relevant tests.

**Acceptance:** app boots on Android/iOS; five destinations are present in
order; every screen has correct Light/Dark/RTL baseline; fonts' license notices
are included; analyzer and tests pass.

## Phase 2 — Content provenance, canonical data, and verified importer

- [ ] Record the exact source URL/version, checksum, licence text, rights
  holder, attribution, modification/bundling permissions, and territory for
  every Bible edition, commentary, cross-reference dataset, font, and media
  source.
- [ ] Obtain explicit legal/content approval for each proposed edition,
  including Luzzi Riveduta (1927), Diodati (1649), WEB, KJV and all commentary
  sources; replace any source that is not cleared for the target distribution.
- [ ] Define a canonical 66-book/39-OT/27-NT manifest with approved chapter
  totals, stable book/chapter/verse identifiers, translation metadata, and
  cross-reference schema.
- [ ] Implement a deterministic importer with source pinning, checksum checks,
  validation report, duplicate/missing/extra detection, and fail-closed output.
- [ ] Import approved complete texts and offline study/reference content only
  after source approval. No copyrighted text may be invented or copied from an
  unverified source.
- [ ] Verify every translation: exactly 66 expected books in canonical order,
  correct chapter totals, at least one valid verse per chapter, unique verse
  keys, valid verse numbering, and resolvable references.
- [ ] Test malformed, incomplete, duplicate, reordered, wrong-checksum, and
  unlicensed-source rejection paths.

**Acceptance:** reproducible import report proves each approved translation is
complete against its manifest; no missing or duplicate books/chapters/verses;
every bundled item has a recorded licence/attribution. If source evidence is
missing, the content is explicitly blocked, not replaced by sample/placeholder
text.

## Phase 3 — SQLite source of truth and lossless migrations

- [ ] Select and document a maintained SQLite/FTS5 Flutter integration that
  works on Android/iOS without a paid service; add it and its code-generation
  tooling only after architecture approval.
- [ ] Design versioned tables/indexes for translations, books, chapters,
  verses, references, imported resources, user profile/preferences, reading
  history/position, bookmarks, highlights, notes, plans/progress, reminders,
  prayers/answer history, content cache, and sync outbox/tombstones.
- [ ] Implement initial schema and sequential transactional migrations with
  explicit rollback/error recovery and backups where required.
- [ ] Add fixtures for fresh install and upgrade from every shipped schema
  version; verify user data and stable IDs survive upgrade, restart, and
  interrupted migration.
- [ ] Implement repositories that read committed local data first and preserve
  offline access; keep Firebase behind cloud repository/sync adapters.
- [ ] Configure SQLite FTS5 (or verified equivalent) for diacritic-aware,
  case-normalized search; do not fetch entire Bible collections from Firestore
  to perform text search.

**Acceptance:** all core Bible/personal feature repositories operate without
network; migrations preserve fixture data and never silently reset; search
fixtures pass offline; analyzer/tests pass.

## Phase 4 — Offline-first identity, cloud synchronization, and security

- [ ] Define local-only identity and account-link/sign-in transitions, including
  collision/merge policy and account switching.
- [ ] Implement durable outbox mutations with stable idempotency keys,
  retry/backoff, tombstones, per-account partitioning, explicit conflict
  resolution, and observable sync/error/pending state.
- [ ] Prove duplicate delivery and app termination cannot duplicate/lossily
  apply bookmarks, notes, highlights, plan completions, prayers, or deletes.
- [ ] Implement Firebase sign-in/linking and private Firestore sync as optional
  transport; keep locally useful flows available when signed out or offline.
- [ ] Define Firestore/Storage rules and indexes for deny-by-default private
  ownership, immutable public scripture, validated user writes, and
  server-authorized admin content. Add emulator fixtures and attack-case tests.
- [ ] Implement privacy-safe local/cloud data export and account/data deletion,
  including offline pending deletion, reconnect retry, server verification,
  sign-out cleanup, and a second-user device-isolation test.
- [ ] Add cost/quota documentation and verify the feature set needs no paid API
  or recurring subscription. Cloud stays optional and has safe failure paths.

**Acceptance:** airplane-mode tests plus sync-on-reconnect/replay/conflict tests
pass; no user can read/write another user's data; deletion/export is verified
locally and with Firebase Emulator; no secret is present in app assets/source.

## Phase 5 — Complete Bible reader and personal study

- [ ] Implement offline translation, book, chapter, and verse selection,
  continuous/fluid reading, location restoration, and direct passage links.
- [ ] Implement parallel comparison of two or more installed translations and
  persist reader translation/display preferences.
- [ ] Implement Bible serif, size, line height, margins, line wrapping, and
  day/night preferences, accessible controls, and low-distraction reading.
- [ ] Implement single and contiguous multi-verse selection with clearly
  contextual actions: multi-colour highlights, bookmark toggle, editable
  private note, copy, and OS share sheet.
- [ ] Persist and render all personal study actions from SQLite immediately
  offline; synchronize them without duplicate records.
- [ ] Implement note/highlight/bookmark editing, deletion, retrieval, and
  content/reference navigation; no action may be display-only.
- [ ] Add reader widget/repository tests for selection ranges, translation
  alignment, navigation boundaries, persistence, offline restart, and sharing.

**Acceptance:** a test can select any valid verse, apply/edit/remove each
action, kill/restart offline, and retrieve the exact state; translation
comparison and reader settings survive restart; no incomplete menu action.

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

