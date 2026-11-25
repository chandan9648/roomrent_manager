'use strict';
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue, FieldPath } = require('firebase-admin/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { defineSecret, defineString } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const { claimDueReminder, reminderReference } = require('./firestore_store');
const { indiaDay, deliver, sendTemplate } = require('./reminder');

initializeApp();
const db = getFirestore();
const accessToken = defineSecret('WHATSAPP_ACCESS_TOKEN');
const phoneNumberId = defineString('WHATSAPP_PHONE_NUMBER_ID', { default: '' });
const graphVersion = defineString('WHATSAPP_GRAPH_VERSION', { default: 'v27.0' });
const templateName = defineString('WHATSAPP_TEMPLATE_NAME', { default: 'roomrent_due_reminder' });
const language = defineString('WHATSAPP_TEMPLATE_LANGUAGE', { default: 'hi' });

exports.dailyRentReminders = onSchedule({ schedule: '0 9 * * *', timeZone: 'Asia/Kolkata',
  region: 'asia-south1', maxInstances: 1, timeoutSeconds: 540, retryCount: 0, secrets: [accessToken],
}, async () => {
  if ((await db.doc('system/whatsapp').get()).data()?.enabled !== true) {
    logger.info('WhatsApp reminders are not activated.'); return;
  }
  const today = indiaDay();
  const config = { accessToken: accessToken.value(), phoneNumberId: phoneNumberId.value(),
    graphVersion: graphVersion.value(), templateName: templateName.value(), language: language.value() };
  const counts = { accepted: 0, skipped: 0, failed: 0, unknown: 0 };
  const started = Date.now();
  let cursor;
  while (Date.now() - started < 450000) {
    let query = db.collectionGroup('tenants').where('whatsappReminders', '==', true)
        .where('active', '==', true).orderBy(FieldPath.documentId()).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const batch = await query.get();
    if (batch.empty) break;
    for (const document of batch.docs) {
      if (!/^users\/[^/]+\/tenants\/[^/]+$/.test(document.ref.path)) continue;
      const ledger = reminderReference(document.ref, today);
      try {
        const result = await deliver({
          claim: () => claimDueReminder(db, document.ref, today),
          send: reminder => sendTemplate(reminder, config),
          finish: outcome => ledger.update({ ...outcome, updatedAt: FieldValue.serverTimestamp() }),
        });
        counts[result]++;
      } catch (_) {
        counts.failed++;
        logger.error('Reminder processing needs review.', { recordPath: ledger.path });
      }
    }
    cursor = batch.docs.at(-1);
    if (batch.size < 100) break;
  }
  logger.info('Rent reminder run completed.', counts);
});
