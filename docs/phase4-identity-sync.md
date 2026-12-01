# Phase 4 identity, sync, privacy, and cost notes

## Local identity and account transitions

SQLite remains the source of truth. Every private row and outbox operation is
scoped by a local owner ID. The initial local-only namespace is `local`;
Firebase UIDs are mapped to separate local namespaces. Signing into an unmapped
Firebase account selects its own empty namespace and fetches that account's
remote records. It does not import the current local namespace. Linking is a
separate, explicit action: existing local data is queued for upload under the
same owner ID. If the Firebase UID or local namespace is already linked
differently, the operation is rejected; no automatic merge, reassignment, or
overwrite is attempted.

Sign-out selects a local-only namespace; it does not delete the signed-out
account's local records. Switching Firebase users selects that user's
namespace. A shared device therefore needs an OS/device-user lock as well as
the app's account separation if the operating-system profile itself is shared;
the app does not claim to protect an unlocked device from its current user.
After reinstall, local-only data is not recoverable unless the user previously
exported it. A cloud-linked user can fetch synced records after authenticating
again. Unsynced local data and an unconfirmed offline deletion cannot survive
removal of the app's local database.

Auth tokens and credentials are owned by Firebase Auth, not copied into
SQLite, exports, or sync logs. Cloud operation payloads contain user-authored
records and references, not Bible verse text. Keep cloud sign-in and sync
disabled when Firebase is not configured; local reading and local mutations
remain available.

## Outbox and recovery

User changes and their durable outbox operation are written in one SQLite
transaction. Operation IDs are deterministic for owner/entity/revision/type;
the transport uses the operation ID to avoid reapplying a delivered mutation.
Deletes leave tombstones. Retry state and bounded backoff are stored locally;
an interrupted `syncing` operation is eligible for replay. A serialized sync
runner handles overlapping triggers, connectivity restoration starts sync, and
the persisted next-attempt time schedules bounded retries while online. A
stale-write conflict is surfaced for a user choice rather than silently merged.
Pending, retryable-error, and conflict counts are exposed to the profile UI.

An offline cloud-account deletion removes that owner's local records and
queues a durable deletion operation. The UI must report it as pending, not
complete. Reconnection and the same authenticated Firebase account are
required to retry; recent-authentication or network failures must leave the
operation pending. The client transport reports success only after its remote
deletion sequence and Firebase Auth deletion return successfully. Do not
uninstall or clear app data while a deletion is pending, or its local retry
record will be lost. Server-side deletion has not yet been verified against
the Firebase Emulator; see the verification limits below.

The JSON export contains the active owner's authored notes, references,
bookmarks, highlights, reading state, plan progress, prayers, and preferences.
It includes reading reminders and omits Bible verse text, Firebase UID, auth
credentials, outbox records, and internal sync diagnostics. Export locally
before deleting or reinstalling if the user needs an independent copy.

FCM tokens are stored in the signed-in user's private `fcm_tokens` subcollection
with owner-only rules and are removed as part of cloud account deletion.

## Authorization and administrator policy

Firestore and Storage rules default to deny and constrain private paths to the
authenticated owner. Public Bible content is client-read-only. Admin
publication requires a signed Firebase custom claim and a server-managed
claim-version document; clients cannot read or write the version document.
Storage has no client-admin exception. Custom claims and claim versions must
be provisioned/revoked only by a trusted server-side administrative process.
No client cache or UI role grants authority. This repository does not include
that provisioning service or claim credentials.

## Firebase quotas and cost controls

Firebase is an optional transport, not a local-storage dependency. No paid
AI/search API or recurring subscription is required by these local flows.
Firebase Spark/free quotas, product eligibility, pricing, and billing
requirements can change and vary by product, region, and account. A free-tier
quota is not a lifetime zero-cost guarantee. Before enabling production
Firestore, Auth, or Storage, check the current official Firebase pricing and
quota pages for the project's region and selected products.

Reads, writes, deletes, stored bytes, egress, Storage operations, authentication
volume, and abuse/retries are potential cost or quota drivers. Sync fetches
private records in pages and writes only pending operations, but growth and
replay can still consume quota. Apply least-privilege rules, monitor usage and
billing alerts, bound retries, and disable cloud sync safely if project policy
or quota is exceeded. Do not enable a product that requires a paid billing
plan without an explicit product-owner decision and user-facing disclosure.

## Verification state

Local migration, account isolation, transaction rollback, outbox replay and
deduplication (including ambiguous accepted delivery), conflict resolution,
connectivity retry scheduling, export, and local/offline deletion retry have
focused automated tests. Firestore/Storage ownership and admin-rule fixtures
cover signed-out, owner/other-owner, malformed writes, stale/revoked admin, and
current-admin cases.

The Dart Firebase Auth/Firestore transport, remote import/replay end-to-end,
remote account deletion, and deletion confirmation have not been verified
against the Emulator. The local account-switch test is not a second physical
device test. Do not report cloud sync or cloud deletion as fully verified until
those integration tests and a device-isolation test pass.

The latest `npm run test:emulators` attempt could not launch the Firebase
Emulator Suite because `java -version` could not be spawned in the current
Windows environment. `node --check` verifies only JavaScript syntax, not rule
behavior; install a JDK and rerun the documented suite before closing Phase 4.
