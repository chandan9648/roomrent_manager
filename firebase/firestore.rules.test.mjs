import assert from 'node:assert/strict';
import { before, test } from 'node:test';

// Uses only local emulators and Node's built-in fetch/test APIs.
const project = process.env.GCLOUD_PROJECT;
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST;
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST;
assert.ok(project?.startsWith('demo-'), 'Run with a demo Firebase project.');
assert.ok(firestoreHost && authHost, 'Run using firebase emulators:exec.');
assert.match(firestoreHost, /^(127\.0\.0\.1|localhost):\d+$/);
assert.match(authHost, /^(127\.0\.0\.1|localhost):\d+$/);
const database = `projects/${project}/databases/(default)`;
const endpoint = `http://${firestoreHost}/v1/${database}/documents`;
let owner, outsider;
let nextId = 0;

async function account(email) {
  const response = await fetch(`http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key`, {
    method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ email, password: 'Demo-test-password-123', returnSecureToken: true }),
  });
  assert.equal(response.status, 200, await response.clone().text());
  return response.json();
}
function fields(data) {
  return Object.fromEntries(Object.entries(data).map(([key, value]) => [key,
    typeof value === 'boolean' ? { booleanValue: value }
      : typeof value === 'number' ? (Number.isInteger(value) ? { integerValue: String(value) } : { doubleValue: value })
        : value instanceof Date ? { timestampValue: value.toISOString() } : { stringValue: value },
  ]));
}
function auth(user) { return user ? { authorization: `Bearer ${user.idToken}` } : {}; }
function path(collection, id, uid = owner.localId) { return `users/${uid}/${collection}/${id}`; }
async function write(recordPath, data, { user = owner, update = false, transforms = ['createdAt'] } = {}) {
  const response = await fetch(`${endpoint}:commit`, {
    method: 'POST', headers: { ...auth(user), 'content-type': 'application/json' },
    body: JSON.stringify({ writes: [{
      update: { name: `${database}/documents/${recordPath}`, fields: fields(data) },
      ...(update ? { updateMask: { fieldPaths: Object.keys(data) }, currentDocument: { exists: true } }
        : { currentDocument: { exists: false } }),
      ...(transforms.length ? { updateTransforms: transforms.map(fieldPath => ({ fieldPath, setToServerValue: 'REQUEST_TIME' })) } : {}),
    }] }),
  });
  return response;
}
async function allowed(response) { assert.equal(response.status, 200, await response.text()); }
async function denied(response) { assert.equal(response.status, 403, await response.text()); }
const property = () => ({ name: 'Demo house', address: 'Main Road', totalRooms: 5 });
const tenant = () => ({ name: 'Tenant', phone: '+91 98765 43210', propertyId: 'p1',
  propertyName: 'Demo house', roomNo: '101', rent: 5000, deposit: 0, dueDay: 1,
  joinedAt: new Date('2026-01-01T00:00:00Z'), active: true });
const payment = () => ({ tenantId: 't1', tenantName: 'Tenant', propertyName: 'Demo house',
  roomNo: '101', month: '2026-11', amount: 2500, method: 'UPI', note: '' });

before(async () => {
  const suffix = Date.now();
  owner = await account(`owner-${suffix}@example.test`);
  outsider = await account(`outsider-${suffix}@example.test`);
  await allowed(await write(path('properties', 'p1'), property()));
  await allowed(await write(path('tenants', 't1'), tenant()));
  await allowed(await write(path('payments', 'pay1'), payment(), { transforms: ['createdAt', 'paidAt'] }));
});

test('Owners can read their own records', async () => {
  for (const [collection, id] of [['properties', 'p1'], ['tenants', 't1'], ['payments', 'pay1']]) {
    await allowed(await fetch(`${endpoint}/${path(collection, id)}`, { headers: auth(owner) }));
  }
});
test('Unauthenticated and other-owner reads, lists and writes are denied', async () => {
  for (const user of [null, outsider]) {
    for (const [collection, id] of [['properties', 'p1'], ['tenants', 't1'], ['payments', 'pay1']]) {
      await denied(await fetch(`${endpoint}/${path(collection, id)}`, { headers: auth(user) }));
      await denied(await fetch(`${endpoint}/users/${owner.localId}/${collection}`, { headers: auth(user) }));
    }
    await denied(await write(path('properties', `foreign-${++nextId}`), property(), { user }));
  }
});
for (const [label, changes] of [
  ['zero rooms', { totalRooms: 0 }], ['negative rooms', { totalRooms: -1 }],
  ['fractional rooms', { totalRooms: 1.5 }], ['too many rooms', { totalRooms: 10001 }],
  ['blank names', { name: '   ' }], ['long addresses', { address: 'x'.repeat(501) }],
  ['unexpected fields', { admin: true }],
]) {
  test(`Properties reject ${label}`, async () => denied(await write(path('properties', `bad-${++nextId}`), { ...property(), ...changes })));
}
test('Clients cannot forge creation timestamps', async () => denied(await write(path('properties', 'fake-time'),
    { ...property(), createdAt: new Date('2026-01-01T00:00:00Z') }, { transforms: [] })));
for (const [label, changes] of [
  ['negative rent', { rent: -10 }], ['zero rent', { rent: 0 }],
  ['negative deposits', { deposit: -1 }], ['invalid due dates', { dueDay: 29 }],
  ['malformed phones', { phone: '123----' }], ['invalid property references', { propertyId: 'missing' }],
  ['spoofed property names', { propertyName: 'Someone else house' }],
]) {
  test(`Tenants reject ${label}`, async () => denied(await write(path('tenants', `bad-${++nextId}`), { ...tenant(), ...changes })));
}
for (const [label, changes] of [
  ['zero amounts', { amount: 0 }], ['negative amounts', { amount: -1 }],
  ['fractional amounts', { amount: 1.5 }], ['excessive amounts', { amount: 100000001 }],
  ['invalid months', { month: '2026-13' }], ['invalid methods', { method: 'unverified' }],
  ['missing tenants', { tenantId: 'missing' }], ['spoofed names', { tenantName: 'Another tenant' }],
  ['spoofed rooms', { roomNo: '999' }], ['oversized notes', { note: 'x'.repeat(1001) }],
]) {
  test(`Payments reject ${label}`, async () => denied(await write(path('payments', `bad-${++nextId}`),
      { ...payment(), ...changes }, { transforms: ['createdAt', 'paidAt'] })));
}
test('Payment history cannot be edited or deleted', async () => {
  await denied(await write(path('payments', 'pay1'), { amount: 1 }, { update: true, transforms: [] }));
  await denied(await fetch(`${endpoint}/${path('payments', 'pay1')}`, { method: 'DELETE', headers: auth(owner) }));
});
test('Tenant identity and property references cannot be rewritten', async () => {
  for (const changes of [{ name: 'New identity' }, { propertyId: 'missing' }, { joinedAt: new Date('2025-01-01') }]) {
    await denied(await write(path('tenants', 't1'), changes, { update: true, transforms: [] }));
  }
});
test('Properties and tenants cannot be hard-deleted', async () => {
  for (const [collection, id] of [['properties', 'p1'], ['tenants', 't1']]) {
    await denied(await fetch(`${endpoint}/${path(collection, id)}`, { method: 'DELETE', headers: auth(owner) }));
  }
});
test('Unknown collections default to deny', async () => denied(await write(path('admins', 'p1'), { admin: true })));
test('Owners can update allowed fields and archive a tenant without deleting history', async () => {
  await allowed(await write(path('properties', 'p1'), { address: 'Updated address' }, { update: true, transforms: [] }));
  await allowed(await write(path('tenants', 't1'), { phone: '9876543210', active: false }, { update: true, transforms: [] }));
  await denied(await write(path('payments', 'archived'), payment(), { transforms: ['createdAt', 'paidAt'] }));
  await allowed(await fetch(`${endpoint}/${path('payments', 'pay1')}`, { headers: auth(owner) }));
});
