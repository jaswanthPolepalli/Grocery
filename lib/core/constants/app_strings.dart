/// App-wide string constants.
class AppStrings {
  AppStrings._();

  static const String appName = 'GrocerEase';
  static const String tagline = 'Your Monthly Grocery Companion';

  // Auth
  static const String enterPhone = 'Enter your phone number';
  static const String enterOtp = 'Enter OTP';
  static const String sendOtp = 'Send OTP';
  static const String verifyOtp = 'Verify OTP';
  static const String otpSentTo = 'OTP sent to';
  static const String resendOtp = 'Resend OTP';

  // Home
  static const String myGroceries = 'My Groceries';
  static const String frequentlyBought = 'Frequently Bought';
  static const String popularItems = 'Popular Items';
  static const String searchGroceries = 'Search groceries...';

  // Categories
  static const List<String> categories = [
    'All',
    'Dals & Pulses',
    'Rice & Flour',
    'Cooking Oil',
    'Spices & Masala',
    'Essentials',
    'Dairy',
    'Vegetables',
    'Fruits',
    'Snacks & Instant',
    'Beverages',
    'Cleaning',
    'Personal Care',
    'Dry Fruits & Nuts',
    'Frozen Foods',
    'Breakfast',
    'Sauces & Condiments',
    'Kitchen Essentials',
    'Puja Essentials',
    'Household',
    'Eggs & Meat',
    'Ready to Eat',
  ];

  // Item detail
  static const String buyFrom = 'Buy from';
  static const String searchOn = 'Search on';
  static const String addToList = 'Add to my list';

  // Grocery list
  static const String myList = 'My List';
  static const String monthlyEssentials = 'Monthly Essentials';
  static const String createList = 'Create List';
  static const String emptyList = 'No items in your list yet';

  // Profile
  static const String profile = 'Profile';
  static const String location = 'Location';
  static const String changePincode = 'Change Pincode';
  static const String language = 'Language';
  static const String logout = 'Logout';
}

/// Category emoji icons for display.
class CategoryIcons {
  CategoryIcons._();

  static const Map<String, String> emoji = {
    'All': '🛒',
    'Dals & Pulses': '🫘',
    'Rice & Flour': '🌾',
    'Cooking Oil': '🫒',
    'Spices & Masala': '🌶️',
    'Essentials': '🧂',
    'Dairy': '🥛',
    'Vegetables': '🥬',
    'Fruits': '🍎',
    'Snacks & Instant': '🍪',
    'Beverages': '☕',
    'Cleaning': '🧹',
    'Personal Care': '🧴',
    'Dry Fruits & Nuts': '🥜',
    'Frozen Foods': '🧊',
    'Breakfast': '🥣',
    'Sauces & Condiments': '🫙',
    'Kitchen Essentials': '🍽️',
    'Puja Essentials': '🪔',
    'Household': '🏠',
    'Eggs & Meat': '🥚',
    'Ready to Eat': '🍱',
  };
}
