import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import 'data/wishlist_storage.dart';

class WishlistState {
  final Set<String> productIds;
  final Set<String> rentalIds;
  const WishlistState({
    this.productIds = const {},
    this.rentalIds = const {},
  });

  int get total => productIds.length + rentalIds.length;

  bool hasProduct(String id) => productIds.contains(id);
  bool hasRental(String id) => rentalIds.contains(id);

  WishlistState copyWith({Set<String>? productIds, Set<String>? rentalIds}) =>
      WishlistState(
        productIds: productIds ?? this.productIds,
        rentalIds: rentalIds ?? this.rentalIds,
      );
}

class WishlistController extends StateNotifier<WishlistState> {
  WishlistController(this._storage)
      : super(WishlistState(
          productIds: _storage.readProducts(),
          rentalIds: _storage.readRentals(),
        ));

  final WishlistStorage _storage;

  Future<void> toggleProduct(String id) async {
    final next = {...state.productIds};
    if (!next.add(id)) next.remove(id);
    state = state.copyWith(productIds: next);
    await _storage.writeProducts(next);
  }

  Future<void> toggleRental(String id) async {
    final next = {...state.rentalIds};
    if (!next.add(id)) next.remove(id);
    state = state.copyWith(rentalIds: next);
    await _storage.writeRentals(next);
  }

  Future<void> removeProduct(String id) async {
    final next = {...state.productIds}..remove(id);
    state = state.copyWith(productIds: next);
    await _storage.writeProducts(next);
  }

  Future<void> removeRental(String id) async {
    final next = {...state.rentalIds}..remove(id);
    state = state.copyWith(rentalIds: next);
    await _storage.writeRentals(next);
  }

  Future<void> clear() async {
    state = const WishlistState();
    await _storage.clear();
  }
}

final wishlistStorageProvider = Provider<WishlistStorage>(
  (ref) => WishlistStorage(ref.watch(sharedPrefsProvider)),
);

final wishlistControllerProvider =
    StateNotifierProvider<WishlistController, WishlistState>(
  (ref) => WishlistController(ref.watch(wishlistStorageProvider)),
);
