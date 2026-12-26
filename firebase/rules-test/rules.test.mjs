// Security rules tests. Run with:
//   firebase emulators:exec --only firestore --project demo-natter "npm --prefix firebase/rules-test test"
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteField,
  doc,
  getDoc,
  getDocs,
  increment,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

const CHAT = 'alice_bob';
let env;

const db = (uid) =>
  uid ? env.authenticatedContext(uid).firestore() : env.unauthenticatedContext().firestore();

/** Writes data with the rules switched off, to set up a scene. */
const seed = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));

const profile = (uid, username, extra = {}) => ({
  uid,
  displayName: uid[0].toUpperCase() + uid.slice(1),
  username,
  usernameLower: username.toLowerCase(),
  createdAt: serverTimestamp(),
  lastSeen: serverTimestamp(),
  online: true,
  ...extra,
});

const newChat = (a, b) => ({
  participants: [a, b].sort(),
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  lastMessage: null,
  unread: { [a]: 0, [b]: 0 },
  lastRead: {},
  typing: {},
});

const message = (senderId, text = 'hello') => ({
  senderId,
  text,
  sentAt: serverTimestamp(),
  replyTo: null,
  reactions: {},
  deleted: false,
});

async function seedChatWithMessage() {
  await seed(async (d) => {
    await setDoc(doc(d, 'chats', CHAT), { ...newChat('alice', 'bob'), updatedAt: Timestamp.now() });
    await setDoc(doc(d, `chats/${CHAT}/messages/m1`), { ...message('alice'), sentAt: Timestamp.now() });
  });
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-natter',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

beforeEach(() => env.clearFirestore());
after(() => env.cleanup());

describe('signed out', () => {
  test('cannot read profiles, chats or messages', async () => {
    await seedChatWithMessage();
    await assertFails(getDocs(collection(db(), 'users')));
    await assertFails(getDoc(doc(db(), 'chats', CHAT)));
    await assertFails(getDocs(collection(db(), `chats/${CHAT}/messages`)));
  });

  test('can check whether one username is taken, but not list them', async () => {
    await seed((d) => setDoc(doc(d, 'usernames', 'alice'), { uid: 'alice' }));
    await assertSucceeds(getDoc(doc(db(), 'usernames', 'alice')));
    await assertFails(getDocs(collection(db(), 'usernames')));
  });

  test('cannot read the old v1 chat_rooms data', async () => {
    await seed((d) => setDoc(doc(d, 'chat_rooms/alice_bob/messages/x'), { message: 'old' }));
    await assertFails(getDoc(doc(db('alice'), 'chat_rooms/alice_bob/messages/x')));
  });
});

describe('profiles and usernames', () => {
  test('a new user can claim a username and create a profile together', async () => {
    const d = db('alice');
    const batch = writeBatch(d);
    batch.set(doc(d, 'usernames', 'alice'), { uid: 'alice' });
    batch.set(doc(d, 'users', 'alice'), profile('alice', 'Alice'));
    await assertSucceeds(batch.commit());
  });

  test('a profile without a matching username claim is rejected', async () => {
    await assertFails(setDoc(doc(db('alice'), 'users', 'alice'), profile('alice', 'alice')));
  });

  test('a taken username cannot be claimed again', async () => {
    await seed((d) => setDoc(doc(d, 'usernames', 'alice'), { uid: 'alice' }));
    const d = db('mallory');
    const batch = writeBatch(d);
    batch.set(doc(d, 'usernames', 'alice'), { uid: 'mallory' });
    batch.set(doc(d, 'users', 'mallory'), profile('mallory', 'alice'));
    await assertFails(batch.commit());
  });

  test('nobody can write someone else\u2019s profile', async () => {
    await seed(async (d) => {
      await setDoc(doc(d, 'usernames', 'alice'), { uid: 'alice' });
      await setDoc(doc(d, 'users', 'alice'), profile('alice', 'alice'));
    });
    await assertFails(updateDoc(doc(db('mallory'), 'users', 'alice'), { displayName: 'Hacked' }));
  });

  test('profiles cannot carry extra fields such as an email', async () => {
    const d = db('alice');
    const batch = writeBatch(d);
    batch.set(doc(d, 'usernames', 'alice'), { uid: 'alice' });
    batch.set(doc(d, 'users', 'alice'), profile('alice', 'alice', { email: 'a@example.com' }));
    await assertFails(batch.commit());
  });

  test('a v1 profile (email, no username) can be upgraded by its owner', async () => {
    await seed((d) => setDoc(doc(d, 'users', 'alice'), { uid: 'alice', email: 'a@example.com' }));
    const d = db('alice');
    const batch = writeBatch(d);
    batch.set(doc(d, 'usernames', 'alice'), { uid: 'alice' });
    batch.set(doc(d, 'users', 'alice'), profile('alice', 'alice'));
    await assertSucceeds(batch.commit());
  });

  test('usernames cannot be changed later', async () => {
    await seed(async (d) => {
      await setDoc(doc(d, 'usernames', 'alice'), { uid: 'alice' });
      await setDoc(doc(d, 'usernames', 'queen'), { uid: 'alice' });
      await setDoc(doc(d, 'users', 'alice'), { ...profile('alice', 'alice'), createdAt: Timestamp.now(), lastSeen: Timestamp.now() });
    });
    await assertFails(
      updateDoc(doc(db('alice'), 'users', 'alice'), { username: 'queen', usernameLower: 'queen' }),
    );
  });

  test('the owner can rename themselves and update presence', async () => {
    await seed(async (d) => {
      await setDoc(doc(d, 'usernames', 'alice'), { uid: 'alice' });
      await setDoc(doc(d, 'users', 'alice'), { ...profile('alice', 'alice'), createdAt: Timestamp.now(), lastSeen: Timestamp.now() });
    });
    const ref = doc(db('alice'), 'users', 'alice');
    await assertSucceeds(updateDoc(ref, { displayName: 'Alice L.' }));
    await assertSucceeds(updateDoc(ref, { online: false, lastSeen: serverTimestamp() }));
  });
});

describe('chats', () => {
  test('participants can check for and create their chat', async () => {
    const d = db('alice');
    await assertSucceeds(getDoc(doc(d, 'chats', CHAT)));
    await assertSucceeds(setDoc(doc(d, 'chats', CHAT), newChat('alice', 'bob')));
  });

  test('outsiders cannot create, read or list someone else\u2019s chat', async () => {
    await assertFails(setDoc(doc(db('mallory'), 'chats', CHAT), newChat('alice', 'bob')));
    await seedChatWithMessage();
    await assertFails(getDoc(doc(db('mallory'), 'chats', CHAT)));
    await assertFails(
      getDocs(query(collection(db('mallory'), 'chats'), where('participants', 'array-contains', 'alice'))),
    );
  });

  test('a chat id must be the two sorted uids', async () => {
    await assertFails(setDoc(doc(db('alice'), 'chats', 'bob_alice'), newChat('alice', 'bob')));
    await assertFails(setDoc(doc(db('alice'), 'chats', 'alice_alice'), newChat('alice', 'alice')));
  });

  test('a user can list their own chats', async () => {
    await seedChatWithMessage();
    const q = query(
      collection(db('bob'), 'chats'),
      where('participants', 'array-contains', 'bob'),
      orderBy('updatedAt', 'desc'),
    );
    await assertSucceeds(getDocs(q));
  });

  test('sending: message plus chat summary in one batch', async () => {
    await seedChatWithMessage();
    const d = db('bob');
    const batch = writeBatch(d);
    batch.set(doc(d, `chats/${CHAT}/messages/m2`), message('bob', 'hey'));
    batch.update(doc(d, 'chats', CHAT), {
      lastMessage: { text: 'hey', senderId: 'bob', sentAt: serverTimestamp() },
      updatedAt: serverTimestamp(),
      'unread.alice': increment(1),
      'typing.bob': deleteField(),
    });
    await assertSucceeds(batch.commit());
  });

  test('nobody can send as someone else', async () => {
    await seedChatWithMessage();
    await assertFails(setDoc(doc(db('bob'), `chats/${CHAT}/messages/fake`), message('alice', 'I owe Bob money')));
    await assertFails(
      updateDoc(doc(db('bob'), 'chats', CHAT), {
        lastMessage: { text: 'fake', senderId: 'alice', sentAt: serverTimestamp() },
      }),
    );
  });

  test('outsiders cannot read or post messages', async () => {
    await seedChatWithMessage();
    await assertFails(getDocs(collection(db('mallory'), `chats/${CHAT}/messages`)));
    await assertFails(setDoc(doc(db('mallory'), `chats/${CHAT}/messages/x`), message('mallory')));
  });

  test('messages must have text, at most 4000 characters', async () => {
    await seedChatWithMessage();
    const d = db('alice');
    await assertFails(setDoc(doc(d, `chats/${CHAT}/messages/e`), message('alice', '')));
    await assertFails(setDoc(doc(d, `chats/${CHAT}/messages/l`), message('alice', 'x'.repeat(4001))));
  });

  test('unread counts: clear my own, add one to theirs, nothing else', async () => {
    await seedChatWithMessage();
    const ref = doc(db('alice'), 'chats', CHAT);
    await assertSucceeds(updateDoc(ref, { 'unread.bob': increment(1) }));
    await assertFails(updateDoc(ref, { 'unread.bob': 50 }));
    await assertSucceeds(updateDoc(ref, { 'unread.alice': 0, 'lastRead.alice': serverTimestamp() }));
  });

  test('typing and read markers: only my own entry', async () => {
    await seedChatWithMessage();
    const ref = doc(db('alice'), 'chats', CHAT);
    await assertSucceeds(updateDoc(ref, { 'typing.alice': serverTimestamp() }));
    await assertFails(updateDoc(ref, { 'typing.bob': serverTimestamp() }));
    await assertFails(updateDoc(ref, { 'lastRead.bob': serverTimestamp() }));
  });

  test('participants cannot be changed', async () => {
    await seedChatWithMessage();
    await assertFails(updateDoc(doc(db('alice'), 'chats', CHAT), { participants: ['alice', 'mallory'] }));
  });
});

describe('editing, deleting and reacting', () => {
  test('anyone in the chat can react, but only as themselves', async () => {
    await seedChatWithMessage();
    const ref = doc(db('bob'), `chats/${CHAT}/messages/m1`);
    await assertSucceeds(updateDoc(ref, { 'reactions.bob': '❤️' }));
    await assertSucceeds(updateDoc(ref, { 'reactions.bob': deleteField() }));
    await assertFails(updateDoc(ref, { 'reactions.alice': '😂' }));
  });

  test('the sender can edit within 15 minutes', async () => {
    await seedChatWithMessage();
    await assertSucceeds(
      updateDoc(doc(db('alice'), `chats/${CHAT}/messages/m1`), { text: 'hello!', editedAt: serverTimestamp() }),
    );
  });

  test('editing is refused after 15 minutes', async () => {
    await seed((d) =>
      setDoc(doc(d, `chats/${CHAT}/messages/old`), {
        ...message('alice'),
        sentAt: Timestamp.fromMillis(Date.now() - 16 * 60 * 1000),
      }),
    );
    await assertFails(
      updateDoc(doc(db('alice'), `chats/${CHAT}/messages/old`), { text: 'too late', editedAt: serverTimestamp() }),
    );
  });

  test('only the sender can edit or delete', async () => {
    await seedChatWithMessage();
    const ref = doc(db('bob'), `chats/${CHAT}/messages/m1`);
    await assertFails(updateDoc(ref, { text: 'changed', editedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { deleted: true, text: '' }));
  });

  test('delete for everyone wipes the text', async () => {
    await seedChatWithMessage();
    const ref = doc(db('alice'), `chats/${CHAT}/messages/m1`);
    await assertFails(updateDoc(ref, { deleted: true }));
    await assertSucceeds(updateDoc(ref, { deleted: true, text: '', replyTo: null, reactions: {} }));
  });

  test('messages can never be hard-deleted', async () => {
    await seedChatWithMessage();
    const { deleteDoc } = await import('firebase/firestore');
    await assertFails(deleteDoc(doc(db('alice'), `chats/${CHAT}/messages/m1`)));
  });
});
