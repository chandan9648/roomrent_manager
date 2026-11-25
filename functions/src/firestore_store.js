'use strict';
const { FieldValue } = require('firebase-admin/firestore');
const { eligible } = require('./reminder');

function reminderReference(tenantRef, today) {
  return tenantRef.parent.parent.collection('reminders').doc(`${tenantRef.id}_${today.slice(0, 7)}`);
}
async function claimDueReminder(db, tenantRef, today) {
  if (!/^users\/[^/]+\/tenants\/[^/]+$/.test(tenantRef.path)) return null;
  const owner = tenantRef.parent.parent;
  const ledger = reminderReference(tenantRef, today);
  return db.runTransaction(async transaction => {
    const [tenant, prior, status, payments] = await Promise.all([
      transaction.get(tenantRef), transaction.get(ledger), transaction.get(db.doc('system/whatsapp')),
      transaction.get(owner.collection('payments').where('tenantId', '==', tenantRef.id).where('month', '==', today.slice(0, 7))),
    ]);
    if (!tenant.exists || status.data()?.enabled !== true) return null;
    const state = prior.data();
    if (state && (['sending', 'accepted', 'unknown'].includes(state.status) ||
        (state.status === 'failed' && state.retryable !== true))) return null;
    const reminder = eligible(tenant.data(), payments.docs.map(d => d.data()), today);
    if (!reminder) return null;
    transaction.set(ledger, { tenantId: tenantRef.id, month: reminder.month, dueOn: reminder.dueOn,
      amount: reminder.amount, status: 'sending', startedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(), retryable: false, attempts: (state?.attempts || 0) + 1 });
    return reminder;
  });
}
module.exports = { claimDueReminder, reminderReference };
