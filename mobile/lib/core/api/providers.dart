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
import '../../features/orders/data/order_repository.dart';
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

final myAddressesProvider = FutureProvider<List<AddressModel>>((ref) {
  return ref.watch(addressRepoProvider).list();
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
      );
});

final rentalItemsProvider = FutureProvider<List<RentalItemModel>>((ref) {
  return ref.watch(catalogRepoProvider).rentalItems();
});

class ProductQuery {
  final int page;
  final int limit;
  final String? categoryId;
  final String? search;
  const ProductQuery({
    this.page = 1,
    this.limit = 20,
    this.categoryId,
    this.search,
  });

  @override
  bool operator ==(Object other) =>
      other is ProductQuery &&
      other.page == page &&
      other.limit == limit &&
      other.categoryId == categoryId &&
      other.search == search;

  @override
  int get hashCode => Object.hash(page, limit, categoryId, search);
}

typedef _ProductQuery = ProductQuery;
