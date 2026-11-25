'use strict';

function parseDay(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return null;
  const date = new Date(`${value}T00:00:00Z`);
  return Number.isFinite(date.getTime()) && date.toISOString().slice(0, 10) === value ? date : null;
}
function dayKey(date) { return date.toISOString().slice(0, 10); }
function indiaDay(now = new Date()) {
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Kolkata', year: 'numeric', month: '2-digit', day: '2-digit' }).format(now);
}
function dueInMonth(joined, month) {
  const date = parseDay(joined);
  if (!date || !/^\d{4}-(0[1-9]|1[0-2])$/.test(month)) return null;
  const [year, number] = month.split('-').map(Number);
  return dayKey(new Date(Date.UTC(year, number - 1, Math.min(date.getUTCDate(), new Date(Date.UTC(year, number, 0)).getUTCDate()))));
}
function firstDue(joined) {
  const date = parseDay(joined);
  if (!date) return null;
  return dueInMonth(joined, dayKey(new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth() + 1, 1))).slice(0, 7));
}
function eligible(tenant, payments, today) {
  if (!parseDay(today) || tenant.deleted === true || tenant.active !== true ||
      tenant.whatsappReminders !== true || !tenant.whatsappConsentAt ||
      tenant.rentSchedule !== 'anniversary' || !/^\+[1-9]\d{6,14}$/.test(tenant.phone ?? '') ||
      !Number.isSafeInteger(tenant.rent) || tenant.rent <= 0 || tenant.rent > 100000000 ||
      typeof tenant.about !== 'string' || !tenant.about.trim() ||
      firstDue(tenant.joinedOn) !== tenant.firstDueOn) return null;
  const month = today.slice(0, 7);
  const dueOn = dueInMonth(tenant.joinedOn, month);
  if (!dueOn || dueOn < tenant.firstDueOn || dueOn > today) return null;
  const paid = payments.filter(p => p.deleted !== true && p.month === month && Number.isSafeInteger(p.amount) && p.amount > 0)
      .reduce((sum, payment) => sum + payment.amount, 0);
  const amount = Math.max(0, tenant.rent - paid);
  return amount > 0 ? { month, dueOn, amount, to: tenant.phone.substring(1),
    name: tenant.name, propertyName: tenant.propertyName, roomNo: tenant.roomNo } : null;
}
function templatePayload(reminder, { templateName, language }) {
  const date = parseDay(reminder.dueOn);
  const dueLabel = `${String(date.getUTCDate()).padStart(2, '0')}/${String(date.getUTCMonth() + 1).padStart(2, '0')}/${date.getUTCFullYear()}`;
  const month = new Intl.DateTimeFormat('en', { month: 'short', year: 'numeric', timeZone: 'UTC' }).format(date);
  const amount = new Intl.NumberFormat('en-IN', { maximumFractionDigits: 0 }).format(reminder.amount);
  return { messaging_product: 'whatsapp', to: reminder.to, type: 'template',
    template: { name: templateName, language: { code: language }, components: [{ type: 'body',
      parameters: [reminder.name, reminder.propertyName, reminder.roomNo, dueLabel, amount, month]
          .map(text => ({ type: 'text', text: String(text).replace(/[\r\n\t]+/g, ' ').trim() })),
    }] } };
}
class DeliveryError extends Error {
  constructor(code, { uncertain = false, retryable = false } = {}) {
    super(code); this.code = code; this.uncertain = uncertain; this.retryable = retryable;
  }
}
async function sendTemplate(reminder, config, fetchImpl = fetch) {
  if (!/^\d+$/.test(config.phoneNumberId ?? '') || !/^v\d+\.\d+$/.test(config.graphVersion ?? '') || !config.accessToken ||
      !/^[a-z0-9_]+$/.test(config.templateName ?? '') || !/^[a-z]{2}(?:_[A-Z]{2})?$/.test(config.language ?? '')) {
    throw new DeliveryError('configuration_invalid');
  }
  let response;
  try {
    response = await fetchImpl(`https://graph.facebook.com/${config.graphVersion}/${config.phoneNumberId}/messages`, {
      method: 'POST', headers: { authorization: `Bearer ${config.accessToken}`, 'content-type': 'application/json' },
      body: JSON.stringify(templatePayload(reminder, config)), signal: AbortSignal.timeout(15000),
    });
  } catch (_) { throw new DeliveryError('delivery_unknown', { uncertain: true }); }
  let body;
  try { body = await response.json(); } catch (_) { throw new DeliveryError('delivery_unknown', { uncertain: true }); }
  if (!response.ok) {
    // Do not retry ambiguous server errors: the provider might have accepted the message.
    throw new DeliveryError(`provider_${Number(body?.error?.code) || response.status}`,
        { uncertain: response.status >= 500, retryable: response.status === 429 });
  }
  if (typeof body?.messages?.[0]?.id !== 'string') throw new DeliveryError('delivery_unknown', { uncertain: true });
  return body.messages[0].id;
}
async function deliver({ claim, finish, send }) {
  const reminder = await claim();
  if (!reminder) return 'skipped';
  let messageId;
  try { messageId = await send(reminder); }
  catch (error) {
    await finish({ status: error.uncertain ? 'unknown' : 'failed', errorCode: error.code || 'send_failed', retryable: error.retryable === true });
    return error.uncertain ? 'unknown' : 'failed';
  }
  // If this write fails, the sending lock remains and prevents a duplicate send.
  await finish({ status: 'accepted', providerMessageId: messageId, retryable: false });
  return 'accepted';
}
module.exports = { parseDay, dayKey, indiaDay, dueInMonth, firstDue, eligible, templatePayload, sendTemplate, DeliveryError, deliver };
