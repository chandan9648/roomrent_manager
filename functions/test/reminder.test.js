'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { firstDue, dueInMonth, indiaDay, eligible, templatePayload, sendTemplate, DeliveryError, deliver } = require('../src/reminder');

const tenant = overrides => ({ name: 'Amit', propertyName: 'Green House', roomNo: '101',
  about: 'Teacher', phone: '+919876543210', rent: 5000, active: true, deleted: false,
  whatsappReminders: true, whatsappConsentAt: new Date('2026-11-01'),
  joinedOn: '2026-11-10', firstDueOn: '2026-12-10', rentSchedule: 'anniversary', ...overrides });
const config = { accessToken: 'test-token', phoneNumberId: '123456', graphVersion: 'v27.0',
  templateName: 'roomrent_due_reminder', language: 'hi' };

test('Move-in on the tenth starts reminders on the tenth of the next month', () => {
  assert.equal(firstDue('2026-11-10'), '2026-12-10');
  assert.equal(eligible(tenant(), [], '2026-11-10'), null);
  assert.equal(eligible(tenant(), [], '2026-12-09'), null);
  assert.equal(eligible(tenant(), [], '2026-12-10').amount, 5000);
  assert.equal(eligible(tenant(), [], '2027-01-10').dueOn, '2027-01-10');
});
test('Month ends, leap years and year rollover preserve the original day', () => {
  assert.equal(firstDue('2026-01-31'), '2026-02-28');
  assert.equal(firstDue('2028-01-31'), '2028-02-29');
  assert.equal(dueInMonth('2026-01-31', '2026-03'), '2026-03-31');
  assert.equal(firstDue('2026-12-31'), '2027-01-31');
  assert.equal(firstDue('2026-02-31'), null);
});
test('Indian date is used at UTC midnight boundaries', () => {
  assert.equal(indiaDay(new Date('2026-12-09T19:00:00Z')), '2026-12-10');
});
test('Paid tenants are skipped, partial payments reduce the reminder and deleted payments do not count', () => {
  assert.equal(eligible(tenant(), [{ month: '2026-12', amount: 5000 }], '2026-12-10'), null);
  assert.equal(eligible(tenant(), [{ month: '2026-12', amount: 1200 }, { month: '2026-11', amount: 5000 },
    { month: '2026-12', amount: 3800, deleted: true }], '2026-12-10').amount, 3800);
});
test('Deleted, inactive, unconsented and malformed tenants cannot receive automatic messages', () => {
  for (const overrides of [{ deleted: true }, { active: false }, { whatsappReminders: false },
    { whatsappConsentAt: null }, { phone: '9876543210' }, { rent: -5 }, { about: '' },
    { firstDueOn: '2026-11-10' }, { joinedOn: 'bad' }, { rentSchedule: 'calendar' }]) {
    assert.equal(eligible(tenant(overrides), [], '2026-12-10'), null);
  }
});
test('Overdue catch-up is eligible and the template contains only the relevant rent details', () => {
  const reminder = eligible(tenant(), [], '2026-12-11');
  const payload = templatePayload(reminder, config);
  assert.equal(payload.to, '919876543210');
  assert.deepEqual(payload.template.components[0].parameters.map(p => p.text),
      ['Amit', 'Green House', '101', '10/12/2026', '5,000', 'Dec 2026']);
  assert.ok(!JSON.stringify(payload).includes('Teacher'));
});
test('Meta adapter sends an approved template with a server-held bearer token', async () => {
  const id = await sendTemplate(eligible(tenant(), [], '2026-12-10'), config, async (url, options) => {
    assert.equal(url, 'https://graph.facebook.com/v27.0/123456/messages');
    assert.equal(options.headers.authorization, 'Bearer test-token');
    assert.equal(JSON.parse(options.body).type, 'template');
    return { ok: true, json: async () => ({ messages: [{ id: 'wamid.test' }] }) };
  });
  assert.equal(id, 'wamid.test');
});
test('Timeouts and ambiguous provider failures are not retried automatically', async () => {
  const reminder = eligible(tenant(), [], '2026-12-10');
  await assert.rejects(sendTemplate(reminder, config, async () => { throw new Error('timeout'); }), e => e.uncertain === true);
  await assert.rejects(sendTemplate(reminder, config, async () => ({ ok: false, status: 500,
    json: async () => ({ error: { code: 131000 } }) })), e => e.uncertain === true && !e.retryable);
  await assert.rejects(sendTemplate(reminder, config, async () => ({ ok: false, status: 429,
    json: async () => ({ error: { code: 130429 } }) })), e => e.retryable === true && !e.uncertain);
});
test('Concurrent scheduler invocations share a claim and send once', async () => {
  let claimed = false, sends = 0;
  const outcomes = [];
  const task = () => deliver({ claim: async () => {
    if (claimed) return null;
    claimed = true; return eligible(tenant(), [], '2026-12-10');
  }, send: async () => { sends++; return 'wamid.test'; }, finish: async outcome => outcomes.push(outcome) });
  const results = await Promise.all([task(), task(), task()]);
  assert.equal(sends, 1);
  assert.equal(results.filter(result => result === 'accepted').length, 1);
  assert.equal(outcomes[0].status, 'accepted');
});
test('Unknown delivery is recorded separately from accepted delivery', async () => {
  let result;
  const status = await deliver({ claim: async () => eligible(tenant(), [], '2026-12-10'),
    send: async () => { throw new DeliveryError('delivery_unknown', { uncertain: true }); },
    finish: async outcome => { result = outcome; } });
  assert.equal(status, 'unknown'); assert.equal(result.retryable, false);
});
test('A failed ledger write never triggers a second provider send', async () => {
  let sends = 0;
  await assert.rejects(deliver({ claim: async () => eligible(tenant(), [], '2026-12-10'),
    send: async () => { sends++; return 'wamid.test'; }, finish: async () => { throw new Error('db unavailable'); } }));
  assert.equal(sends, 1);
});
