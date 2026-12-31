# Eco Halal Tracker

Eco Halal Tracker is a Flutter application for product scanning, ingredient-level halal assessment, nutrition-aware recommendations, consumption tracking, and eco-impact reporting.

## Features

- Firebase email and password authentication
- User health and dietary preferences
- Camera and manual barcode scanning
- Open Food Facts product and nutrition lookup
- Halal, Haram, Mushbooh, and Unknown ingredient classification
- Ingredient explanations and halal confidence scoring
- Personalized lower-sugar, lower-saturated-fat, and lower-energy alternatives
- Portion-based daily consumption history
- Seven-day and 30-day consumption reports
- Health, halal, and eco statistics
- Ingredient-level carbon-footprint estimates
- Admin dashboard with usage statistics, profile management, and app settings
- Configurable dashboard announcements and suggestions

## Technology

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- Open Food Facts API
- Mobile Scanner

## Project setup

Install Flutter and verify the development environment:

```powershell
flutter doctor
flutter pub get
```

Run the application in Chrome:

```powershell
flutter run -d chrome
```

Run it on a connected Android device:

```powershell
flutter run
```

## Firebase

The project is configured for the `eco-halal-tracker` Firebase project. Email and password authentication and Cloud Firestore must be enabled in Firebase Console.

Deploy the included Firestore security rules with:

```powershell
firebase deploy --only firestore:rules --project eco-halal-tracker
```

The rules limit regular users to their own profile and consumption data and
reserve management and system analytics for registered administrators.

### Create the first administrator

1. Register the intended account in the app. In Firebase Console, open
   Authentication and copy that account's UID.
2. In Cloud Firestore, create the document `admins/<UID>` with a boolean field
   `enabled` set to `true`. The document's existence grants admin access.
   Delete the document to revoke access.
3. Sign in with that account and open **Account → Admin dashboard**. The other
   app features remain available from the regular navigation.

Admins can edit profile display names. Removing a profile clears its details
and blocks access to user data. Firebase Authentication credentials and
historical records are retained. Keep admin membership managed through
Firebase Console.

The overview reports active Firestore profiles and their saved consumption
entries. Average footprint is measured per logged portion. Halal compliance
is the share classified as Halal among Halal, Haram, and Mushbooh entries.

## Verification

Run static analysis and automated tests before release:

```powershell
flutter analyze
flutter test
```

Build the Android application with:

```powershell
flutter build apk
```

## Test product

Barcode `3017620422003` can be used to verify the scan-analysis workflow.
