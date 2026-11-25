# Monthly WhatsApp rent reminders

The implementation is ready for configuration. No live automatic messages are
enabled by default. The app also provides a Hindi message preview and an explicit
**Open in WhatsApp** button, which requires the owner to tap Send in WhatsApp.

## Billing dates

New tenants require name, normalized mobile number, About, and a selected move-in
date. For a 10 November move-in, the first due date is 10 December, followed by
10 January. A 31 January move-in is due on the last day of February and then
31 March. Dates use the original day, not the previously clamped date.

Payment `month` identifies the month in which that rent is due. Move-in month is
not charged by this new schedule. Legacy tenants retain their existing calendar
billing and are not silently enrolled into automated reminders. Historical
payments are not rewritten. To onboard legacy tenants to the new schedule, review
their agreement and existing payments before a separate migration.

The daily scheduler runs at **9:00 AM Asia/Kolkata**. It checks consent, active
status, Trash status and the remaining amount for the due month. Fully paid rent
is skipped; partial payments reduce the requested amount. Deleted payments do not
count. This implementation follows the app's monthly balance model; it does not
sum unpaid balances from previous months into a later month's reminder.

## Activate with Meta WhatsApp Business Cloud API

1. Set up a Meta business account, WhatsApp Business Account and registered sender
   number. Obtain a server-side system-user access token with WhatsApp messaging
   permission. Keep it out of the Flutter app and Git.
2. Submit the utility template below in WhatsApp Manager as
   `roomrent_due_reminder`, language `hi`, and wait for approval. Template
   approval and sender onboarding are controlled by Meta.
3. Ensure the Firebase project has the Blaze plan, Cloud Scheduler enabled and
   permissions to deploy Cloud Functions. Use Node.js 22 for this backend.
4. Install dependencies and store the token securely:

   ```bash
   npm ci --prefix functions
   firebase functions:secrets:set WHATSAPP_ACCESS_TOKEN --project YOUR_PROJECT_ID
   ```

5. Copy `functions/.env.example` to `functions/.env.YOUR_PROJECT_ID` and fill in
   the phone-number ID and approved template parameters. Do not add the token
   there. Environment files are ignored by Git.
6. Deploy rules, indexes and the scheduler:

   ```bash
   firebase deploy --only firestore,functions:rent-reminders --project YOUR_PROJECT_ID
   ```

7. After the sender and template are ready, create `system/whatsapp` in the
   Firestore console with `enabled: true`. Clients cannot write this document.
   Both the app's service-status label and the scheduler read this switch.
   Set it to `false` to stop automatic sends.
8. Obtain tenant permission, then enable monthly reminders during add-tenant or
   through the tenant's chat/reminder button. Verify with your own opted-in test
   number before onboarding tenants. This repository's tests never send messages.

Relevant official documentation: [Meta Cloud API](https://developers.facebook.com/documentation/business-messaging/whatsapp/overview/),
[WhatsApp Business Messaging Policy](https://whatsappbusiness.com/policy/),
[Firebase scheduled functions](https://firebase.google.com/docs/functions/schedule-functions),
[Firebase Secret Manager configuration](https://firebase.google.com/docs/functions/config-env).

## Hindi utility template

Use these six numbered body variables in this exact order: tenant name,
property name, room number, due date (`dd/MM/yyyy`), outstanding amount without
the rupee symbol, and rent due month (`Dec 2026`). About is never sent to Meta.

```text
नमस्ते {{1}} जी,

{{2}} में आपके कमरे (नंबर {{3}}) का किराया {{4}} को देय है।
बाकी राशि: ₹{{5}} ({{6}})।

कृपया किराया जमा कर दें। यदि भुगतान कर दिया है, तो उसकी रसीद मकान मालिक को भेज दें।

धन्यवाद,
RoomRent Manager
रिमाइंडर बंद कराने के लिए मकान मालिक से संपर्क करें।
```

## Duplicate prevention and delivery status

Each tenant/due month has one ledger document at
`users/{ownerId}/reminders/{tenantId}_{YYYY-MM}`. A Firestore transaction reads
the latest tenant, payments, service switch and ledger before claiming the send.
Only the backend writes reminder ledger records. Owners can read their own.

`accepted` means Meta accepted the API request, not that the tenant received or
read the message. Delivery receipts via signed Meta webhooks are a separate
extension and are not currently implemented.

`sending` and `unknown` records are never retried automatically. If a network
timeout or process crash makes delivery ambiguous, check provider logs before
resetting the ledger; automatically retrying could send a duplicate. A definite
HTTP 429 rejection may be retried by the next daily run. Other errors remain
failed for operator review. An unpaid due date can be caught up later in the
same month after a scheduler outage; no repeated message is sent once accepted.

Payments or consent can change immediately after a transaction and before the
provider call; no database transaction can atomically commit a third-party send.
The snapshot used for a send is recorded in the ledger. Large datasets should
move to a paginated task queue before exceeding the daily function time budget.

## Validate locally

```bash
npm test --prefix functions
flutter test
firebase emulators:exec --only firestore,auth --project demo-roomrent-manager "node --test firebase/firestore.rules.test.mjs functions/test/firestore_store.integration.mjs"
```

Tests cover month ends/leap years, partial/full/deleted payments, opt-in and
opt-out, real transaction contention, duplicate invocations, uncertain provider
responses, compulsory tenant fields and server-only reminder metadata.
