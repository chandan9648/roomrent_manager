import assert from 'node:assert/strict';
import { before, after, test } from 'node:test';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');
const { claimDueReminder, reminderReference } = require('../src/firestore_store');
assert.ok(process.env.GCLOUD_PROJECT?.startsWith('demo-') && /^(localhost|127\.0\.0\.1):\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST ?? ''),
    'Only local demo emulators are allowed.');
const app = initializeApp({ projectId: process.env.GCLOUD_PROJECT }, 'reminder-integration');
const db = getFirestore(app);
const owner = `reminder-test-${Date.now()}`;
let sequence = 0;
before(() => db.doc('system/whatsapp').set({ enabled: true }));
after(() => deleteApp(app));
async function fixture(overrides = {}) {
  const ref = db.doc(`users/${owner}/tenants/t-${++sequence}`);
  await ref.set({ name: 'Amit', propertyName: 'House', roomNo: '101', phone: '+919876543210',
    about: 'Teacher', rent: 5000, active: true, deleted: false, whatsappReminders: true,
    whatsappConsentAt: Timestamp.now(), joinedOn: '2026-11-10', firstDueOn: '2026-12-10', rentSchedule: 'anniversary', ...overrides });
  return ref;
}
test('Firestore transactions allow only one claim for simultaneous scheduler runs', async () => {
  const ref = await fixture();
  const results = await Promise.all([1, 2, 3, 4].map(() => claimDueReminder(db, ref, '2026-12-10')));
  assert.equal(results.filter(Boolean).length, 1);
  assert.equal((await reminderReference(ref, '2026-12-10').get()).data().status, 'sending');
});
test('Real payment queries skip fully paid rent and exclude payments in Trash', async () => {
  const ref = await fixture();
  await ref.parent.parent.collection('payments').add({ tenantId: ref.id, month: '2026-12', amount: 5000, deleted: false });
  assert.equal(await claimDueReminder(db, ref, '2026-12-10'), null);
  const partial = await fixture();
  for (const payment of [{ amount: 1000 }, { amount: 4000, deleted: true }]) {
    await partial.parent.parent.collection('payments').add({ tenantId: partial.id, month: '2026-12', ...payment });
  }
  assert.equal((await claimDueReminder(db, partial, '2026-12-10')).amount, 4000);
});
test('Accepted and unknown deliveries never acquire another claim', async () => {
  for (const status of ['accepted', 'unknown', 'sending']) {
    const ref = await fixture();
    await reminderReference(ref, '2026-12-10').set({ status });
    assert.equal(await claimDueReminder(db, ref, '2026-12-11'), null);
  }
});
test('Deleted tenants, revoked consent and inactive service prevent claims', async () => {
  for (const override of [{ deleted: true }, { whatsappReminders: false }, { active: false }]) {
    assert.equal(await claimDueReminder(db, await fixture(override), '2026-12-10'), null);
  }
  await db.doc('system/whatsapp').set({ enabled: false });
  assert.equal(await claimDueReminder(db, await fixture(), '2026-12-10'), null);
  await db.doc('system/whatsapp').set({ enabled: true });
});
test('Only a definitive retryable provider rejection allows a later claim', async () => {
  const ref = await fixture();
  const ledger = reminderReference(ref, '2026-12-10');
  await ledger.set({ status: 'failed', retryable: true, attempts: 1 });
  assert.ok(await claimDueReminder(db, ref, '2026-12-11'));
  assert.equal((await ledger.get()).data().attempts, 2);
  await ledger.update({ status: 'failed', retryable: false });
  assert.equal(await claimDueReminder(db, ref, '2026-12-12'), null);
});
