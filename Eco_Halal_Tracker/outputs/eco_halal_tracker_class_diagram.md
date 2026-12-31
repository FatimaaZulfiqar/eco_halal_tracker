# Eco-Halal Tracker Class Diagram

```mermaid
classDiagram
direction TB

class EcoHalalTrackerApp {
  +bool firebaseReady
  +Object firebaseError
  +build(context)
}

class AuthGate {
  +bool firebaseReady
  +Object firebaseError
  +build(context)
}

class FirebaseSetupScreen {
  +Object error
  +VoidCallback onPreviewPressed
  +build(context)
}

class LoginScreen {
  +build(context)
}

class SignupScreen {
  +build(context)
}

class AppShell {
  +User user
  +build(context)
}

class DashboardScreen {
  +User user
  +build(context)
  -analyzeBarcode()
  -scanWithCamera()
}

class ScannerScreen {
  +build(context)
  -onDetect(barcode)
}

class DailyIntakeScreen {
  +build(context)
  -saveEntry()
}

class AccountScreen {
  +User user
  +build(context)
}

class AuthService {
  -FirebaseAuth auth
  -FirebaseFirestore firestore
  +authStateChanges
  +signUp(name, email, password)
  +signIn(email, password)
  +signOut()
}

class AppUserProfile {
  +String uid
  +String name
  +String email
  +bool profileStored
}

class OpenFoodFactsService {
  +fetchProduct(barcode) ProductInfo
}

class AnalysisService {
  +analyze(product, requirements) ProductAnalysis
  -classifyIngredient(ingredient)
  -estimateCarbon(ingredients)
  -healthMessages(nutrition, requirements)
}

class UserHealthRequirements {
  +bool diabeticFriendly
  +bool obesityFriendly
  +bool cholesterolFriendly
}

class ProductInfo {
  +String barcode
  +String name
  +String brand
  +String ingredientsText
  +String imageUrl
  +NutritionInfo nutrition
}

class NutritionInfo {
  +double energyKcal
  +double sugars
  +double carbohydrates
  +double fat
  +double saturatedFat
  +double salt
}

class ProductAnalysis {
  +ProductInfo product
  +HalalStatus halalStatus
  +int halalConfidence
  +List ingredients
  +int healthScore
  +int ecoScore
  +double estimatedCarbon
  +List messages
  +overallScore
}

class IngredientResult {
  +String name
  +HalalStatus status
  +String reason
}

class HealthMessage {
  +String title
  +String message
  +HealthRisk risk
}

class DailyEntry {
  +String foodName
  +String mealType
  +String halalStatus
  +double calories
  +double carbs
  +double sugar
  +double fat
  +double saturatedFat
  +double cholesterol
  +double sodium
  +double protein
  +double fiber
  +String activity
  +double durationMinutes
  +String notes
  +DateTime createdAt
}

class DailyTotals {
  +double calories
  +double sugar
  +double cholesterol
  +double fat
  +double duration
  +fromEntries(entries)
}

class HalalStatus {
  <<enumeration>>
  halal
  haram
  mushbooh
  unknown
}

class HealthRisk {
  <<enumeration>>
  safe
  caution
  warning
}

class AppTheme {
  +light() ThemeData
}

class AppColors {
  +black
  +green
  +blue
  +white
}

EcoHalalTrackerApp --> AuthGate
AuthGate --> LoginScreen
AuthGate --> AppShell
AuthGate --> FirebaseSetupScreen
LoginScreen --> AuthService
SignupScreen --> AuthService
AuthService --> AppUserProfile
AuthService --> FirebaseAuth
AuthService --> FirebaseFirestore

AppShell --> DashboardScreen
AppShell --> DailyIntakeScreen
AppShell --> AccountScreen

DashboardScreen --> ScannerScreen
DashboardScreen --> OpenFoodFactsService
DashboardScreen --> AnalysisService
DashboardScreen --> ProductAnalysis

OpenFoodFactsService --> ProductInfo
ProductInfo --> NutritionInfo
AnalysisService --> ProductAnalysis
AnalysisService --> UserHealthRequirements
ProductAnalysis --> ProductInfo
ProductAnalysis --> IngredientResult
ProductAnalysis --> HealthMessage
IngredientResult --> HalalStatus
HealthMessage --> HealthRisk

DailyIntakeScreen --> DailyEntry
DailyIntakeScreen --> DailyTotals
DailyTotals --> DailyEntry

EcoHalalTrackerApp --> AppTheme
AppTheme --> AppColors
```

## Notes

- The app uses an object-oriented structure with separate classes for screens, services, models, theme, and Firebase authentication.
- `AuthService` handles Firebase Authentication and Firestore user profile storage.
- `OpenFoodFactsService` fetches product data from the Open Food Facts API.
- `AnalysisService` performs rule-based halal, health, and eco analysis.
- `DailyIntakeScreen` represents the Activity Input Module for daily food and lifestyle logging.
- Private UI helper widgets such as `_ScoreCard`, `_Panel`, `_LogForm`, and `_EntryHistory` are not all expanded in the diagram to keep it readable.

## Class Relationships

| Class | Relationship | Related Class | Meaning |
|---|---|---|---|
| `EcoHalalTrackerApp` | uses | `AuthGate` | Starts the app and decides whether Firebase/Auth flow should be shown. |
| `EcoHalalTrackerApp` | uses | `AppTheme` | Applies the global black, green, blue, and white theme. |
| `AppTheme` | uses | `AppColors` | Reads shared color constants for the UI theme. |
| `AuthGate` | navigates to | `LoginScreen` | Shows login when no Firebase user is signed in. |
| `AuthGate` | navigates to | `AppShell` | Shows the main app after login or demo preview. |
| `AuthGate` | navigates to | `FirebaseSetupScreen` | Shows setup help if Firebase initialization fails. |
| `LoginScreen` | uses | `AuthService` | Calls `signIn()` for Firebase email/password login. |
| `SignupScreen` | uses | `AuthService` | Calls `signUp()` to create Firebase Auth user and Firestore profile. |
| `AuthService` | creates/returns | `AppUserProfile` | Returns profile information after signup. |
| `AuthService` | depends on | `FirebaseAuth` | Handles authentication account creation, login, logout, and auth state. |
| `AuthService` | depends on | `FirebaseFirestore` | Stores user profile data in the `users/{uid}` collection. |
| `AppShell` | contains | `DashboardScreen` | Home tab of the app. |
| `AppShell` | contains | `DailyIntakeScreen` | Daily food/activity log tab. |
| `AppShell` | contains | `AccountScreen` | Account/profile tab. |
| `DashboardScreen` | navigates to | `ScannerScreen` | Opens the barcode scanner and receives the scanned barcode. |
| `DashboardScreen` | uses | `OpenFoodFactsService` | Fetches product data using barcode. |
| `DashboardScreen` | uses | `AnalysisService` | Analyzes product ingredients, nutrition, halal status, and eco score. |
| `DashboardScreen` | displays | `ProductAnalysis` | Shows latest scan result, messages, scores, and ingredient breakdown. |
| `ScannerScreen` | depends on | `mobile_scanner` package | Detects barcode values using camera scanning. |
| `OpenFoodFactsService` | creates/returns | `ProductInfo` | Converts Open Food Facts API response into app product model. |
| `ProductInfo` | has-a | `NutritionInfo` | Product contains nutrition values such as calories, sugar, fat, and salt. |
| `AnalysisService` | uses | `ProductInfo` | Reads product ingredients and nutrition data for analysis. |
| `AnalysisService` | uses | `UserHealthRequirements` | Applies diabetic, obesity, and cholesterol preferences during analysis. |
| `AnalysisService` | creates/returns | `ProductAnalysis` | Produces the final scan report shown on dashboard. |
| `ProductAnalysis` | has-a | `ProductInfo` | Analysis belongs to one scanned product. |
| `ProductAnalysis` | has-many | `IngredientResult` | Contains classified ingredient-level results. |
| `ProductAnalysis` | has-many | `HealthMessage` | Contains warning/suggestion messages for user. |
| `IngredientResult` | uses enum | `HalalStatus` | Ingredient is classified as halal, haram, mushbooh, or unknown. |
| `HealthMessage` | uses enum | `HealthRisk` | Message is classified as safe, caution, or warning. |
| `DailyIntakeScreen` | creates/contains | `DailyEntry` | Saves each logged food/activity item in local screen state. |
| `DailyIntakeScreen` | uses | `DailyTotals` | Calculates today’s summary totals from entries. |
| `DailyTotals` | aggregates | `DailyEntry` | Sums calories, sugar, cholesterol, fat, and activity duration. |
| `AccountScreen` | uses | `User` | Displays Firebase user name/email. |
| `AccountScreen` | uses | `AuthService` | Calls `signOut()` when user logs out. |

## Relationship Types Used

- **uses**: one class calls methods or reads values from another class.
- **contains**: one UI class places another screen/page inside itself.
- **navigates to**: one screen opens another screen through Flutter navigation or app routing.
- **creates/returns**: a service or screen builds and returns a model object.
- **has-a / has-many**: a model owns another model as a field or list.
- **depends on**: a class relies on an external SDK/package such as Firebase or `mobile_scanner`.
- **aggregates**: a class calculates summary values from multiple objects.
