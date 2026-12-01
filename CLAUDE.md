# Bible AI — engineering brief

## Mission and delivery rules

Build a polished, complete Bible study app for Android and iOS, with the
essential reading, discovery, study, planning, and personal-journal workflows
expected from a modern Bible app, plus the differentiating features in
`ROADMAP.md`.

Work in the roadmap's sequential phases. Before every implementation phase,
state its scope, acceptance criteria, and files likely to change. Do not start
the next phase until the current phase's checks pass and its checklist is
updated.

- No placeholder screens, fake data presented as real, no-op controls,
  silently disabled actions, or production paths marked TODO. If a capability
  requires unavailable data, permission, or OS support, explain the unmet
  requirement visibly and provide a working alternative or recovery path.
- Use short, coherent change blocks. After **each code-change block**, run
  `flutter analyze`, inspect and resolve every introduced diagnostic, and do
  not proceed until there are zero errors. Keep working toward zero warnings
  and infos; any inherited diagnostic must be tracked and removed, not silently
  treated as a permanent exemption. Run focused tests for the changed behavior.
- Preserve existing user data and unrelated work. Database migrations must be
  additive or explicitly preserve/transform prior data; never reset a user's
  database to upgrade its schema.
- Keep secrets, service-account credentials, and admin credentials out of the
  mobile client and repository. Never claim that a security rule, account
  deletion, content import, offline feature, or zero-cost requirement works
  unless it has an executable implementation and a verification case.
- Do not begin an implementation phase until the project owner has seen the
  findings and phase scope.

## Current repository baseline

The starting point is an existing Flutter application with feature folders,
Firebase Auth/Firestore/Storage/Messaging integrations, Riverpod, GoRouter,
Material 3, seven ARB locales, audio/speech packages, and Android/iOS host
projects. Firebase Bible and personal-data repositories are network-backed.
The current reader has basic book/chapter/translation selection, Firestore
search and verse actions. Reading plans and the assistant use remote Firestore
flows. These are an MVP foundation, not evidence that the offline-first,
complete-reader, privacy, administration, or content-completeness requirements
are finished.

At the pre-phase baseline, there was no established SQLite data layer, schema
migration framework, durable offline mutation queue, verified 66-book content
bundle/importer, complete account lifecycle, trusted admin workflow, or
end-to-end coverage of the requested product. See the baseline report shown to
the project owner and recheck the repository before relying on this snapshot.

### Phase 3 implementation status

- The local source of truth uses `sqflite` on Android/iOS. SQLite FTS4 with the
  `unicode61` tokenizer and `remove_diacritics=2` is the tested FTS5-equivalent;
  no paid service or generated database code is used. `sqflite_common_ffi` is
  test-only.
- Schema v2 is created and upgraded through sequential transactions. It
  contains Bible/provenance, private profile/preferences, reading history,
  bookmarks/highlights/notes, plan progress/reminders, prayer history, cache,
  and future sync outbox/tombstones.
- Startup imports only catalog-approved editions. The WEB importer verifies
  all 66 books, 1,189 chapters, 31,098 text verses, and five omitted-verse
  source notes, then records provenance and avoids duplicate imports.
- Bible, personal-data, and plan repositories are local-first and do not fetch
  Bible content from Firestore. Firebase configuration is optional for local
  reading. Sync behavior and identity linking remain Phase 4; no plan or
  commentary corpus is invented when approved content is unavailable.
- Automated SQLite/FTS/migration tests run with the bundled FFI adapter.
  Android/iOS native builds and device smoke tests remain unverified in the
  current Windows environment because Android SDK/Xcode are unavailable.

## Target architecture

Keep features modular under `lib/features/<feature>/`:

```text
lib/
  app/                 app bootstrap, theme, localization, router
  core/                shared errors, database, migrations, sync, security
  features/
    admin/             authorized content operations and audit trail
    assistant/         local study/retrieval, citations, conversation history
    auth/              local identity, Firebase account linking and lifecycle
    bible/             translations, canon, reader, comparison, references
    home/              verse of day, resume, active plans, shortcuts
    library/           public-domain people, places, timeline, themes
    plans/              offline plans, progress, reminders
    prayers/            private prayer journal and answer history
    profile/            private data, settings, export, delete account
    search/             SQLite full-text and reference search
    study/              bookmarks, highlights, notes, cross-references
    seasons/             life seasons and Scripture-led reading paths
    meditation/         silence/meditation and verse-card sharing
```

Within each feature, separate `domain/` contracts and models, `data/`
implementations/mappers, and `presentation/` screens/state. Keep platform and
Firebase SDK details out of domain contracts. Compose implementations using
Riverpod providers. Retain GoRouter and a five-destination shell: **Home,
Bibbia, Piani, Cerca, Profilo**. Use explicit loading, empty, offline,
permission-denied, and error states; never disguise a failure as valid content.

Treat SQLite as the source of truth for Bible content, personal study data,
reading position/history, plan progress, prayers, preferences, and cached
admin content. Put schema versioning and sequential, transactional migrations
in the shared core database layer. Repository streams should read local
committed state first. Cloud sync is an optional transport, not a prerequisite
for core functionality.

Use an outbox with stable operation IDs, idempotent cloud writes, retry/backoff,
tombstones for deletes, per-account ownership, and explicit conflict rules.
Persist an operation before showing a mutation as saved. A failed sync must
never roll back or hide locally committed data. Document recovery for sign-out,
account switching, reinstall, conflict, and interrupted migration.

### Domain errors and presentation states

Domain and repository contracts must not expose Firebase/SQLite exception
types. Map I/O, authorization, validation, missing-content, migration, and
conflict errors to typed feature/domain failures at the data boundary. Preserve
the cause for diagnostics without logging private content or secrets.
Presentation must distinguish loading, empty, offline-with-local-data,
permission-denied, retryable sync failure, validation error, and fatal local
storage failure. Never convert an exception into an empty success result. A
locally committed offline change remains successful locally even while its
cloud-sync state is pending or failed.

## Product and design requirements

### Bible-app foundations

- Read all 66 canonical books. Select translation, book, chapter, and verse;
  scroll smoothly; open a verse from search, notes, plans, and references.
- Compare at least two installed translations side by side or in a readable
  parallel layout. Configure Bible serif family, size, line-height, margins,
  and day/night reading palette, with persisted preferences.
- Support single/multiple verse selection and selection-aware actions:
  multi-colour highlights, bookmarks, private notes, copy, and native share.
- Search offline by word, exact phrase, and normalized Bible reference. Return
  verse references, filter by translation/book, and navigate to the result.
- Provide daily verse, one-tap resume, active-plan progress, history, and
  useful quick actions on Home.
- Make daily plans, progress, reminders, saved content, and private profile
  useful without a network connection.

### Distinctive study and daily-life features

- Surface optional, non-intrusive “Spiega il passo”, historical context, linked
  passages, and a biblical theme thread. Base all interpretive material on
  installed, reviewed, public-domain evangelical/protestant sources and
  verified citations. Separate sourced text from generated/editorial
  explanation; no paid AI API and no fabricated scholarly authority.
- Add searchable local people, places, and timeline cards linked to passages.
- Add “Stagioni della vita” journeys for anxiety, decisions, grief, new
  beginnings, and faith growth, with reviewable Scripture references.
- Include a private prayer journal with states and a dated history of updates
  to prayer answers.
- Make Bible references in notes and prayers tappable, with unambiguous parsing
  and a visible fallback for unsupported text.
- Implement quiet/meditation mode and polished, accessible, shareable verse
  cards generated locally.

### Visual system

- Default to a warm editorial Light theme: paper/cream backgrounds, high-contrast
  ink, restrained accent colours, ample whitespace, clear hierarchy, and
  deliberate empty/loading/error states.
- Offer a complete, legible Dark theme using restful charcoal/slate surfaces,
  never absolute black. Test text, icons, cards, dialogs, system bars, and reader
  controls in both modes.
- Use a licensed/redistributable serif for Bible text (for example Lora or
  Merriweather) and a licensed/redistributable sans serif for UI (for example
  Inter or Plus Jakarta Sans). Record the font license and ship its license
  notice; do not assume a font license.
- Follow Material 3, respect dynamic text scaling, RTL Arabic, contrast,
  semantics, screen readers, and touch target sizes. Use native share/clipboard
  APIs with localized success/failure states.

## Offline, cost, data, and copyright constraints

- Core reading, search, bookmarks, highlights, notes, plans, prayer journal,
  history, profile preferences, reference navigation, and installed study
  resources must work with airplane mode enabled after installation/content
  provisioning. Design and test actual process restarts while offline.
- Firebase Auth/Firestore may provide opt-in account and synchronization
  services. Never make Firebase availability a condition for local use. An
  anonymous/local profile and a signed-in cloud-linked profile must have
  explicit, safe identity transitions.
- Do not add a paid AI/model/search/analytics service, paid font/content
  subscription, or feature requiring a recurring vendor bill. Budget and test
  against explicitly documented Firebase free-tier quotas. A free-tier limit is
  not a guarantee of lifetime zero cost: disclose any risk and keep cloud
  services optional, rate-limited, and safely disabled if a feature would incur
  charges. Local features must remain usable when cloud sync is off.
- Bundle/import only texts, commentaries, cross-references, and media for which
  the exact source, edition, jurisdiction, redistribution, modification,
  attribution, and bundling rights have been checked and documented. “Public
  domain” is not a blanket legal conclusion. Verify the Luzzi Riveduta (1927),
  Diodati (1649), WEB, KJV, and every commentary/resource separately for the
  intended distribution territories. Do not copy data until approval is
  recorded in the content manifest.
- Supply an importer with a pinned source/version, checksum, licence record,
  deterministic IDs, parser validation, and an audit report. For each translation
  assert 66/66 expected books (39 Old Testament, 27 New Testament), canonical
  order, chapter totals against the approved manifest, non-empty verses, valid
  verse numbering, unique IDs, and resolvable cross-references. Fail the import
  on any missing/extra/duplicate record. “66 books” alone is not proof of
  complete text.

## Identity, privacy, authorization, and administration

- User notes, prayers, bookmarks, highlights, reading history, and preferences
  belong to one explicitly identified local/cloud account and are never public.
- Support sign-in/linking, sign-out, offline local-only use, export of the
  current user's data, and account/data deletion. Explain what can be deleted
  offline immediately and what cloud deletion remains pending; complete and
  verify cloud deletion on reconnection. Avoid orphaning local data or exposing
  it to a subsequent device user.
- Admin authority comes only from a server-verified Firebase custom claim or
  equivalent trusted server identity; never trust a client-editable profile
  field, route visibility, Firestore document, or locally cached role for
  authorization. Rules and privileged server operations must enforce the same
  role. Deny by default and test unauthenticated, regular-user, and admin cases.
- Restrict admin tasks to the approved role: manage daily verses, notices,
  plans, proofreading reports, and content checks. Make content changes
  auditable and validate them before publication. Cache safe read-only admin
  reference data locally; queue edits for sync and show their pending/rejected
  status. Offline admin UI does not confer authority to publish offline.
- Rules must enforce private per-user paths, immutable public Bible content,
  validated owner writes, restricted admin publication, and server-only
  privileged fields. Test rules in the Firebase Emulator Suite before deploy.
- Request only needed permissions. Do not store auth tokens or secrets in the
  SQLite app database. Sanitize exports and logs; do not log private journal or
  prayer content.

## Required verification

For each change block run `flutter analyze` and resolve diagnostics before
proceeding. Also run the narrowest applicable tests; execute the full test suite
at phase gates. Add migration fixtures from every shipped schema version,
offline/restart and sync-idempotence tests, all-66-book import checks,
repository/UI tests, Firebase emulator security-rule tests, and Android/iOS
smoke tests. Record the command and result in `ROADMAP.md` without claiming
checks that were not run.

