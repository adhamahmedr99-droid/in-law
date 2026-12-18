// Firestore rules tests for firestore.rules.
//
//   npm install
//   npm run test:rules        # starts the Firestore emulator, runs these tests
//
// Each test signs in as a user with the emulator's test SDK and checks what the
// rules allow. Nothing here touches the live project: the emulator is local.

import { before, beforeEach, after, describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  addDoc,
  collection,
  deleteDoc,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

const PROJECT_ID = 'in-law-566d4';
const here = dirname(fileURLToPath(import.meta.url));
const RULES = readFileSync(join(here, '..', '..', 'firestore.rules'), 'utf8');

const ADMIN = 'DQIDBR0vHoXjWhxMJr0PtZw3aal1';
const ALICE = 'alice-uid';
const BOB = 'bob-uid';
const CAROL = 'carol-uid';

let env;

const alice = () => env.authenticatedContext(ALICE, { email: 'alice@example.com' }).firestore();
const bob = () => env.authenticatedContext(BOB, { email: 'bob@example.com' }).firestore();
const carol = () => env.authenticatedContext(CAROL, { email: 'carol@example.com' }).firestore();
const admin = () => env.authenticatedContext(ADMIN, { email: 'admin@example.com' }).firestore();
const anon = () => env.unauthenticatedContext().firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { host: '127.0.0.1', port: 8085, rules: RULES },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users', ALICE), {
      displayName: 'Alice Adel',
      accountType: 'lawyer',
      phone: '',
      email: 'alice@example.com',
      updatedAt: serverTimestamp(),
    });
    await setDoc(doc(db, 'users', BOB), {
      displayName: 'Bob Barakat',
      accountType: 'student',
      phone: '',
      email: 'bob@example.com',
      updatedAt: serverTimestamp(),
    });
  });
});

after(async () => {
  await env.cleanup();
});

describe('community feed', () => {
  it('refuses reads from signed-out visitors', async () => {
    await assertFails(getDoc(doc(anon(), 'communityPosts', 'anything')));
  });

  it('lets a member post under their own name', async () => {
    await assertSucceeds(
      addDoc(collection(alice(), 'communityPosts'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: 'First post',
        createdAt: serverTimestamp(),
      }),
    );
  });

  it('refuses a post written under another member name', async () => {
    await assertFails(
      addDoc(collection(alice(), 'communityPosts'), {
        authorUid: ALICE,
        authorName: 'Bob Barakat',
        text: 'Not mine',
        createdAt: serverTimestamp(),
      }),
    );
  });

  it('refuses a post that claims another member uid', async () => {
    await assertFails(
      addDoc(collection(bob(), 'communityPosts'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: 'Forged',
        createdAt: serverTimestamp(),
      }),
    );
  });

  it('refuses extra fields on a post', async () => {
    await assertFails(
      addDoc(collection(alice(), 'communityPosts'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: 'With extra',
        createdAt: serverTimestamp(),
        pinned: true,
      }),
    );
  });

  it('refuses an empty or oversized post', async () => {
    await assertFails(
      addDoc(collection(alice(), 'communityPosts'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: '',
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(
      addDoc(collection(alice(), 'communityPosts'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: 'x'.repeat(2001),
        createdAt: serverTimestamp(),
      }),
    );
  });

  it('lets only the author delete their post', async () => {
    let postId;
    await env.withSecurityRulesDisabled(async (ctx) => {
      const ref = await addDoc(collection(ctx.firestore(), 'communityPosts'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: 'Mine',
        createdAt: serverTimestamp(),
      });
      postId = ref.id;
    });
    await assertFails(deleteDoc(doc(bob(), 'communityPosts', postId)));
    await assertSucceeds(deleteDoc(doc(alice(), 'communityPosts', postId)));
  });

  it('applies the same author check to replies', async () => {
    let postId;
    await env.withSecurityRulesDisabled(async (ctx) => {
      const ref = await addDoc(collection(ctx.firestore(), 'communityPosts'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: 'Question',
        createdAt: serverTimestamp(),
      });
      postId = ref.id;
    });
    await assertSucceeds(
      addDoc(collection(bob(), 'communityPosts', postId, 'replies'), {
        authorUid: BOB,
        authorName: 'Bob Barakat',
        text: 'Answer',
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(
      addDoc(collection(bob(), 'communityPosts', postId, 'replies'), {
        authorUid: BOB,
        authorName: 'Alice Adel',
        text: 'Answer as Alice',
        createdAt: serverTimestamp(),
      }),
    );
  });
});

describe('shared room', () => {
  it('takes a message from a member and refuses a forged name', async () => {
    await assertSucceeds(
      addDoc(collection(alice(), 'communityChat'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: 'Hello everyone',
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(
      addDoc(collection(bob(), 'communityChat'), {
        authorUid: BOB,
        authorName: 'Alice Adel',
        text: 'Impersonation',
        createdAt: serverTimestamp(),
      }),
    );
  });

  it('refuses signed-out writes', async () => {
    await assertFails(
      addDoc(collection(anon(), 'communityChat'), {
        authorUid: ALICE,
        authorName: 'Alice Adel',
        text: 'Anon',
        createdAt: serverTimestamp(),
      }),
    );
  });
});

describe('member records', () => {
  it('keeps a private account readable by its owner and an admin only', async () => {
    await assertSucceeds(getDoc(doc(alice(), 'users', ALICE)));
    await assertFails(getDoc(doc(bob(), 'users', ALICE)));
    await assertSucceeds(getDoc(doc(admin(), 'users', ALICE)));
  });

  it('refuses writing someone else record', async () => {
    await assertFails(
      setDoc(doc(bob(), 'users', ALICE), {
        displayName: 'Hacked',
        accountType: 'lawyer',
        phone: '',
        email: 'bob@example.com',
        updatedAt: serverTimestamp(),
      }),
    );
  });

  it('keeps workspace subcollections owner-only', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), 'users', ALICE, 'clients', 'c1'), { name: 'Client' }),
    );
    await assertFails(getDoc(doc(bob(), 'users', ALICE, 'clients', 'c1')));
    await assertFails(
      setDoc(doc(bob(), 'users', ALICE, 'drafts', 'd1'), { text: 'x' }),
    );
  });

  it('publishes a directory profile the owner controls', async () => {
    const profile = {
      displayName: 'Alice Adel',
      accountType: 'lawyer',
      headline: 'محامية',
      governorate: 'الإسكندرية',
      specialization: 'قانون مدني',
      bio: 'خبرة عشر سنوات',
      updatedAt: serverTimestamp(),
    };
    await assertSucceeds(setDoc(doc(alice(), 'publicProfiles', ALICE), profile));
    await assertSucceeds(getDoc(doc(bob(), 'publicProfiles', ALICE)));
    await assertFails(setDoc(doc(bob(), 'publicProfiles', ALICE), profile));
    await assertFails(
      setDoc(doc(alice(), 'publicProfiles', ALICE), { ...profile, bio: 'x'.repeat(3001) }),
    );
  });

  it('keeps profile images to the owner', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), 'profileMedia', ALICE), { photo: 'AAAA', updatedAt: serverTimestamp() }),
    );
    await assertFails(getDoc(doc(bob(), 'profileMedia', ALICE)));
  });
});

describe('careers', () => {
  it('shows listings to members and keeps applications private', async () => {
    let postId;
    await assertSucceeds(
      addDoc(collection(alice(), 'jobPosts'), {
        authorUid: ALICE,
        officeName: 'مكتب عادل',
        title: 'محامي',
        governorate: 'الإسكندرية',
        kind: 'full-time',
        description: 'وصف الوظيفة',
        createdAt: serverTimestamp(),
      }),
    );
    await env.withSecurityRulesDisabled(async (ctx) => {
      const ref = await addDoc(collection(ctx.firestore(), 'jobPosts'), {
        authorUid: ALICE,
        officeName: 'مكتب عادل',
        title: 'محامي',
        governorate: 'الإسكندرية',
        kind: 'full-time',
        description: 'وصف الوظيفة',
        createdAt: serverTimestamp(),
      });
      postId = ref.id;
    });

    await assertSucceeds(
      setDoc(doc(bob(), 'jobPosts', postId, 'applications', BOB), {
        applicantUid: BOB,
        applicantName: 'Bob Barakat',
        note: 'مهتم بالوظيفة',
        cvLink: 'https://example.com/cv',
        createdAt: serverTimestamp(),
      }),
    );
    await assertSucceeds(getDoc(doc(alice(), 'jobPosts', postId, 'applications', BOB)));
    await assertSucceeds(getDoc(doc(bob(), 'jobPosts', postId, 'applications', BOB)));
    await assertFails(getDoc(doc(carol(), 'jobPosts', postId, 'applications', BOB)));
    await assertFails(
      setDoc(doc(carol(), 'jobPosts', postId, 'applications', BOB), {
        applicantUid: BOB,
        applicantName: 'Bob Barakat',
        note: 'not mine',
        cvLink: '',
        createdAt: serverTimestamp(),
      }),
    );
  });
});

describe('private conversations', () => {
  it('keeps a thread to its two members', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), 'dmThreads', 'alice_bob'), {
        uids: [ALICE, BOB],
        lastText: '',
        lastAt: serverTimestamp(),
        lastUid: ALICE,
      }),
    );
    await assertSucceeds(getDoc(doc(bob(), 'dmThreads', 'alice_bob')));
    await assertFails(getDoc(doc(carol(), 'dmThreads', 'alice_bob')));
  });

  it('lets a member send and read messages, and keeps others out', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'dmThreads', 'alice_bob'), {
        uids: [ALICE, BOB],
        lastText: '',
        lastAt: serverTimestamp(),
        lastUid: ALICE,
      });
    });
    await assertSucceeds(
      addDoc(collection(bob(), 'dmThreads', 'alice_bob', 'messages'), {
        authorUid: BOB,
        text: 'مرحبا',
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(
      addDoc(collection(carol(), 'dmThreads', 'alice_bob', 'messages'), {
        authorUid: CAROL,
        text: 'تطفل',
        createdAt: serverTimestamp(),
      }),
    );
  });

  it('refuses adding a third member to an existing thread', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'dmThreads', 'alice_bob'), {
        uids: [ALICE, BOB],
        lastText: '',
        lastAt: serverTimestamp(),
        lastUid: ALICE,
      });
    });
    await assertFails(
      setDoc(
        doc(alice(), 'dmThreads', 'alice_bob'),
        { uids: [ALICE, BOB, CAROL], lastText: '', lastAt: serverTimestamp(), lastUid: ALICE },
        { merge: false },
      ),
    );
  });
});

describe('reports', () => {
  it('accepts a member report and keeps reports to admins', async () => {
    await assertSucceeds(
      addDoc(collection(bob(), 'reports'), {
        kind: 'post',
        targetPath: 'communityPosts/abc',
        reporterUid: BOB,
        reason: 'محتوى مسيء',
        createdAt: serverTimestamp(),
      }),
    );
    await assertFails(getDoc(doc(bob(), 'reports', 'anything')));
    await assertSucceeds(getDoc(doc(admin(), 'reports', 'anything')));
  });
});
