# GrocerEase 🛒

**Your Monthly Grocery Companion** — A Flutter app for Indian women to manage monthly groceries and buy from 7+ platforms with one tap.

## Features

- **📱 Phone OTP Login** — Sign in with your Indian mobile number (+91)
- **🏠 Smart Home Screen** — Shows your frequently bought items (or popular items for new users)
- **🔍 Instant Search** — Search across 150+ common Indian grocery items with Hindi support
- **🛍️ 7 Platform Deep Links** — One tap to search on:
  - Blinkit (⚡ Quick Commerce)
  - Zepto (⚡ Quick Commerce)
  - Swiggy Instamart (⚡ Quick Commerce)
  - BigBasket
  - JioMart
  - Amazon Fresh
  - Flipkart Grocery
- **📍 Location Aware** — GPS detection or manual pincode entry
- **📝 Grocery Lists** — Create and manage monthly shopping lists with checkmarks
- **👤 Profile** — Manage location, language, and account settings
- **🌶️ 20+ Categories** — Dals, Rice, Spices, Dairy, Vegetables, Cleaning, Personal Care, and more

## Getting Started

### Prerequisites

- Flutter SDK ≥ 3.2.0
- Firebase project (free Spark plan is sufficient)
- Android Studio / Xcode

### Setup

1. **Clone and install dependencies:**
   ```bash
   cd grocery_app
   flutter pub get
   ```

2. **Firebase Setup:**
   - Create a project at [Firebase Console](https://console.firebase.google.com/)
   - Add Android app (package: `com.grocerease.app`)
   - Add iOS app (bundle ID: `com.grocerease.app`)
   - Enable **Phone Authentication** in Firebase Console → Authentication → Sign-in method
   - Download `google-services.json` → place in `android/app/`
   - Download `GoogleService-Info.plist` → place in `ios/Runner/`
   - Update `lib/firebase_options.dart` with your actual config values

3. **Run the app:**
   ```bash
   flutter run
   ```

### Firebase Configuration

Edit `lib/firebase_options.dart` and replace the placeholder values with your Firebase project's actual configuration. You can find these values in:

Firebase Console → Project Settings → Your apps → SDK setup and configuration

### Test Phone Numbers

For development, add test phone numbers in Firebase Console → Authentication → Phone → Phone numbers for testing:
- `+91 9876543210` → OTP: `123456`

## Project Structure

```
lib/
├── main.dart                          # App entry point
├── firebase_options.dart              # Firebase config (edit this!)
├── core/
│   ├── theme/app_theme.dart           # Colors, typography, theming
│   ├── constants/
│   │   ├── app_strings.dart           # All text strings & categories
│   │   └── platform_config.dart       # 7 platform deep link URLs
│   └── utils/url_helper.dart          # URL launcher utility
├── models/
│   ├── grocery_item.dart              # Grocery item model
│   ├── app_user.dart                  # User model
│   ├── purchase_record.dart           # Purchase history model
│   ├── grocery_list.dart              # Shopping list model
│   └── platform.dart                  # E-commerce platform model
├── services/
│   ├── firestore_service.dart         # All Firestore CRUD operations
│   ├── location_service.dart          # GPS + geocoding + pincode
│   └── grocery_data_service.dart      # Local JSON item catalog
├── features/
│   ├── app_shell.dart                 # Bottom navigation shell
│   ├── auth/
│   │   ├── providers/auth_provider.dart
│   │   └── screens/
│   │       ├── phone_input_screen.dart
│   │       └── otp_screen.dart
│   ├── home/
│   │   ├── providers/home_provider.dart
│   │   ├── screens/home_screen.dart
│   │   └── widgets/
│   │       ├── grocery_item_card.dart
│   │       └── category_chips.dart
│   ├── search/
│   │   ├── providers/search_provider.dart
│   │   └── screens/search_screen.dart
│   ├── item_detail/
│   │   ├── screens/item_detail_screen.dart
│   │   └── widgets/platform_link_card.dart
│   ├── grocery_list/
│   │   ├── providers/grocery_list_provider.dart
│   │   └── screens/grocery_list_screen.dart
│   └── profile/
│       └── screens/profile_screen.dart
└── assets/
    └── data/grocery_items.json        # 150+ seeded Indian grocery items
```

## Platform Deep Links

When a user taps "Search" on a platform card, the item name is URL-encoded and opened in the platform's app (if installed) or mobile browser:

| Platform | URL Pattern |
|---|---|
| Blinkit | `https://blinkit.com/s/?q={item}` |
| Zepto | `https://www.zeptonow.com/search?query={item}` |
| Swiggy Instamart | `https://www.swiggy.com/instamart/search?query={item}` |
| BigBasket | `https://www.bigbasket.com/ps/?q={item}` |
| JioMart | `https://www.jiomart.com/search/{item}` |
| Amazon Fresh | `https://www.amazon.in/s?k={item}&i=nowstore` |
| Flipkart Grocery | `https://www.flipkart.com/search?q={item}&marketplace=GROCERY` |

## Tech Stack

- **Flutter** (Dart) — Cross-platform mobile
- **Firebase Auth** — Phone OTP authentication (free: 10K/month)
- **Cloud Firestore** — User data, purchase history, grocery lists
- **Riverpod** — State management
- **Google Fonts** — Poppins typography
- **Geolocator + Geocoding** — Location detection
- **url_launcher** — Deep linking to platforms

## Free Tier Limits (Firebase Spark)

- Phone Auth: 10,000 verifications/month
- Firestore: 50K reads/day, 20K writes/day, 20K deletes/day
- Storage: 1 GB

## Future Enhancements

- [ ] Price comparison via web scraping
- [ ] Push notifications for monthly grocery reminders
- [ ] Voice search in Hindi
- [ ] Shared family lists
- [ ] Affiliate link monetization
- [ ] Dark mode
- [ ] Regional language support (Tamil, Telugu, Marathi, etc.)
