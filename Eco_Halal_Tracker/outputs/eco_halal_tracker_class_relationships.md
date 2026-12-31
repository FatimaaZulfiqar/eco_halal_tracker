# Eco-Halal Tracker - Class Relationships

This document defines how the main classes in the Eco-Halal Tracker Flutter app relate to each other.

## Relationship Table

| Class | Relationship | Related Class | Meaning |
|---|---|---|---|
| `EcoHalalTrackerApp` | uses | `AuthGate` | Starts the app and decides whether to show authentication, setup help, or the main app. |
| `EcoHalalTrackerApp` | uses | `AppTheme` | Applies the global black, green, blue, and white app theme. |
| `AppTheme` | uses | `AppColors` | Reads shared color constants used across the UI. |
| `AuthGate` | navigates to | `LoginScreen` | Shows the login page when no Firebase user is signed in. |
| `AuthGate` | navigates to | `AppShell` | Shows the main app after the user signs in. |
| `AuthGate` | navigates to | `FirebaseSetupScreen` | Shows Firebase setup guidance if Firebase is not configured correctly. |
| `LoginScreen` | uses | `AuthService` | Calls login methods for Firebase email/password authentication. |
| `SignupScreen` | uses | `AuthService` | Calls signup methods to create a Firebase user and save profile details. |
| `AuthService` | creates/returns | `AppUserProfile` | Returns the created user's profile information after signup. |
| `AuthService` | depends on | `FirebaseAuth` | Uses Firebase Authentication for login, signup, and logout. |
| `AuthService` | depends on | `FirebaseFirestore` | Saves user profile data in the Firestore `users` collection. |
| `AppShell` | contains | `DashboardScreen` | Displays the Home page as one of the bottom navigation tabs. |
| `AppShell` | contains | `DailyIntakeScreen` | Displays the Activity Input / Daily Food Log page. |
| `AppShell` | contains | `AccountScreen` | Displays the user's account and sign-out page. |
| `DashboardScreen` | navigates to | `ScannerScreen` | Opens the barcode scanner and receives the scanned barcode. |
| `DashboardScreen` | uses | `OpenFoodFactsService` | Fetches product information from the Open Food Facts API. |
| `DashboardScreen` | uses | `AnalysisService` | Sends product data for halal, health, and nutrition analysis. |
| `DashboardScreen` | displays | `ProductAnalysis` | Shows scan results, score, warnings, and ingredient checks. |
| `ScannerScreen` | depends on | `mobile_scanner` | Uses the camera scanner package to detect barcodes. |
| `OpenFoodFactsService` | creates/returns | `ProductInfo` | Converts API product data into the app's product model. |
| `ProductInfo` | has-a | `NutritionInfo` | Each product contains nutrition values such as calories, sugar, fat, and cholesterol. |
| `AnalysisService` | uses | `ProductInfo` | Reads product ingredients and nutrition facts before producing results. |
| `AnalysisService` | uses | `UserHealthRequirements` | Applies diabetic, obesity, and cholesterol preferences during analysis. |
| `AnalysisService` | creates/returns | `ProductAnalysis` | Produces the final scan report shown on the dashboard. |
| `ProductAnalysis` | has-a | `ProductInfo` | Each analysis belongs to one scanned product. |
| `ProductAnalysis` | has-many | `IngredientResult` | Stores the halal status of multiple ingredients. |
| `ProductAnalysis` | has-many | `HealthMessage` | Stores multiple health warnings or suggestions. |
| `IngredientResult` | uses enum | `HalalStatus` | Uses halal status values such as halal, doubtful, haram, or unknown. |
| `HealthMessage` | uses enum | `HealthRisk` | Uses health risk levels such as low, medium, or high. |
| `DailyIntakeScreen` | creates/contains | `DailyEntry` | Stores each logged food or activity entry on the daily intake page. |
| `DailyIntakeScreen` | uses | `DailyTotals` | Calculates daily calories, sugar, cholesterol, fat, and activity totals. |
| `DailyTotals` | aggregates | `DailyEntry` | Adds values from all daily entries to create summary totals. |
| `AccountScreen` | uses | `User` | Displays the signed-in Firebase user's name and email. |
| `AccountScreen` | uses | `AuthService` | Calls sign-out when the user logs out. |

## Relationship Types

- **uses**: One class calls another class or reads its values.
- **contains**: One screen or shell includes another screen inside it.
- **navigates to**: One screen opens another screen.
- **creates/returns**: A class builds and returns another object.
- **has-a**: One model owns another model as a field.
- **has-many**: One model owns a list of related objects.
- **depends on**: A class relies on Firebase, an API, or another external package.
- **aggregates**: A class calculates totals from multiple objects.

## Simple Explanation

The app starts from `EcoHalalTrackerApp`, which applies `AppTheme` and sends the user to `AuthGate`. `AuthGate` checks Firebase login status. If the user is not logged in, it shows `LoginScreen` or `SignupScreen`; both screens use `AuthService`.

After login, the user enters `AppShell`, which contains three main pages: `DashboardScreen`, `DailyIntakeScreen`, and `AccountScreen`.

The scanning flow starts from `DashboardScreen`. It opens `ScannerScreen`, receives a barcode, asks `OpenFoodFactsService` for product data, then sends that product to `AnalysisService`. `AnalysisService` creates a `ProductAnalysis` object containing ingredient results, health messages, halal status, and nutrition guidance.

The daily activity flow is handled by `DailyIntakeScreen`. It creates multiple `DailyEntry` records and uses `DailyTotals` to summarize calories, sugar, fat, cholesterol, and activity duration.

The account flow is handled by `AccountScreen`, which reads the current Firebase user and uses `AuthService` for signing out.
