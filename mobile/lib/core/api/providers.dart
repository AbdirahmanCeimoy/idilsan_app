import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/addresses/data/address_model.dart';
import '../../features/addresses/data/address_repository.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/cart/data/cart_repository.dart';
import '../../features/catalog/data/catalog_repository.dart';
import '../../features/catalog/data/category_model.dart';
import '../../features/catalog/data/product_model.dart';
import '../../features/catalog/data/rental_item_model.dart';
import '../../features/notifications/data/notification_model.dart';
import '../../features/notifications/data/notification_repository.dart';
import '../../features/orders/data/order_model.dart';
import '../../features/orders/data/order_repository.dart';
import '../../features/reviews/data/review_model.dart';
import '../../features/reviews/data/review_repository.dart';
import '../../features/shops/data/shop_model.dart';
import '../../features/shops/data/shop_repository.dart';
import '../../features/uploads/data/upload_repository.dart';
import 'api_client.dart';
import 'auth_storage.dart';

/// A one-time SharedPreferences future, overridden in main.dart after
/// SharedPreferences.getInstance() returns at startup.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (_) => throw UnimplementedError('override in ProviderScope'),
);

final authStorageProvider = Provider<AuthStorage>(
  (ref) => AuthStorage(ref.watch(sharedPrefsProvider)),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(authStorageProvider)),
);

final authRepoProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(authStorageProvider),
  ),
);

final catalogRepoProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(apiClientProvider)),
);

final cartRepoProvider = Provider<CartRepository>(
  (ref) => CartRepository(ref.watch(apiClientProvider)),
);

final addressRepoProvider = Provider<AddressRepository>(
  (ref) => AddressRepository(ref.watch(apiClientProvider)),
);

final orderRepoProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(apiClientProvider)),
);

final notificationRepoProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(apiClientProvider)),
);

final shopRepoProvider = Provider<ShopRepository>(
  (ref) => ShopRepository(ref.watch(apiClientProvider)),
);

final reviewRepoProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepository(ref.watch(apiClientProvider)),
);

final uploadRepoProvider = Provider<UploadRepository>(
  (ref) => UploadRepository(ref.watch(apiClientProvider)),
);

// ============================================================
// Reviews
// ============================================================

final productReviewsProvider =
    FutureProvider.family<List<ReviewModel>, String>((ref, productId) {
  return ref.watch(reviewRepoProvider).list(productId: productId, limit: 20);
});

final rentalItemReviewsProvider =
    FutureProvider.family<List<ReviewModel>, String>((ref, rentalItemId) {
  return ref
      .watch(reviewRepoProvider)
      .list(rentalItemId: rentalItemId, limit: 20);
});

final myReviewsProvider = FutureProvider<List<ReviewModel>>((ref) {
  return ref.watch(reviewRepoProvider).listMine(limit: 50);
});

// ============================================================
// Vendor
// ============================================================

/// Current vendor's shop. Errors if the signed-in user has none.
final myShopProvider = FutureProvider<ShopModel>((ref) {
  return ref.watch(shopRepoProvider).getMine();
});

/// Vendor view of orders — backend auto-filters by shop_id via JWT role.
final vendorOrdersProvider =
    FutureProvider<List<OrderModel>>((ref) {
  return ref.watch(orderRepoProvider).list(limit: 50);
});

/// Vendor's own products.
final myProductsProvider = FutureProvider<List<ProductModel>>((ref) {
  return ref.watch(catalogRepoProvider).myProducts(limit: 100);
});

/// Vendor's own rental items.
final myRentalsProvider = FutureProvider<List<RentalItemModel>>((ref) {
  return ref.watch(catalogRepoProvider).myRentalItems(limit: 100);
});

// ============================================================
// Shops
// ============================================================

final shopDetailProvider =
    FutureProvider.family<ShopModel, String>((ref, id) {
  return ref.watch(shopRepoProvider).getById(id);
});

final shopProductsProvider =
    FutureProvider.family<List<ProductModel>, String>((ref, shopId) {
  return ref.watch(shopRepoProvider).productsByShop(shopId, limit: 50);
});

final shopRentalsProvider =
    FutureProvider.family<List<RentalItemModel>, String>((ref, shopId) {
  return ref.watch(shopRepoProvider).rentalsByShop(shopId, limit: 50);
});

final myAddressesProvider = FutureProvider<List<AddressModel>>((ref) {
  return ref.watch(addressRepoProvider).list();
});

// ============================================================
// Notifications
// ============================================================

/// Filter on the notifications screen: null = all, otherwise a specific type.
final notificationFilterProvider = StateProvider<NotificationType?>((_) => null);

final notificationsProvider =
    FutureProvider<List<NotificationModel>>((ref) async {
  final filter = ref.watch(notificationFilterProvider);
  return ref.watch(notificationRepoProvider).list(
        limit: 50,
        type: filter,
      );
});

final notificationsUnreadCountProvider =
    FutureProvider<int>((ref) async {
  return ref.watch(notificationRepoProvider).unreadCount();
});

// ============================================================
// Catalog data
// ============================================================

final categoriesProvider =
    FutureProvider.family<List<CategoryModel>, String?>((ref, type) async {
  return ref.watch(catalogRepoProvider).categories(type: type);
});

final productsProvider =
    FutureProvider.family<List<ProductModel>, _ProductQuery>(
        (ref, q) async {
  return ref.watch(catalogRepoProvider).products(
        page: q.page,
        limit: q.limit,
        categoryId: q.categoryId,
        search: q.search,
        minPrice: q.minPrice,
        maxPrice: q.maxPrice,
      );
});

final rentalItemsProvider = FutureProvider<List<RentalItemModel>>((ref) {
  return ref.watch(catalogRepoProvider).rentalItems();
});

// ============================================================
// Orders
// ============================================================

final myOrdersProvider = FutureProvider<List<OrderModel>>((ref) {
  return ref.watch(orderRepoProvider).list(limit: 50);
});

final orderDetailProvider =
    FutureProvider.family<OrderModel, String>((ref, id) {
  return ref.watch(orderRepoProvider).getById(id);
});

/// Sort options applied client-side after products are fetched.
enum ProductSort { newest, priceAsc, priceDesc, nameAsc }

class ProductQuery {
  final int page;
  final int limit;
  final String? categoryId;
  final String? search;
  final double? minPrice;
  final double? maxPrice;
  const ProductQuery({
    this.page = 1,
    this.limit = 20,
    this.categoryId,
    this.search,
    this.minPrice,
    this.maxPrice,
  });

  @override
  bool operator ==(Object other) =>
      other is ProductQuery &&
      other.page == page &&
      other.limit == limit &&
      other.categoryId == categoryId &&
      other.search == search &&
      other.minPrice == minPrice &&
      other.maxPrice == maxPrice;

  @override
  int get hashCode =>
      Object.hash(page, limit, categoryId, search, minPrice, maxPrice);
}

typedef _ProductQuery = ProductQuery;
