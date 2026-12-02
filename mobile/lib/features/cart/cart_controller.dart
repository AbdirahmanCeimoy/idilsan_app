import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/providers.dart';
import 'data/cart_model.dart';

/// Holds the current cart. Starts empty, hydrates on first `refresh()`.
class CartState {
  final CartView cart;
  final bool loading;
  final String? error;
  const CartState({
    required this.cart,
    this.loading = false,
    this.error,
  });

  CartState copyWith({
    CartView? cart,
    bool? loading,
    String? error,
  }) =>
      CartState(
        cart: cart ?? this.cart,
        loading: loading ?? this.loading,
        error: error,
      );

  int get itemCount => cart.itemCount;
}

class CartController extends StateNotifier<CartState> {
  CartController(this._ref)
      : super(const CartState(cart: CartView.empty));
  final Ref _ref;

  Future<void> refresh() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final cart = await _ref.read(cartRepoProvider).getCart();
      state = CartState(cart: cart);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> addProduct(String productId, int quantity) async {
    try {
      await _ref.read(cartRepoProvider).addProduct(productId, quantity);
      await refresh();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  Future<void> addRental({
    required String rentalItemId,
    required int quantity,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      await _ref.read(cartRepoProvider).addRental(
            rentalItemId: rentalItemId,
            quantity: quantity,
            startDate: startDate,
            endDate: endDate,
          );
      await refresh();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  Future<void> updateItem(String itemId, {int? quantity}) async {
    await _ref.read(cartRepoProvider).updateItem(itemId, quantity: quantity);
    await refresh();
  }

  Future<void> removeItem(String itemId) async {
    await _ref.read(cartRepoProvider).removeItem(itemId);
    await refresh();
  }

  Future<void> clear() async {
    await _ref.read(cartRepoProvider).clear();
    await refresh();
  }
}

final cartControllerProvider =
    StateNotifierProvider<CartController, CartState>(
  (ref) => CartController(ref),
);
