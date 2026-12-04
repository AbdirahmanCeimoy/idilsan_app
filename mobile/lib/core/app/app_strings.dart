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

      // Notifications
      'notifications': 'Notifications',
      'markAllRead': 'Mark all read',
      'noNotifications': 'No notifications yet',
      'noNotificationsHint':
          'Order updates, payment confirmations, and rental reminders will show up here.',
      'justNow': 'just now',
      'minAgoShort': 'm ago',
      'hourAgoShort': 'h ago',
      'dayAgoShort': 'd ago',

      // Shop profile
      'visitShop': 'Visit shop',
      'callShop': 'Call',
      'whatsapp': 'WhatsApp',
      'directions': 'Directions',
      'shopProducts': 'Products',
      'shopRentals': 'Rentals',
      'shopNoProducts': 'This shop has no products yet.',
      'shopNoRentals': 'This shop has no rentals yet.',

      // Browse / Categories
      'materialsCategoriesLabel': 'Building materials',
      'rentalCategoriesLabel': 'Rental equipment',
      'noCategories': 'No categories yet.',

      // Wishlist
      'mySaved': 'My saved',
      'savedToWishlist': 'saved',
      'removedFromWishlist': 'removed',
      'wishlistEmpty': 'Nothing saved yet',
      'wishlistEmptyHint':
          'Tap the bookmark on any product or equipment to keep it here for later.',
      'clearWishlist': 'Clear wishlist',
      'clearWishlistConfirm':
          'This will remove all saved items. This cannot be undone.',

      // Vendor dashboard
      'vendorDashboard': 'Vendor dashboard',
      'totalSales': 'Total sales',
      'rating': 'Rating',
      'pendingOrders': 'Pending',
      'incomingOrders': 'Incoming orders',
      'noIncomingOrders': 'No orders yet. Your shop is quiet.',
      'noShopYet': 'Set up your shop',
      'noShopYetHint':
          "You don't have a shop yet. Create one to start selling materials and renting out equipment.",
      'createShop': 'Create shop',
      'shopCreated': 'Shop created — awaiting approval',
      'welcomeVendor': 'Welcome to Idilsan',
      'welcomeVendorHint':
          'Tell buyers who you are and where to find you.',
      'shopName': 'Shop name',
      'shopNameHint': 'Berbera Construction Supplies',
      'shopPhone': 'Shop phone',
      'city': 'City',
      'districtOptional': 'District (optional)',
      'streetOptional': 'Street (optional)',
      'whatsappOptional': 'WhatsApp (optional)',
      'emailOptional': 'Email (optional)',
      'shopDescription': 'About your shop',
      'shopDescriptionHint':
          'What do you sell? Who are your best customers?',
      'shopApprovalNote':
          'New shops are reviewed by Idilsan before going live. This usually takes under 24 hours.',

      // Image upload
      'photosLabel': 'Photos',
      'photosHint':
          'Up to {n} photos. Buyers see the first photo on the catalog grid.',
      'addPhoto': 'Add photo',

      // Order cancel sheet
      'cancelOrderTitle': 'Cancel this order',
      'order': 'Order',
      'cancelPickReason': 'Pick a reason',
      'cancelReasonChanged': 'Changed my mind',
      'cancelReasonWrong': 'Wrong item or spec',
      'cancelReasonTooSlow': 'Delivery too slow',
      'cancelReasonDup': 'Duplicate order',
      'cancelReasonOther': 'Other',
      'cancelReasonOptional': 'Add a note (optional)',
      'cancelReasonRequired': 'Tell us what happened (required)',
      'cancelReasonHint':
          "Share any details that help the vendor understand.",
      'cancelReasonTooShort':
          'Please add at least a few words — minimum 5 characters.',
      'cancelRefundNote':
          "If you've already paid, the refund will land on the same method within 2 business days.",
      'keepOrder': 'Keep it',

      // Rentals hub (Rentals tab)
      'rentalsHubTitle': 'Rentals',
      'rentalsHubSubtitle': 'Heavy equipment, by the day',
      'rentalsSearchHint': 'Search excavators, mixers, generators…',
      'rentByDay': 'Rent by the day',
      'rentalsHeroTitle': 'Operator-ready kit, delivered',
      'rentalsHeroSub':
          'Daily rates with operator and fuel options. Vetted vendors only.',
      'rentalCategoriesTitle': 'By category',
      'allCategories': 'All',
      'availableNow': 'Available now',
      'noRentalsAvailable': 'No rentals here yet',
      'tryAnotherCategory': 'Try another category or pull down to refresh.',

      'confirmOrder': 'Confirm order',
      'markProcessing': 'Start processing',
      'markShipping': 'Mark shipping',
      'markDelivered': 'Mark delivered',
      'addProduct': 'Add product',
      'createProduct': 'Create product',
      'creating': 'Creating…',
      'productCreated': 'Product created',
      'productName': 'Product name',
      'productNameHint': 'Berbera Cement 50kg',
      'category': 'Category',
      'pickCategory': 'Pick a category',
      'price': 'Price',
      'unit': 'Unit',
      'description': 'Description',
      'descriptionHint': 'What makes this product worth buying?',

      // My products (vendor)
      'myProducts': 'My products',
      'noProductsYet': 'No products yet',
      'noProductsYetHint':
          'Tap "Add product" below to list your first item.',
      'editProduct': 'Edit product',
      'saveChanges': 'Save changes',
      'saving': 'Saving…',
      'productUpdated': 'Product updated',
      'markOutOfStock': 'Out of stock',
      'markInStock': 'In stock',
      'edit': 'Edit',
      'delete': 'Delete',
      'deleteProduct': 'Delete product',
      'deleteProductConfirm':
          'This will permanently remove the product. This cannot be undone.',

      // My rentals (vendor)
      'myRentals': 'My rentals',
      'addRental': 'Add rental',
      'addListing': 'Add listing',
      'whatToAdd': 'What do you want to add?',
      'noRentalsYet': 'No rentals yet',
      'noRentalsYetHint':
          'Tap "Add rental" to list your first piece of equipment.',
      'editRental': 'Edit rental',
      'createRental': 'Create rental',
      'rentalCreated': 'Rental created',
      'rentalUpdated': 'Rental updated',
      'deleteRental': 'Delete rental',
      'deleteRentalConfirm':
          'This will permanently remove the rental. This cannot be undone.',
      'markUnavailable': 'Unavailable',
      'markAvailable': 'Available',
      'rentalName': 'Rental name',
      'rentalNameHint': 'Excavator CAT 320',
      'quantity': 'Quantity',
      'requiresOperator': 'Requires operator',
      'requiresOperatorHint':
          'Turn on if the customer needs your operator with this rental.',

      // Order success + tracking timeline
      'orderPlacedSubtitleOne':
          'Your order is on its way to the vendor. You will get updates as it moves.',
      'orderPlacedSubtitleMany':
          '{n} orders are on their way to the vendors. You will get updates as they move.',
      'orderNumbers': 'Order numbers',
      'amountCharged': 'Amount charged',
      'estimatedDelivery': 'Estimated delivery',
      'whatHappensNext': 'What happens next',
      'nextStepSmsTitle': 'We text you the update',
      'nextStepSmsBody':
          'An SMS confirms the order as soon as the vendor accepts it.',
      'nextStepPackedTitle': 'Vendor packs your items',
      'nextStepPackedBody':
          'They prepare the materials and hand them to the driver.',
      'nextStepTrackTitle': 'Track to your site',
      'nextStepTrackBody':
          'Watch the driver move from shop to delivery address.',
      'trackOrder': 'Track order',
      'continueShopping': 'Continue shopping',
      'orderProgress': 'Order progress',
      'timelinePlaced': 'Order placed',
      'timelineConfirmed': 'Vendor confirmed',
      'timelineProcessing': 'Packing',
      'timelineShipping': 'Out for delivery',
      'timelineDelivered': 'Delivered to site',
      'timelineNow': 'NOW',
      'timelineCancelled': 'Order cancelled',
      'timelineCancelledHint':
          'The order was cancelled. Any payment will be refunded.',
      'timelineRefunded': 'Order refunded',
      'timelineRefundedHint':
          'The payment has been returned. Contact support if you did not receive it.',

      // Reviews
      'reviews': 'Reviews',
      'noReviewsYet': 'No reviews yet. Be the first!',
      'moreReviews': 'more reviews',
      'writeReview': 'Write a review',
      'reviewingItem': 'Reviewing',
      'howWouldYouRate': 'How would you rate this item?',
      'reviewTitle': 'Title (optional)',
      'reviewTitleHint': 'Great value, fast delivery',
      'reviewComment': 'Comment (optional)',
      'reviewCommentHint': 'Tell others about your experience…',
      'submitReview': 'Submit review',
      'submitting': 'Submitting…',
      'reviewSubmitted': 'Thanks — your review was posted',
      'shopReply': 'Shop reply',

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

      // Search
      'searchTitle': 'Search',
      'searchStartHint': 'Search cement, steel, equipment, or materials',
      'searchEmptyPrompt':
          'Type to find materials, tools, or equipment across all shops.',
      'searchNoResults': 'No results',
      'searchNoResultsBody':
          'Try a different word, remove filters, or broaden your price range.',
      'filters': 'Filters',
      'filterCategory': 'Category',
      'filterPrice': 'Price range (\$)',
      'filterSort': 'Sort by',
      'filterClear': 'Clear all',
      'filterApply': 'Apply',
      'sortNewest': 'Newest',
      'sortPriceAsc': 'Price: Low to High',
      'sortPriceDesc': 'Price: High to Low',
      'sortNameAsc': 'Name (A-Z)',
      'priceAny': 'Any',
      'resultsCount': 'results',
      'activeFilters': 'Active filters',

      // Orders
      'yourOrders': 'Your Orders',
      'ordersEmpty': 'No orders yet',
      'ordersEmptyBody': 'Your orders will appear here after checkout.',
      'orderDetails': 'Order Details',
      'orderItems': 'Order Items',
      'deliveryAddress': 'Delivery Address',
      'paymentMethod': 'Payment Method',
      'orderSummary': 'Order Summary',
      'placedOn': 'Placed on',
      'cancelOrder': 'Cancel Order',
      'cancelReason': 'Reason for cancelling',
      'cancelConfirm': 'Cancel this order?',
      'cancelConfirmBody':
          'The vendor will be notified. This cannot be undone.',
      'statusPending': 'Pending',
      'statusConfirmed': 'Confirmed',
      'statusProcessing': 'Processing',
      'statusShipping': 'Shipping',
      'statusDelivered': 'Delivered',
      'statusCancelled': 'Cancelled',
      'statusRefunded': 'Refunded',
      'payPending': 'Payment pending',
      'payPaid': 'Paid',
      'payFailed': 'Payment failed',
      'payRefunded': 'Refunded',

      // Register / OTP
      'createAccount': 'Create account',
      'registerSubtitle':
          'Join IDILSAN to shop materials, rent equipment, and track deliveries.',
      'fullName': 'Full name',
      'namePlaceholder': 'Mohamed Ali',
      'choosePassword': 'Choose a password',
      'register': 'Register',
      'registering': 'Creating…',
      'haveAccount': 'Have an account?',
      'signInLink': 'Sign in',
      'noAccount': 'No account?',
      'registerLink': 'Register',
      'verifyTitle': 'Verify your phone',
      'verifySubtitle': 'We sent a 6-digit code to',
      'verifyHint': 'Enter the 6-digit code',
      'verify': 'Verify',
      'verifying': 'Verifying…',
      'devOtp':
          'Dev code (ignore in production — real SMS goes to your phone)',

      // Rental Booking
      'rentalBooking': 'Book Rental',
      'pickDates': 'Pick dates',
      'startDate': 'Start',
      'endDate': 'End',
      'durationDays': 'Duration',
      'daysWord': 'days',
      'estCost': 'Estimated cost',
      'perDay': '/ day',
      'addDeposit': 'Refundable deposit',
      'grandTotal': 'Grand total',
      'confirmBooking': 'Confirm booking',

      // Addresses
      'myAddresses': 'My Addresses',
      'addAddress': 'Add Address',
      'addressesEmpty': 'No saved addresses',
      'addressesEmptyBody':
          'Add a delivery address so orders know where to go.',
      'addressLabel': 'Label (e.g. Home, Site)',
      'addressCity': 'City',
      'addressDistrict': 'District',
      'addressStreet': 'Street',
      'addressLandmark': 'Nearby landmark',
      'setDefault': 'Set as default',
      'defaultAddress': 'Default',
      'save': 'Save',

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

      // Notifications
      'notifications': 'Ogeysiisyo',
      'markAllRead': 'Dhammaan akhri',
      'noNotifications': 'Weli ogeysiis ma jiro',
      'noNotificationsHint':
          'Cusboonaysiinta amarada, oggolaanshaha lacagta iyo xusuusinta kiro ayaa halkan ka muuqan doona.',
      'justNow': 'imikaan',
      'minAgoShort': 'd ka hor',
      'hourAgoShort': 's ka hor',
      'dayAgoShort': 'm ka hor',

      // Shop profile
      'visitShop': 'Booqo dukaanka',
      'callShop': 'Wac',
      'whatsapp': 'WhatsApp',
      'directions': 'Tilmaamaha',
      'shopProducts': 'Alaab',
      'shopRentals': 'Kiro',
      'shopNoProducts': 'Dukaankani weli alaab ma lahan.',
      'shopNoRentals': 'Dukaankani weli kiro ma lahan.',

      // Browse / Categories
      'materialsCategoriesLabel': 'Qalabka dhismaha',
      'rentalCategoriesLabel': 'Qalabka kirada',
      'noCategories': 'Weli qeybsan ma jiraan.',

      // Wishlist
      'mySaved': 'Kuwa aan kaydiyay',
      'savedToWishlist': 'waa la kaydiyay',
      'removedFromWishlist': 'waa laga saaray',
      'wishlistEmpty': 'Weli wax lama kaydin',
      'wishlistEmptyHint':
          'Riix calaamadda bookmark ee alaab/qalab kasta si aad halkan ugu keydiso.',
      'clearWishlist': 'Nadiifi list-ka',
      'clearWishlistConfirm':
          'Taani waxay ka saari doontaa dhammaan alaabta kaydsan. Lama rogi karo.',

      // Vendor dashboard
      'vendorDashboard': 'Dashboard-ka iibiyaha',
      'totalSales': 'Iibka guud',
      'rating': 'Qiimeyn',
      'pendingOrders': 'Sugaya',
      'incomingOrders': 'Amarrada soo socda',
      'noIncomingOrders': 'Weli amar ma jiro. Dukaankaagu wuu xasilloon yahay.',
      'noShopYet': 'Dejiyo dukaankaaga',
      'noShopYetHint':
          'Weli dukaan ma lihid. Abuur mid si aad u bilowdo iibinta alaabta iyo kiraynta qalabka.',
      'createShop': 'Abuur dukaan',
      'shopCreated': 'Dukaanka waa la abuuray — sugayaa oggolaansho',
      'welcomeVendor': 'Ku soo dhowoow Idilsan',
      'welcomeVendorHint':
          'U sheeg iibsadeyaasha cidda aad tahay iyo meesha laguu heli karo.',
      'shopName': 'Magaca dukaanka',
      'shopNameHint': 'Berbera Construction Supplies',
      'shopPhone': 'Telefoonka dukaanka',
      'city': 'Magaalada',
      'districtOptional': 'Degmada (ikhtiyaari)',
      'streetOptional': 'Jidka (ikhtiyaari)',
      'whatsappOptional': 'WhatsApp (ikhtiyaari)',
      'emailOptional': 'Iimayl (ikhtiyaari)',
      'shopDescription': 'Ku saabsan dukaankaaga',
      'shopDescriptionHint':
          'Maxaad iibsataa? Yaa ah macaamiishaada ugu fiican?',
      'shopApprovalNote':
          'Dukaamada cusub waxaa dib u eegaya Idilsan ka hor inta aan la hawl-gelin. Waxay caadi ahaan qaadataa in ka yar 24 saacadood.',

      // Image upload
      'photosLabel': 'Sawirrada',
      'photosHint':
          'Ilaa {n} sawir. Iibsadaha wuxuu arkaa sawirka hore marka hore.',
      'addPhoto': 'Ku dar sawir',

      // Order cancel sheet
      'cancelOrderTitle': 'Jooji dalabkan',
      'order': 'Dalab',
      'cancelPickReason': 'Dooro sababta',
      'cancelReasonChanged': 'Fikradayda waan beddelay',
      'cancelReasonWrong': 'Alaab khalad ah',
      'cancelReasonTooSlow': 'Keenistu way daahday',
      'cancelReasonDup': 'Dalab la mid ah ayaan diray',
      'cancelReasonOther': 'Kale',
      'cancelReasonOptional': 'Ku dar faallo (ikhtiyaari)',
      'cancelReasonRequired': 'Nagu sheeg waxa dhacay (lama maarmaan)',
      'cancelReasonHint':
          'La wadaag faahfaahin iibiyaha u caawinta.',
      'cancelReasonTooShort':
          'Fadlan ku dar erayo yar — ugu yaraan 5 xaraf.',
      'cancelRefundNote':
          'Haddii aad lacagta bixisay, waxaa lagu soo celin doonaa isla habka 2 maalin shaqo gudahood.',
      'keepOrder': 'Ha jarin',

      // Rentals hub (Rentals tab)
      'rentalsHubTitle': 'Kiro',
      'rentalsHubSubtitle': 'Qalab culus, maalin walba',
      'rentalsSearchHint':
          'Raadi excavators, mixers, generators…',
      'rentByDay': 'Kiro maalintii',
      'rentalsHeroTitle': 'Qalab operator leh, kuu keenaya',
      'rentalsHeroSub':
          'Qiimayn maalinle oo leh operator iyo shidaal. Iibiye hubsan uun.',
      'rentalCategoriesTitle': 'Qaybaha',
      'allCategories': 'Dhammaan',
      'availableNow': 'Diyaar hadda',
      'noRentalsAvailable': 'Weli kiro halkan ma jiro',
      'tryAnotherCategory':
          'Isku day qayb kale ama hoos u jiid si aad u cusbooneysiiso.',

      'confirmOrder': 'Oggolow amarka',
      'markProcessing': 'Bilaw diyaargarayn',
      'markShipping': 'Rar',
      'markDelivered': 'Keenay',
      'addProduct': 'Ku dar alaab',
      'createProduct': 'Abuur alaabta',
      'creating': 'Abuuraya…',
      'productCreated': 'Alaabta waa la abuuray',
      'productName': 'Magaca alaabta',
      'productNameHint': 'Sibidh Berbera 50kg',
      'category': 'Qeybta',
      'pickCategory': 'Dooro qeyb',
      'price': 'Qiimaha',
      'unit': 'Qiyaasta',
      'description': 'Faahfaahin',
      'descriptionHint': 'Maxay tahay waxa alaabta ka iibsan karta ah?',

      // My products (vendor)
      'myProducts': 'Alaabtayda',
      'noProductsYet': 'Weli alaab ma jirto',
      'noProductsYetHint':
          'Riix "Ku dar alaab" si aad u dhigto alaabtaada ugu horreysa.',
      'editProduct': 'Tafatir alaabta',
      'saveChanges': 'Keydi isbeddellada',
      'saving': 'Keydinayaa…',
      'productUpdated': 'Alaabta waa la cusbooneysiiyay',
      'markOutOfStock': 'Dhamaaday',
      'markInStock': 'Waa la heli karaa',
      'edit': 'Tafatir',
      'delete': 'Tir',
      'deleteProduct': 'Tir alaabta',
      'deleteProductConfirm':
          'Taani waxay si joogto ah uga saari doontaa alaabta. Lama rogi karo.',

      // My rentals (vendor)
      'myRentals': 'Kirodaydu',
      'addRental': 'Ku dar kiro',
      'addListing': 'Ku dar liiska',
      'whatToAdd': 'Maxaad rabtaa inaad ku darto?',
      'noRentalsYet': 'Weli kiro ma jirto',
      'noRentalsYetHint':
          'Riix "Ku dar kiro" si aad u dhigto mashiinkaaga ugu horreeya.',
      'editRental': 'Beddel kirada',
      'createRental': 'Abuur kiro',
      'rentalCreated': 'Kirada waa la abuuray',
      'rentalUpdated': 'Kirada waa la cusboonaysiiyay',
      'deleteRental': 'Tir kirada',
      'deleteRentalConfirm':
          'Taani waxay si joogto ah uga saari doontaa kirada. Lama rogi karo.',
      'markUnavailable': 'Diyaar maaha',
      'markAvailable': 'Diyaar',
      'rentalName': 'Magaca kirada',
      'rentalNameHint': 'Excavator CAT 320',
      'quantity': 'Tirada',
      'requiresOperator': 'U baahan operator',
      'requiresOperatorHint':
          'Dhaadhac haddii macaamilku u baahan yahay in operatorkaaga uu la socdo.',

      // Order success + tracking timeline
      'orderPlacedSubtitleOne':
          'Dalabkaagu waxa uu u socdaa iibiyaha. Waxaad helaysaa warbixin markasta oo wax is beddelo.',
      'orderPlacedSubtitleMany':
          '{n} dalab ayaa loo diray iibiyeyaasha. Waxaad helaysaa warbixin markasta oo wax is beddelo.',
      'orderNumbers': 'Lambarrada dalabka',
      'amountCharged': 'Lacagta la bixiyay',
      'estimatedDelivery': 'Keenista la saadaalinayo',
      'whatHappensNext': 'Maxaa xiga?',
      'nextStepSmsTitle': 'Fariin ayaan kuu soo dirnaa',
      'nextStepSmsBody':
          'SMS ayaa xaqiijin kuu sameynaya marka iibiyuhu aqbalo dalabka.',
      'nextStepPackedTitle': 'Iibiyuhu wuu ku soo xirayaa',
      'nextStepPackedBody':
          'Iibiyuhu alaabta wuu diyaariyaa oo uu u gudbiyaa darawalka.',
      'nextStepTrackTitle': 'Raac ilaa goobta',
      'nextStepTrackBody':
          'Eeg sida darawalku uga guurayo dukaanka ilaa goobta.',
      'trackOrder': 'Raac dalabka',
      'continueShopping': 'Sii iibso',
      'orderProgress': 'Horumarka dalabka',
      'timelinePlaced': 'Dalabka waa la diray',
      'timelineConfirmed': 'Iibiyuhu wuu xaqiijiyay',
      'timelineProcessing': 'Diyaarin',
      'timelineShipping': 'Keenid',
      'timelineDelivered': 'La keenay goobta',
      'timelineNow': 'HADDA',
      'timelineCancelled': 'Dalabka waa la joojiyay',
      'timelineCancelledHint':
          'Dalabka waa la joojiyay. Lacagta la bixiyay waa laguu soo celin doonaa.',
      'timelineRefunded': 'Dalabka waa la soo celiyay',
      'timelineRefundedHint':
          'Lacagta waa la soo celiyay. La xidhiidh taageerada haddii aadan helin.',

      // Reviews
      'reviews': 'Qiimeyn',
      'noReviewsYet': 'Weli qiimeyn ma jiro. Noqo mid ugu horeeya!',
      'moreReviews': 'qiimeyn kale',
      'writeReview': 'Qoro qiimeyn',
      'reviewingItem': 'Waxaad qiimaynaysaa',
      'howWouldYouRate': 'Sideed u qiimeyn lahayd alaabtan?',
      'reviewTitle': 'Cinwaan (ikhtiyaari)',
      'reviewTitleHint': 'Qiimo wacan, keenid dhakhso ah',
      'reviewComment': 'Faallo (ikhtiyaari)',
      'reviewCommentHint': 'U sheeg dadka kale khibradaada…',
      'submitReview': 'Dir qiimeynta',
      'submitting': 'Dirayaa…',
      'reviewSubmitted': 'Mahadsanid — qiimeyntaada waa la dhejiyay',
      'shopReply': 'Jawaabta dukaanka',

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

      // Search
      'searchTitle': 'Raadi',
      'searchStartHint': 'Raadi sumud, bir, qalab, ama alaab kale',
      'searchEmptyPrompt':
          'Qor magac si aad u hesho alaabta, qalabka, ama mashiinada suuqyada oo dhan.',
      'searchNoResults': 'Wax lama helin',
      'searchNoResultsBody':
          'Isku day eray kale, ka saar shaandhooyinka, ama ballaari qiimaha.',
      'filters': 'Shaandhooyin',
      'filterCategory': 'Qeybta',
      'filterPrice': 'Kala-duwanaanshaha qiimaha (\$)',
      'filterSort': 'Ku kala sooc',
      'filterClear': 'Nadiifi dhammaan',
      'filterApply': 'Dabaq',
      'sortNewest': 'Kuwa cusub',
      'sortPriceAsc': 'Qiimo: Yar → Weyn',
      'sortPriceDesc': 'Qiimo: Weyn → Yar',
      'sortNameAsc': 'Magaca (A-Z)',
      'priceAny': 'Dhammaan',
      'resultsCount': 'natiijo',
      'activeFilters': 'Shaandhooyinka firfircoon',

      // Orders
      'yourOrders': 'Dalbashooyinkaaga',
      'ordersEmpty': 'Dalbasho weli ma jirto',
      'ordersEmptyBody':
          'Dalbashooyinkaaga halkan ayay ka muuqan doonaan markaad iibsato.',
      'orderDetails': 'Faahfaahinta Dalbashada',
      'orderItems': 'Alaabta Dalbashada',
      'deliveryAddress': 'Cinwaanka Keenista',
      'paymentMethod': 'Qaabka Lacag Bixinta',
      'orderSummary': 'Soo koobida Dalbashada',
      'placedOn': 'La diray',
      'cancelOrder': 'Jooji Dalbashada',
      'cancelReason': 'Sababta jooj-inta',
      'cancelConfirm': 'Jooji dalbashadaan?',
      'cancelConfirmBody':
          'Iibiyaha waa la ogeysiin doonaa. Taan laguma soo celin karo.',
      'statusPending': 'La sugayaa',
      'statusConfirmed': 'La xaqiijiyay',
      'statusProcessing': 'La diyaarinayaa',
      'statusShipping': 'La soo diray',
      'statusDelivered': 'La gaadhay',
      'statusCancelled': 'La joojiyay',
      'statusRefunded': 'La soo celiyay',
      'payPending': 'Lacag bixin sugaya',
      'payPaid': 'La bixiyay',
      'payFailed': 'Lacag bixin fashilantay',
      'payRefunded': 'La soo celiyay',

      // Register / OTP
      'createAccount': 'Samee akoon',
      'registerSubtitle':
          'Ku biir IDILSAN si aad u iibsato alaabta dhismaha, u kiraysato qalab, iyo u raacdo gaadiidka.',
      'fullName': 'Magaca buuxa',
      'namePlaceholder': 'Maxamed Cali',
      'choosePassword': 'Dooro furaha sirta',
      'register': 'Diiwaangeli',
      'registering': 'La abuurayaa…',
      'haveAccount': 'Akoon ma leedahay?',
      'signInLink': 'Soo gal',
      'noAccount': 'Akoon ma lihid?',
      'registerLink': 'Diiwaangeli',
      'verifyTitle': 'Xaqiiji talifankaaga',
      'verifySubtitle': 'Waxaan u dirnay kod 6-god ah',
      'verifyHint': 'Gali kodka 6-godka ah',
      'verify': 'Xaqiiji',
      'verifying': 'La xaqiijinayaa…',
      'devOtp':
          'Kod horumarinta (iska deyn — ciyaarta runta ah SMS ayaa loo soo dirayaa)',

      // Rental Booking
      'rentalBooking': 'Qorsheynta Kirada',
      'pickDates': 'Dooro taariikhaha',
      'startDate': 'Bilaw',
      'endDate': 'Dhammaad',
      'durationDays': 'Muddada',
      'daysWord': 'maalin',
      'estCost': 'Qiimaha la qiyaasay',
      'perDay': '/ maalin',
      'addDeposit': 'Deebaaji la soo celin',
      'grandTotal': 'Isugeynta Guud',
      'confirmBooking': 'Xaqiiji qorsheynta',

      // Addresses
      'myAddresses': 'Cinwaanadayda',
      'addAddress': 'Ku dar Cinwaan',
      'addressesEmpty': 'Cinwaan la keyday ma jirto',
      'addressesEmptyBody':
          'Ku dar cinwaan si dalbashada loo ogaado halka la gaadhsiin doono.',
      'addressLabel': 'Magac (tus. Guriga, Site)',
      'addressCity': 'Magaalada',
      'addressDistrict': 'Degmada',
      'addressStreet': 'Jidka',
      'addressLandmark': 'Calaamadaha dhow',
      'setDefault': 'U dhig mid caadi ah',
      'defaultAddress': 'Caadi',
      'save': 'Keyd',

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
