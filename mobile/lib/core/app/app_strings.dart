import 'package:flutter/widgets.dart';

/// Lightweight i18n: Af-Soomaali + English bundled in-code.
/// Keyed strings — any screen uses `AppStrings.of(context).t('key')` or
/// `context.t('key')` to read the localized string.
///
/// Adding a key:
///   1. Add it under `en:` first (English is the fallback).
///   2. Add the Somali version under `so:`.
///   3. Replace hardcoded strings in widgets.
class AppStrings {
  final Locale locale;
  const AppStrings(this.locale);

  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.localeOf(context));

  static const _data = <String, Map<String, String>>{
    'en': {
      // Brand / generic
      'appName': 'IDILSAN',
      'tagline': 'Build. Buy. Rent.',
      'hello': 'Hello',
      'guest': 'Guest',
      'ok': 'OK',
      'cancel': 'Cancel',
      'done': 'Done',
      'retry': 'Retry',
      'clear': 'Clear',
      'close': 'Close',
      'yes': 'Yes',
      'no': 'No',
      'loading': 'Loading…',
      'comingSoon': 'Coming soon',

      // Bottom nav
      'navHome': 'Home',
      'navCatalog': 'Catalog',
      'navOrders': 'Orders',
      'navRentals': 'Rentals',
      'navProfile': 'Profile',

      // Home
      'marketplaceHome': 'Marketplace Home',
      'searchHint': 'Search cement, steel, equipment...',
      'heroBadge': 'Save 20% on Bulk Orders!',
      'heroTitle': 'Your Construction, One Place',
      'heroSubtitle': 'Premium Berbera Cement & Somali Steel',
      'orderSupply': 'Order Supply',
      'constructionCategories': 'Construction Categories',
      'viewAll': 'View all',
      'popularMaterials': 'Popular Materials Near You',
      'featuredRentals': 'Featured Machinery Rentals',
      'verifiedOperators': 'Verified Operators',
      'rentNow': 'Rent Now',
      'addToCart': 'Add to Cart',
      'viewSpecs': 'View Specs',
      'viewDetails': 'View Details',
      'bookNow': 'Book Now',
      'availableIn': 'Available in Banadir',
      'operatorIncluded': 'Operator Included',
      'noProducts': 'No products yet.',
      'noRentals': 'No rentals yet.',
      'cantReachApi': 'Could not reach the server',

      // Catalog
      'catalogSearch': 'Catalog Search',
      'popularMaterialsTools': 'Popular Materials & Tools',
      'tabAll': 'All',
      'tabCement': 'Cement & Aggregate',
      'tabEquipment': 'Equipment Rentals',
      'tabSteel': 'Steel & Iron',
      'noMatches': 'Nothing matches your filter.',
      'noEquipment': 'No equipment available right now.',
      'siteDelivery': 'Mogadishu Site Delivery',
      'siteDeliveryNote': 'Guaranteed on-site dropoff within 4 hours.',

      // Details
      'equipmentDetails': 'Equipment Details',
      'productDetails': 'Product Details',
      'specifications': 'Specifications',
      'requirements': 'Requirements',
      'logistics': 'Logistics',
      'rentalRules': 'Rental Rules',
      'weekly': 'Weekly',
      'monthly': 'Monthly',
      'deposit': 'Deposit',
      'depositRefundable': 'Deposit (refundable)',
      'operatorRequired': 'Operator required',
      'minOrder': 'Minimum order',
      'stock': 'Stock',
      'condition': 'Condition',
      'dailyRate': 'Daily rate',
      'quantityAvailable': 'Quantity available',
      'gracePeriod': 'Grace period',

      // Cart
      'yourCart': 'Your Cart',
      'emptyCartTitle': 'Your cart is empty',
      'emptyCartSubtitle':
          'Browse materials & equipment, then come back to check out.',
      'guestCartTitle': 'Sign in to shop',
      'guestCartSubtitle':
          'Create an account or sign in to add items to your cart.',
      'subtotal': 'Subtotal',
      'rentalDeposit': 'Rental deposit (refundable)',
      'total': 'Total',
      'checkout': 'Checkout',
      'addedToCart': 'added to cart',
      'view': 'View',

      // Checkout
      'siteDeliveryCheckout': 'Site Delivery Checkout',
      'escrowVault': '256-BIT ESCROW VAULT',
      'liveGateway': 'Live Mogadishu Gateway',
      'siteDeliveryPoint': 'Site Delivery Point',
      'pickWhereLand': 'Pick where your materials should land',
      'noAddresses':
          'No addresses yet — add one from Profile before checking out.',
      'orderManifest': 'Order Manifest',
      'totalPayable': 'TOTAL PAYABLE',
      'confirmAndPay': 'Confirm & Pay via',
      'placingOrder': 'Placing order…',
      'centralBankProtected':
          'Protected by Central Bank of Somalia Compliant Gateway',
      'somaliMoney': 'Somali Mobile Money & Banks',
      'ussdClearance': 'Instant USSD clearance',
      'orderPlaced': 'Order placed',
      'orderCreatedMessage': 'order created. Total',

      // Auth
      'welcomeToIdilsan': 'Welcome to IDILSAN',
      'signInSubtitle':
          'Sign in to buy materials, rent equipment and track deliveries.',
      'phone': 'Phone',
      'password': 'Password',
      'signIn': 'Sign In',
      'signInShop': 'Sign In to Shop',
      'signingIn': 'Signing in…',
      'signOut': 'Sign out',
      'signInRequired': 'Sign in required',
      'signInRequiredBody':
          'You need an account to add items to the cart.',
      'notSignedIn': 'Not signed in',

      // Profile
      'profile': 'Profile',
      'appearance': 'Appearance',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'language': 'Language',
      'english': 'English',
      'somali': 'Af-Soomaali',

      // Errors (client-side friendly fallbacks)
      'errCouldNotAdd': 'Could not add to cart',
      'errCheckoutFailed': 'Checkout failed',
      'errGeneric': 'Something went wrong. Please try again.',
    },

    'so': {
      'appName': 'IDILSAN',
      'tagline': 'Dhis. Iibso. Kiraysta.',
      'hello': 'Salaam',
      'guest': 'Marti',
      'ok': 'Haa',
      'cancel': 'Jooji',
      'done': 'Waa la dhammeeyay',
      'retry': 'Mar kale isku day',
      'clear': 'Nadiifi',
      'close': 'Xir',
      'yes': 'Haa',
      'no': 'Maya',
      'loading': 'Soo rogaya…',
      'comingSoon': 'Dhawaan',

      'navHome': 'Bogga',
      'navCatalog': 'Alaab',
      'navOrders': 'Dalbasho',
      'navRentals': 'Kirada',
      'navProfile': 'Akoonkayga',

      'marketplaceHome': 'Suuqa Dhismaha',
      'searchHint': 'Raadi sumud, bir, qalab culus...',
      'heroBadge': 'Ka hel 20% xaddi ballaadhan!',
      'heroTitle': 'Dhismahaaga Hal Meel',
      'heroSubtitle': 'Sumudka Berbera & Birta Soomaaliyeed',
      'orderSupply': 'Dalbo Alaabta',
      'constructionCategories': 'Qaybaha Dhismaha',
      'viewAll': 'Arag dhammaan',
      'popularMaterials': 'Alaabta Caanka ah ee Kugu Dhow',
      'featuredRentals': 'Mashiinada Kirada ah ee Caanka ah',
      'verifiedOperators': 'Kuwa la Hubiyay',
      'rentNow': 'Hadda Kiraysta',
      'addToCart': 'Ku Dar Boorsada',
      'viewSpecs': 'Arag Faahfaahin',
      'viewDetails': 'Arag Faahfaahin',
      'bookNow': 'Hadda Qabso',
      'availableIn': 'Waxaa laga heli karaa Banaadir',
      'operatorIncluded': 'Darawalka waa la daray',
      'noProducts': 'Wali alaab ma jirto.',
      'noRentals': 'Wali qalab kira ah ma jiro.',
      'cantReachApi': 'Ma la kulmi kari server-ka',

      'catalogSearch': 'Raadinta Alaabta',
      'popularMaterialsTools': 'Alaabta & Qalabka Caanka ah',
      'tabAll': 'Dhammaan',
      'tabCement': 'Sumud & Ciidka',
      'tabEquipment': 'Qalabka Kirada',
      'tabSteel': 'Bir & Birta Dhismaha',
      'noMatches': 'Shaandhada ma waafaqsana wax.',
      'noEquipment': 'Qalab kira ah ma jiraan hadda.',
      'siteDelivery': 'Keenista Goobta Muqdisho',
      'siteDeliveryNote': 'Hubin oo loo keeni 4 saacadood gudahood.',

      'equipmentDetails': 'Faahfaahinta Qalabka',
      'productDetails': 'Faahfaahinta Alaabta',
      'specifications': 'Faahfaahinta',
      'requirements': 'Shuruudaha',
      'logistics': 'Gaadiidka',
      'rentalRules': 'Xeerarka Kirada',
      'weekly': 'Toddobaad',
      'monthly': 'Bil',
      'deposit': 'Deebaaji',
      'depositRefundable': 'Deebaaji (la soo celin)',
      'operatorRequired': 'Darawal loo baahan yahay',
      'minOrder': 'Dalab ugu yar',
      'stock': 'Kayd',
      'condition': 'Xaalad',
      'dailyRate': 'Qiimaha maalin',
      'quantityAvailable': 'Tirada la heli karo',
      'gracePeriod': 'Muddo nasiin',

      'yourCart': 'Boorsadaada',
      'emptyCartTitle': 'Boorsadaadu waa madhan tahay',
      'emptyCartSubtitle':
          'Fiiri alaabta & qalabka, kadibna ku noqo si aad u iibsato.',
      'guestCartTitle': 'Signiin si aad u iibsato',
      'guestCartSubtitle':
          'Samee akoon ama signiin si aad alaab ugu darto boorsada.',
      'subtotal': 'Isku-darka',
      'rentalDeposit': 'Deebaajiga kirada (la soo celin)',
      'total': 'Guud',
      'checkout': 'Iibsaso',
      'addedToCart': 'waxaa lagu daray boorsada',
      'view': 'Arag',

      'siteDeliveryCheckout': 'Iibsashada Goobta',
      'escrowVault': 'KHASNADDA 256-BIT',
      'liveGateway': 'Albaabka Muqdisho Live',
      'siteDeliveryPoint': 'Goobta Keenista',
      'pickWhereLand': 'Dooro meesha alaabtaadu uga soo degto',
      'noAddresses':
          'Wali cinwaan ma jiro — hal ka samee Profile ka hor iibsasho.',
      'orderManifest': 'Liiska Dalabka',
      'totalPayable': 'LACAGTA LA BIXIN DOONO',
      'confirmAndPay': 'Xaqiiji & Bixi via',
      'placingOrder': 'Dalabka la geliyo…',
      'centralBankProtected':
          'Waxa ilaalinaya Baanka Dhexe ee Soomaaliya',
      'somaliMoney': 'Lacagta Mobile & Baanka Soomaali',
      'ussdClearance': 'Nadiifin USSD oo dhaqso ah',
      'orderPlaced': 'Dalabka waa la gudbiyay',
      'orderCreatedMessage': 'dalab la abuuray. Guud',

      'welcomeToIdilsan': 'Ku soo dhowoow IDILSAN',
      'signInSubtitle':
          'Signiin si aad u iibsato alaab, u kiraysato qalab oo u aragto gaadiidka.',
      'phone': 'Telefoon',
      'password': 'Furaha',
      'signIn': 'Signiin',
      'signInShop': 'Signiin si aad u Iibsato',
      'signingIn': 'Signiin la sameynayo…',
      'signOut': 'Ka bax',
      'signInRequired': 'Signiin loo baahan yahay',
      'signInRequiredBody':
          'Waxaad u baahan tahay akoon si aad u darto boorsada.',
      'notSignedIn': 'Lama signiin karin',

      'profile': 'Akoonkayga',
      'appearance': 'Muuqaalka',
      'themeSystem': 'Nidaamka',
      'themeLight': 'Iftiin',
      'themeDark': 'Mugdi',
      'language': 'Luuqadda',
      'english': 'English',
      'somali': 'Af-Soomaali',

      'errCouldNotAdd': 'Ma la gelin karin boorsada',
      'errCheckoutFailed': 'Iibsashadu way guul-dareysatay',
      'errGeneric': 'Khalad ayaa dhacay. Mar kale isku day.',
    },
  };

  String t(String key) {
    final lang = locale.languageCode;
    final table = _data[lang] ?? _data['en']!;
    return table[key] ?? _data['en']![key] ?? key;
  }
}

/// `context.t('key')` — short-hand for AppStrings.of(context).t(key).
extension BuildContextStrings on BuildContext {
  String t(String key) => AppStrings.of(this).t(key);
}
