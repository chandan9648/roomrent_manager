# RoomRent Manager

A phone-first Flutter + Firebase starter app for landlords to manage properties, tenants, rent collection and outstanding balances.

## Included in this source package

- Email/password sign-up and sign-in using Firebase Authentication
- Owner-scoped Firestore data (`users/{uid}/...`)
- Dashboard: expected rent, collected rent, pending balance, properties, occupied tenants
- Properties list and add-property flow
- Tenant list and add-tenant flow (property assignment, rent, deposit, due day)
- Record full or partial rent payments against a selected rent month
- Payment history with method and date/month context
- Clean mobile bottom navigation and responsive bottom-sheet forms
- Firestore security rules
- Transparent app branding, Android/iOS launcher assets and animated startup splash
- Light/dark appearance with sun/moon switch and a saved preference
- Android exit confirmation, sign-out confirmation and unsaved-form protection
- Password reset, password visibility and email verification actions
- Form/service validation and immutable payment history in Firestore rules
- Delete icons with warnings for properties/rooms, tenants and payments
- Undo after deletion and Account > Trash for restoring deleted records
- Required tenant name, mobile, About and move-in date with monthly anniversary due dates
- Hindi WhatsApp reminder preview, manual WhatsApp opening and consent controls
- Configurable Firebase scheduler for automatic WhatsApp Business reminders

Automatic WhatsApp is **not activated** until Meta sender/template setup, server
credentials and Firebase deployment are complete. See
[WhatsApp setup and template](functions/README.md). A 10th-of-month move-in now
starts rent due on the 10th of the following month; existing tenant/payment
records keep their legacy calendar billing.

## Current build and checks

Native Android and iOS folders already exist. Do not regenerate them for normal
development; that can replace branding and platform configuration.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
firebase emulators:exec --only firestore,auth --project demo-roomrent-manager "node --test firebase/firestore.rules.test.mjs"
```

The rules tests use local demo accounts and require Node.js, Java and the Firebase
CLI. They cover ownership, unauthenticated access, field validation, references,
immutable payment values, deletion/restore permissions and linked history. They do
not change production data.

The Android Firebase configuration is already in `android/app/google-services.json`.
For iOS, supply the matching Firebase configuration using FlutterFire. Initialization
now lives in `lib/screens/startup_screen.dart`, so apply generated Firebase options
there when adding another platform.

Updated rules only take effect in production after publishing them to the intended
Firebase project:

```bash
firebase deploy --only firestore:rules --project YOUR_FIREBASE_PROJECT_ID
```

Review legacy records before publishing: new writes must use the validated fields.
Delete actions move records to Trash using `deleted` and a server-generated
`deletedAt` timestamp. Existing records without these fields remain visible.
Property deletion hides it from Rooms and new tenant assignments; existing tenants
and payments remain. Tenant deletion removes it from expected rent and new payment
entry; existing payments remain. Payment deletion removes that amount from
collection totals and recalculates the pending balance without reversing an actual
bank/UPI transaction. Undo and Account > Trash restore the original values. No
records are permanently deleted, and amounts/identities cannot change during
deletion or restore. Deploy the updated rules before using these actions against
Firebase; older rules will reject deletion-metadata updates.

Keep Firebase Authentication email-enumeration protection enabled;
client validation is also enforced by rules for Firestore writes. Firebase App
Check enforcement and authentication policy require separate console setup.

Release builds require your own signing key. Copy `android/key.properties.example`
to `android/key.properties`, fill in your keystore details, then run
`flutter build apk --release`. Release builds no longer fall back to the debug key.
Signing files and local secrets are excluded from Git.

Branding source and generation instructions: [assets/branding](assets/branding/README.md).

## Requirements

- Flutter stable (Dart 3.4+)
- Firebase project
- Android Studio / Android SDK or Xcode for iOS builds

## 1. Platform folders (only for a fresh source-only copy)

This ZIP contains the Flutter application source. From the project root, generate the native runner folders once:

```bash
flutter create . --platforms=android,ios
```

## 2. Install Flutter dependencies

```bash
flutter pub get
```

## 3. Connect Firebase

Install FlutterFire CLI if it is not installed:

```bash
dart pub global activate flutterfire_cli
```

From this project directory run:

```bash
flutterfire configure
```

Choose your Firebase project and Android/iOS platforms. This generates `lib/firebase_options.dart`.

Then update `lib/screens/startup_screen.dart` to initialize with generated options. Replace the existing `Firebase.initializeApp()` call with:

```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

And add:

```dart
import '../firebase_options.dart';
```

The generated file is intentionally not included because it contains project-specific configuration and must be generated for your Firebase project.

## 4. Enable Firebase services

In Firebase Console:

1. Authentication → Sign-in method → enable **Email/Password**.
2. Firestore Database → Create database.
3. Start in production mode and publish `firebase/firestore.rules`.
4. Register Android/iOS apps using the same package/bundle IDs selected in FlutterFire.

## 5. Run the app

```bash
flutter run
```

## Firestore data structure

```text
users/{uid}/
  properties/{propertyId}
    name, address, totalRooms, createdAt
  tenants/{tenantId}
    name, phone, propertyId, propertyName, roomNo,
    rent, deposit, dueDay, joinedAt, joinedOn, firstDueOn, about,
    rentSchedule, whatsappReminders, whatsappConsentAt, active, createdAt
  payments/{paymentId}
    tenantId, tenantName, propertyName, roomNo, month,
    amount, method, note, paidAt, createdAt
```

All records are nested under the signed-in owner's UID. The included rules prevent one owner from reading or modifying another owner's records.

## Important behavior / current MVP limits

- Rent due status uses each tenant's billing schedule and payments recorded for the due month. New tenants begin owing rent in the month after move-in; partial payments reduce the displayed balance.
- The current MVP supports one owner account per dataset; there is no staff/manager role system yet.
- WhatsApp reminder previews and manual opening are available in the app. The automatic scheduler is implemented but requires Meta Business onboarding, an approved template, server credentials and Firebase deployment; see `functions/README.md`. PDF receipts/reports, image uploads, payment gateway collection and recurring invoice generation remain planned extensions.
- Payments are records entered by the owner. This app does not itself verify bank/UPI transfers.
- For production, configure App Check, server-managed backups and indexes if Firestore requests them. Validate rules against any existing records before deploying. Android device backup is disabled to avoid exporting tenant data through app backups.

## Suggested next production milestones

1. Scheduled Cloud Functions to generate monthly rent dues and send push reminders.
2. FCM device-token registration and notification permission onboarding.
3. Activate the included WhatsApp scheduler, then add signed delivery/opt-out webhooks and operator monitoring.
4. PDF receipts and monthly collection reports.
5. Tenant move-in/move-out, room vacancy and rent revision history.
6. Multi-property analytics, search/filter, CSV export and optional staff roles.
