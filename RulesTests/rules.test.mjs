// From RulesTests run npm install, then npm test. Only use the Emulator Suite.
import { after, test } from 'node:test';
import { randomUUID } from 'node:crypto';
import { strict as assert } from 'node:assert';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { setLogLevel, serverTimestamp } from 'firebase/firestore';

function emulator(address) {
  assert.match(address ?? '', /^(127\.0\.0\.1|localhost):\d+$/);
  const [host, port] = address.split(':');
  return { host, port: Number(port) };
}

const env = await initializeTestEnvironment({
  projectId: 'demo-wayfolio',
  firestore: emulator(process.env.FIRESTORE_EMULATOR_HOST),
  storage: emulator(process.env.FIREBASE_STORAGE_EMULATOR_HOST)
});
after(() => env.cleanup());
setLogLevel('error');

const guest = env.unauthenticatedContext();
const user = uid => env.authenticatedContext(uid, { email_verified: true });
const alice = user('alice');
const bob = user('bob');
const unverified = env.authenticatedContext('alice', { email_verified: false });
const apple = env.authenticatedContext('apple', {
  email_verified: false,
  firebase: { sign_in_provider: 'apple.com', identities: {} }
});
const doc = (actor, path) => actor.firestore().doc(path);
const blob = (actor, path) => actor.storage().ref(path);
const upload = (actor, path, contentType = 'image/jpeg') =>
  blob(actor, path).put(Uint8Array.of(0xff, 0xd8, 0xff, 0xd9), { contentType });
const readImage = (actor, path) => blob(actor, path).getMetadata();

const envelope = {
  kind: 'adventure', payload: {}, mutationId: randomUUID(), deleted: false, updatedAt: serverTimestamp()
};
const profile = { ...envelope, kind: 'profile', username: '', nickname: 'Alice', pinnedAdventureIDs: [] };

test('Private profile and all descendants require a verified owner, including progress', async () => {
  const id = randomUUID();
  const paths = ['users/alice', 'users/alice/adventures/' + id,
    'users/alice/adventures/' + id + '/routes/' + randomUUID(), 'users/alice/progress/' + id];
  for (const path of paths) {
    const data = path === paths[0] ? profile : envelope;
    await assertSucceeds(doc(alice, path).set(data));
    await assertSucceeds(doc(alice, path).get());
    for (const other of [guest, bob, unverified]) {
      await assertFails(doc(other, path).get());
      await assertFails(doc(other, path).set(data));
      await assertFails(doc(other, path).delete());
    }
  }
  await assertFails(guest.firestore().collection('users').get());
  const { username, ...missingUsername } = profile;
  await assertFails(doc(alice, 'users/alice').set(missingUsername));
  await assertFails(doc(alice, 'users/alice').set({ ...profile, username: 'Invalid!' }));
  await assertFails(doc(alice, 'users/alice').set({ ...profile, isAdmin: true }));
  await assertSucceeds(doc(apple, 'users/apple').set(profile));
  await assertSucceeds(doc(alice, paths[1]).set({ ...envelope, imagePath: 'covers/alice/' + id }));
  await assertFails(doc(alice, paths[1]).set({ ...envelope, imagePath: 'covers/bob/' + id }));
  await assertSucceeds(doc(alice, paths[1]).set({ ...envelope, deleted: true }));
  await assertFails(doc(alice, paths[1]).set({ ...envelope, updatedAt: new Date(0) }));
});

function release(id, version = randomUUID()) {
  return {
    creatorId: 'alice', version, title: 'Walk', username: '', nickname: 'Alice',
    coverPath: ['releases', 'alice', id, version, id].join('/'),
    updatedAt: serverTimestamp(), count: 5
  };
}

test('Only the creator can publish, edit or remove a valid listing', async () => {
  const id = randomUUID();
  const path = 'publicAdventures/' + id;
  const v = release(id);
  const { username, ...missingUsername } = v;
  await assertFails(doc(alice, path).set(missingUsername));
  await assertFails(doc(alice, path).set({ ...v, username: 'unreserved' }));
  for (const actor of [guest, unverified, bob]) await assertFails(doc(actor, path).set(v));
  await assertFails(doc(alice, path).set({ ...v, creatorId: 'bob' }));
  await assertFails(doc(alice, path).set({ ...v, title: 123 }));
  await assertSucceeds(doc(alice, path).set(v));
  await assertSucceeds(guest.firestore().collection('publicAdventures').get());
  await assertFails(doc(bob, path).set({ ...v, creatorId: 'bob', coverPath: v.coverPath.replace('alice', 'bob') }));
  await assertFails(doc(bob, path).delete());
  for (const invalid of [
    { title: 'x'.repeat(513) }, { count: -1 }, { count: 0.5 }, { updatedAt: new Date(0) },
    { creatorId: 'bob' }, { extra: true }, { coverPath: 'avatars/alice' }
  ]) await assertFails(doc(alice, path).set({ ...v, ...invalid }));
  await assertSucceeds(doc(alice, path).set(release(id)));
  await assertSucceeds(doc(alice, path).delete());
});

test('Guests can read only the selected version, including images', async () => {
  const id = randomUUID();
  const path = 'publicAdventures/' + id;
  const v = release(id);
  const items = path + '/authors/alice/releases/' + v.version + '/items';
  const route = randomUUID();
  const wp = randomUUID();
  const clue = randomUUID();
  const leg = randomUUID();
  const content = [
    ['adventure', { id, title: 'Walk', intro: 'Walk', types: [0,1], advisories: [], dayCount: 1, addedAt: 1 }],
    ['route', { id: route, parent: id, title: 'Route', day: 1, order: 0, transport: 'walking' }],
    ['waypoint', { id: wp, parent: route, name: 'Place', icon: 'pin', order: 0,
      latitude: 10, longitude: 100, radius: 100, schedule: { startHour: 0, startMinute: 0, endHour: 1, endMinute: 0 } }],
    ['clue', { id: clue, parent: wp, name: 'Clue', icon: 'key', order: 0, detail: 'Clue',
      question: { question: 'What?', answer: 'Box', hint: 'Square', isChecked: false, threshhold: 5 } }],
    ['leg', { id: leg, parent: route, order: 0, start: wp, end: randomUUID(), transport: 'transit' }]
  ];
  for (const [kind, payload] of content) {
    const item = items + '/' + payload.id;
    const data = { kind, payload };
    if (kind === 'adventure') data.imagePath = v.coverPath;
    await assertSucceeds(doc(alice, item).set(data));
    await assertFails(doc(bob, item).set(data));
    await assertFails(doc(alice, item).set({ ...data, payload: { ...payload, status: 'started' } }));
    await assertFails(doc(alice, item).set({ ...data, imagePath: 'avatars/bob' }));
    await assertFails(doc(guest, item).get());
  }
  const list = () => guest.firestore().collection(items).get();
  await assertFails(list());
  await assertSucceeds(upload(alice, v.coverPath));
  await assertFails(upload(bob, v.coverPath));
  await assertFails(readImage(guest, v.coverPath));
  await assertSucceeds(doc(alice, path).set(v));
  assert.equal((await assertSucceeds(list())).size, 5);
  await assertFails(doc(bob, items.replace('/alice/', '/bob/') + '/' + id).set({
    kind: 'adventure', payload: content[0][1]
  }));
  const cluePayload = content[3][1];
  await assertFails(doc(alice, items + '/' + clue).set({
    kind: 'clue', payload: { ...cluePayload, question: { ...cluePayload.question, response: 'my guess' } }
  }));
  await assertSucceeds(readImage(guest, v.coverPath));
  await assertSucceeds(doc(alice, path).set(release(id)));
  await assertFails(list());
  await assertFails(readImage(guest, v.coverPath));
  await assertSucceeds(doc(alice, path).delete());
  await assertFails(doc(guest, items + '/' + id).get());
  await assertFails(readImage(guest, v.coverPath));
});

test('Avatars are public, draft images are private and only owners can write JPEGs', async () => {
  for (const path of ['avatars/alice', 'covers/alice/' + randomUUID(), 'clues/alice/' + randomUUID()]) {
    for (const actor of [guest, bob, unverified]) await assertFails(upload(actor, path));
    await assertFails(upload(alice, path, 'text/plain'));
    await assertSucceeds(upload(alice, path));
    await assertSucceeds(readImage(alice, path));
    if (path.startsWith('avatars/')) await assertSucceeds(readImage(guest, path));
    else {
      await assertFails(readImage(guest, path));
      await assertFails(readImage(bob, path));
    }
    await assertFails(blob(bob, path).delete());
    await assertSucceeds(blob(alice, path).delete());
  }
});

test('Only the owner can list their image folders, for account deletion', async () => {
  const { listAll } = await import('firebase/storage');
  const id = randomUUID();
  await assertSucceeds(upload(alice, 'covers/alice/' + id));
  for (const prefix of ['covers/alice', 'clues/alice', 'releases/alice', 'releases/alice/' + id]) {
    await assertSucceeds(listAll(blob(alice, prefix)));
    for (const actor of [guest, bob, unverified]) await assertFails(listAll(blob(actor, prefix)));
  }
  await assertFails(listAll(blob(alice, 'covers/bob')));
  await assertFails(listAll(blob(alice, 'avatars')));
  await assertSucceeds(blob(alice, 'covers/alice/' + id).delete());
});
