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

## Requirements

- Flutter stable (Dart 3.4+)
- Firebase project
- Android Studio / Android SDK or Xcode for iOS builds

## 1. Generate Android/iOS platform folders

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

Then update `lib/main.dart` to initialize with generated options. Replace the existing `Firebase.initializeApp()` call with:

```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

And add:

```dart
import 'firebase_options.dart';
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
    rent, deposit, dueDay, joinedAt, active, createdAt
  payments/{paymentId}
    tenantId, tenantName, propertyName, roomNo, month,
    amount, method, note, paidAt, createdAt
```

All records are nested under the signed-in owner's UID. The included rules prevent one owner from reading or modifying another owner's records.

## Important behavior / current MVP limits

- Rent due status is calculated from the current calendar month and recorded payments. Partial payments reduce the displayed balance.
- The current MVP supports one owner account per dataset; there is no staff/manager role system yet.
- Rent reminders, automatic WhatsApp delivery, PDF receipts/reports, image uploads, payment gateway collection and recurring invoice generation are planned extensions, not active integrations in this starter build. A WhatsApp reminder action must use a verified WhatsApp Business provider/API for automated delivery; a normal app cannot silently send WhatsApp messages.
- Payments are records entered by the owner. This app does not itself verify bank/UPI transfers.
- For production, add validation, backups, App Check, indexes if Firestore requests them, and test security rules before onboarding real tenants.

## Suggested next production milestones

1. Scheduled Cloud Functions to generate monthly rent dues and send push reminders.
2. FCM device-token registration and notification permission onboarding.
3. WhatsApp Business API template messages with tenant consent.
4. PDF receipts and monthly collection reports.
5. Tenant move-in/move-out, room vacancy and rent revision history.
6. Multi-property analytics, search/filter, CSV export and optional staff roles.
