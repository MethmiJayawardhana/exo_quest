# ExoQuest 

A Flutter mobile application that gives users structured, real-time access to scientifically verified data about exoplanets — planets beyond our own solar system. ExoQuest pulls live data from NASA's Exoplanet Archive API and presents it through a clean, intuitive interface with personalised favourites backed by Firebase.

---

## Table of Contents

- [Features](#features)
- [Screenshots](#screenshots)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Architecture](#architecture)
- [Getting Started](#getting-started)
  - [Prerequisites](#prerequisites)
  - [Firebase Setup](#firebase-setup)
  - [Running the App](#running-the-app)
- [Configuration](#configuration)
- [Testing](#testing)
- [API Reference](#api-reference)
- [Routing](#routing)
- [Known Limitations](#known-limitations)

---

## Features

- **Browse Exoplanets** — Paginated list (50 planets per page) fetched from NASA's TAP/ADQL API, with infinite scroll.
- **Search** — Instant local search across cached planets combined with a server-side ILIKE query that surfaces planets not yet scrolled to.
- **Favourites** — Add or remove planets from a personal favourites list stored in Cloud Firestore, synced across devices and surviving reinstalls.
- **Planet Detail View** — Full data card showing orbital period, eccentricity, radius, mass, equilibrium temperature, host star properties, discovery year, method, and source reference.
- **Authentication** — Email/password sign-up and login, plus Google Sign-In on both web and mobile (Android/iOS).
- **Animated Loading Screen** — Progress-bar splash driven by a timer controller before Firebase finishes booting.
- **Side Drawer Navigation** — Shows the signed-in user's avatar/initials with links to Home, Search, Favourites, About, and Sign Out.
- **About Page** — Describes the app's purpose and data sources.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart) |
| Authentication | Firebase Authentication (Email/Password + Google Sign-In) |
| Database | Cloud Firestore |
| Exoplanet Data | NASA Exoplanet Archive TAP/ADQL API |
| HTTP | `package:http` |
| Splash Screen | `flutter_native_splash` |
| State Management | `ChangeNotifier` + `setState` |
| Routing | Named routes via `AppRouter` |

---

## Project Structure

```
lib/
├── main.dart                         # App entry point, Firebase init
├── firebase_options.dart             # FlutterFire-generated config
│
├── core/
│   └── router/
│       └── app_router.dart           # Central named-route registry
│
├── data/
│   ├── repositories/
│   │   └── exoplanet_repository.dart # Thin wrapper around ApiService
│   └── services/
│       ├── auth_service.dart         # Cross-platform Firebase Auth wrapper
│       └── favorites_manager.dart    # Singleton ChangeNotifier for favourites
│
├── features/
│   ├── auth/
│   │   ├── controllers/
│   │   │   └── auth_controller.dart  # Login/signup logic + error messages
│   │   └── views/
│   │       ├── auth_wrapper.dart     # Auth-state stream → Home or Login
│   │       ├── login_page.dart
│   │       └── signup_page.dart
│   │
│   ├── home/
│   │   ├── controllers/
│   │   │   └── home_controller.dart  # Pagination state (ChangeNotifier)
│   │   └── views/
│   │       └── home_page.dart
│   │
│   ├── loading/
│   │   ├── controllers/
│   │   │   └── loading_controller.dart  # Progress-bar timer
│   │   └── views/
│   │       └── loading_page.dart
│   │
│   ├── search/
│   │   └── views/
│   │       └── search_page.dart      # Debounced local + remote search
│   │
│   ├── favourites/
│   │   └── views/
│   │       └── favourites_page.dart
│   │
│   └── about/
│       └── views/
│           └── about_page.dart
│
└── shared/
    ├── models/
    │   └── exoplanet_api.dart        # Exoplanet model, ApiService, paginated response
    └── widgets/
        ├── planet_card.dart          # Reusable card with favourite toggle
        ├── more_details_page.dart    # Full detail view
        └── app_drawer.dart           # Side navigation drawer
```

---

## Architecture

ExoQuest follows a **controller/view separation** pattern throughout:

- **Views** contain only UI code and delegate all business logic to their controller.
- **Controllers** are plain Dart classes (or `ChangeNotifier` subclasses) that own state and operations.
- **Services** (`AuthService`, `FavoritesManager`) encapsulate Firebase interactions.
- **Repository** (`ExoplanetRepository`) provides a stable interface over `ApiService`, making it easy to swap or mock the data source in tests.

### Data flow — Home page

```
HomePage
  └── HomeController (ChangeNotifier)
        └── ExoplanetRepository
              └── ApiService  ──► NASA TAP API
                    └── shared _cache  ◄── SearchPage reads this for free
```

### Favourites sync

```
FavoritesManager (singleton ChangeNotifier)
  ├── In-memory _cache  (Map<String, Exoplanet>)
  └── Cloud Firestore  users/{uid}/favourites/{pl_name}
        • addFavorite   — optimistic update then Firestore write
        • removeFavorite — optimistic update then Firestore delete
        • rollback on Firestore failure
```

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) — stable channel recommended
- Dart SDK (bundled with Flutter)
- A Firebase project (see below)
- Android Studio or Xcode for device/emulator targets
- A Google account for Google Sign-In

### Firebase Setup

1. Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com).
2. Enable **Authentication** with the **Email/Password** and **Google** providers.
3. Enable **Cloud Firestore** in production or test mode.
4. Register your app platforms (Android, iOS, Web) in the Firebase console.
5. Install the [FlutterFire CLI](https://firebase.flutter.dev/docs/cli) and run:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This regenerates `lib/firebase_options.dart` with your project's credentials.

6. Add the following Firestore security rules so that each signed-in user can only read and write their own favourites:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

### Running the App

```bash
# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run

# Run on Chrome (web)
flutter run -d chrome

# Build a release APK
flutter build apk --release
```

---

## Configuration

All Firebase configuration is generated automatically into `lib/firebase_options.dart` by the FlutterFire CLI. Do not commit real API keys or `google-services.json` / `GoogleService-Info.plist` to a public repository.

The NASA Exoplanet Archive API base URL is defined as a constant inside `ApiService` in `lib/shared/models/exoplanet_api.dart`:

```dart
static const String _base =
    'https://exoplanetarchive.ipac.caltech.edu/TAP/sync';
```

No API key is required for the NASA TAP endpoint.

---

## Testing

Tests live in `test/`. Run the full suite with:

```bash
flutter test
```

### Test files

| File | What it covers |
|---|---|
| `app_router_test.dart` | Route name constants, map completeness, no duplicates |
| `auth_controller_test.dart` | All error-message helpers, `signInWithGoogle`, `loginWithEmail` via fake `AuthService` |
| `exoplanet_model_test.dart` | `Exoplanet.fromJson`, `toJson` round-trip, null handling, `PaginatedExoplanetResponse`, `ApiService` cache helpers |
| `favorites_manager_test.dart` | Singleton identity, `addFavorite`, `removeFavorite`, `toggleFavorite`, `clearAllFavorites`, immutability, `reset()` — all without Firebase |
| `home_and_loading_controller_test.dart` | `HomeController` pagination (initial load, error, load-more, concurrency guard), `LoadingController` timer and completion |
| `signup_page_widget_test.dart` | UI element presence, all three validation snackbars, password visibility toggle, Login link navigation |
| `login_page_widget_test.dart` | UI elements, empty-field validation, Signup link navigation |

> **Note on Firebase in tests:** Tests that exercise `FavoritesManager.loadFavorites()` or `AuthController.refreshFavourites()` require `Firebase.initializeApp()`. Those tests are currently marked `skip` with instructions to add `firebase_auth_mocks` and `fake_cloud_firestore` to `dev_dependencies` to enable them.

---

## API Reference

ExoQuest queries the [NASA Exoplanet Archive TAP service](https://exoplanetarchive.ipac.caltech.edu/docs/TAP/usingTAP.html) using ADQL (Astronomical Data Query Language).

### Columns fetched

| Column | Description |
|---|---|
| `pl_name` | Planet name |
| `hostname` | Host star name |
| `disc_year` | Discovery year |
| `discoverymethod` | Detection method (Transit, RV, Imaging, …) |
| `sy_snum` / `sy_pnum` | Number of stars / planets in the system |
| `sy_dist` | Distance from Earth (parsecs) |
| `pl_orbper` | Orbital period (days) |
| `pl_orbeccen` | Orbital eccentricity |
| `pl_rade` | Planet radius (Earth radii) |
| `pl_bmasse` | Planet mass (Earth masses) |
| `pl_eqt` | Equilibrium temperature (K) |
| `st_teff` | Stellar effective temperature (K) |
| `st_rad` / `st_mass` | Stellar radius / mass (solar units) |
| `st_spectype` | Stellar spectral type |
| `st_lum` | Stellar luminosity (log solar) |
| `pl_refname` | Data source reference |

### Pagination strategy

The home page uses cursor-based pagination with `WHERE pl_name > '<last>'` and `ORDER BY pl_name ASC`. Each page requests 50 records. `hasMore` is `true` when exactly 50 records are returned.

---

## Routing

All named routes are registered centrally in `AppRouter`:

| Constant | Path | Destination |
|---|---|---|
| `AppRouter.auth` | `/auth` | `AuthWrapper` — routes to Home or Login based on auth state |
| `AppRouter.home` | `/home` | `HomePage` |
| `AppRouter.favourites` | `/favourites` | `FavouritePage` |
| `AppRouter.search` | `/search` | `SearchPage` |
| `AppRouter.about` | `/about` | `AboutPage` |
| `AppRouter.login` | `/login` | `LoginPage` |
| `AppRouter.signup` | `/signup` | `SignupPage` |

The app starts at `LoadingScreen` (not a named route), which navigates to `/auth` after the progress animation completes. `AuthWrapper` then directs to `/home` if a user is already signed in, or `/login` otherwise.

---

## Known Limitations

- **Search requires cached data or network.** If the user opens the search page before scrolling the home list, only planets returned from the server-side query will appear.
- **No offline support.** Exoplanet data is fetched live; there is no local persistence beyond the in-session cache.
- **Firestore tests need mocks.** Tests involving `FavoritesManager.loadFavorites()` are skipped unless `firebase_auth_mocks` and `fake_cloud_firestore` are added to `dev_dependencies`.
- **Google Sign-In on iOS** requires a `GoogleService-Info.plist` and a `CFBundleURLTypes` entry in `Info.plist`; these are not included in the repository.
