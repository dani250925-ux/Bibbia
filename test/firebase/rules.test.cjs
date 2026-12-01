const fs = require('node:fs');
const path = require('node:path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  deleteDoc,
} = require('firebase/firestore');
const {
  ref,
  uploadBytes,
  getBytes,
  deleteObject,
} = require('firebase/storage');

describe('Firestore and Storage ownership rules', function () {
  this.timeout(10000);
  let environment;

  before(async () => {
    environment = await initializeTestEnvironment({
      projectId: 'demo-bibbia',
      firestore: {
        rules: fs.readFileSync(path.resolve('firestore.rules'), 'utf8'),
      },
      storage: {
        rules: fs.readFileSync(path.resolve('storage.rules'), 'utf8'),
      },
    });
  });

  after(async () => {
    await environment.cleanup();
  });

  beforeEach(async () => {
    await environment.clearFirestore();
    await environment.clearStorage();
  });

  it('allows public scripture reads but denies all client scripture writes', async () => {
    const signedOut = environment.unauthenticatedContext().firestore();
    const owner = environment.authenticatedContext('reader-a').firestore();

    await assertSucceeds(getDoc(doc(signedOut, 'bible_verses', 'verse-1')));
    await assertFails(
      setDoc(doc(owner, 'bible_verses', 'verse-1'), { text: 'tampered' }),
    );
    await assertFails(
      setDoc(doc(signedOut, 'bible_verses', 'verse-1'), { text: 'tampered' }),
    );
  });

  it('isolates private records and validates owner writes', async () => {
    const owner = environment.authenticatedContext('reader-a').firestore();
    const other = environment.authenticatedContext('reader-b').firestore();
    const signedOut = environment.unauthenticatedContext().firestore();
    const record = {
      ownerId: 'reader-a',
      entityType: 'note',
      entityId: 'engwebp:john:3:16',
      lastOperationId: 'stable-operation-1',
      updatedAt: '2026-12-01T10:00:00.000Z',
      deleted: false,
      payload: {
        verseId: 'engwebp:john:3:16',
        note: 'Private note',
        updatedAt: '2026-12-01T10:00:00.000Z',
      },
    };

    await assertSucceeds(
      setDoc(doc(owner, 'users/reader-a/private_records/record-1'), record),
    );
    await assertSucceeds(
      getDoc(doc(owner, 'users/reader-a/private_records/record-1')),
    );
    await assertFails(
      getDoc(doc(other, 'users/reader-a/private_records/record-1')),
    );
    await assertFails(
      getDoc(doc(signedOut, 'users/reader-a/private_records/record-1')),
    );
    await assertFails(
      setDoc(
        doc(signedOut, 'users/reader-a/private_records/attack'),
        record,
      ),
    );
    await assertFails(
      setDoc(
        doc(other, 'users/reader-a/private_records/attack'),
        { ...record, ownerId: 'reader-b' },
      ),
    );
    await assertFails(
      setDoc(
        doc(owner, 'users/reader-a/private_records/invalid'),
        { ...record, payload: { ...record.payload, admin: true } },
      ),
    );
    await assertSucceeds(
      setDoc(doc(owner, 'users/reader-a/notes/verse-1'), {
        verseId: 'verse-1',
        translationId: 'engwebp',
        reference: 'John 3:16',
        note: 'My note',
        updatedAt: '2026-12-01T10:00:00.000Z',
      }),
    );
    await assertFails(
      setDoc(doc(owner, 'users/reader-a/notes/verse-2'), {
        verseId: 'verse-2',
        translationId: 'engwebp',
        reference: 'John 3:16',
        text: 'Bible text must not be copied to cloud',
        note: 'My note',
        updatedAt: '2026-12-01T10:00:00.000Z',
      }),
    );
    await assertFails(
      setDoc(
        doc(owner, 'users/reader-b/private_records/attack'),
        { ...record, ownerId: 'reader-b' },
      ),
    );
  });

  it('rejects forged admin fields and grants publication only to a signed claim', async () => {
    const ordinary = environment.authenticatedContext('ordinary').firestore();
    await environment.withSecurityRulesDisabled(async (context) => {
      await setDoc(
        doc(context.firestore(), 'admin_claim_versions/current-admin'),
        { version: 7 },
      );
      await setDoc(
        doc(context.firestore(), 'admin_claim_versions/former-admin'),
        { version: 8 },
      );
    });
    const staleRevoked = environment.authenticatedContext('former-admin', {
      admin: true,
      adminVersion: 7,
    }).firestore();
    const currentAdmin = environment
      .authenticatedContext('current-admin', {
        admin: true,
        adminVersion: 7,
      })
      .firestore();

    await assertFails(
      setDoc(doc(ordinary, 'daily_content/today'), {
        title: 'Forged',
        body: 'No authority',
        reference: 'John 3:16',
      }),
    );
    await assertFails(
      setDoc(doc(staleRevoked, 'daily_content/today'), {
        title: 'Revoked token after refresh',
        body: 'No authority',
        reference: 'John 3:16',
      }),
    );
    await assertFails(
      setDoc(doc(ordinary, 'users/ordinary'), {
        displayName: 'Reader',
        admin: true,
      }),
    );
    await assertFails(
      getDoc(doc(currentAdmin, 'admin_claim_versions/current-admin')),
    );
    await assertSucceeds(
      setDoc(doc(currentAdmin, 'daily_content/today'), {
        title: 'Verified claim',
        body: 'Approved content',
        reference: 'John 3:16',
      }),
    );
    await assertFails(
      setDoc(doc(currentAdmin, 'bible_verses/verse-1'), { text: 'tampered' }),
    );
  });

  it('allows own user files only and keeps public audio read-only', async () => {
    const ownerContext = environment.authenticatedContext('reader-a');
    const otherContext = environment.authenticatedContext('reader-b');
    const ownerStorage = ownerContext.storage();
    const otherStorage = otherContext.storage();
    const bytes = new Uint8Array([0x89, 0x50, 0x4e, 0x47]);

    await assertSucceeds(
      uploadBytes(ref(ownerStorage, 'users/reader-a/exports/data.pdf'), bytes, {
        contentType: 'application/pdf',
      }),
    );
    await assertFails(
      uploadBytes(ref(otherStorage, 'users/reader-a/exports/attack.pdf'), bytes, {
        contentType: 'application/pdf',
      }),
    );
    await assertFails(
      uploadBytes(ref(ownerStorage, 'users/reader-a/private.bin'), bytes, {
        contentType: 'application/octet-stream',
      }),
    );
    await assertFails(
      uploadBytes(ref(ownerStorage, 'audio/forged.mp3'), bytes, {
        contentType: 'audio/mpeg',
      }),
    );
    await assertFails(
      uploadBytes(
        ref(
          environment.authenticatedContext('admin', { admin: true }).storage(),
          'admin/private.json',
        ),
        bytes,
        { contentType: 'application/json' },
      ),
    );

    await environment.withSecurityRulesDisabled(async (context) => {
      await uploadBytes(ref(context.storage(), 'audio/approved.mp4'), bytes, {
        contentType: 'audio/mp4',
      });

      it('scopes messaging tokens to their owner and validates their shape', async () => {
        const owner = environment.authenticatedContext('reader-a').firestore();
        const other = environment.authenticatedContext('reader-b').firestore();
        const token = 'fcm-token-reader-a';
        const tokenReference = doc(owner, `users/reader-a/fcm_tokens/${token}`);

        await assertSucceeds(
          setDoc(tokenReference, {
            token,
            updatedAt: new Date(),
          }),
        );
        await assertSucceeds(getDoc(tokenReference));
        await assertFails(
          getDoc(doc(other, `users/reader-a/fcm_tokens/${token}`)),
        );
        await assertFails(
          setDoc(doc(owner, 'users/reader-a/fcm_tokens/forged'), {
            token: 'another-token',
            updatedAt: new Date(),
          }),
        );
        await assertSucceeds(deleteDoc(tokenReference));
      });
    });
    await assertSucceeds(
      getBytes(ref(ownerStorage, 'audio/approved.mp4')),
    );
    await assertFails(
      uploadBytes(
        ref(
          environment.unauthenticatedContext().storage(),
          'users/reader-a/exports/unsigned.pdf',
        ),
        bytes,
        { contentType: 'application/pdf' },
      ),
    );
    await assertSucceeds(
      deleteObject(ref(ownerStorage, 'users/reader-a/exports/data.pdf')),
    );
    await assertFails(
      getBytes(ref(otherStorage, 'users/reader-a/exports/data.pdf')),
    );
  });
});
