/// Shapes mirror the backend's CartView (see cart.service.ts getCart()).
class CartItemView {
  final String cartItemId;
  final String type; // 'product' | 'rental'
  final String name;
  final String? image;
  final int quantity;
  // product-only
  final double? price;
  final String? unit;
  // rental-only
  final double? dailyRate;
  final double? deposit;
  final int? days;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? depositTotal;
  // both
  final double subtotal;

  const CartItemView({
    required this.cartItemId,
    required this.type,
    required this.name,
    required this.quantity,
    required this.subtotal,
    this.image,
    this.price,
    this.unit,
    this.dailyRate,
    this.deposit,
    this.days,
    this.startDate,
    this.endDate,
    this.depositTotal,
  });

  factory CartItemView.fromJson(Map<String, dynamic> j) {
    double toDbl(dynamic v) => v == null
        ? 0
        : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0);
    DateTime? toDate(dynamic v) =>
        v == null ? null : DateTime.tryParse(v.toString());
    return CartItemView(
      cartItemId: j['cartItemId'] as String,
      type: j['type'] as String,
      name: j['name'] as String,
      image: j['image'] as String?,
      quantity: (j['quantity'] as num).toInt(),
      price: j['price'] == null ? null : toDbl(j['price']),
      unit: j['unit'] as String?,
      dailyRate: j['dailyRate'] == null ? null : toDbl(j['dailyRate']),
      deposit: j['deposit'] == null ? null : toDbl(j['deposit']),
      days: (j['days'] as num?)?.toInt(),
      startDate: toDate(j['startDate']),
      endDate: toDate(j['endDate']),
      depositTotal:
          j['depositTotal'] == null ? null : toDbl(j['depositTotal']),
      subtotal: toDbl(j['subtotal']),
    );
  }

  bool get isRental => type == 'rental';
}

class CartGroupView {
  final String shopId;
  final String shopName;
  final List<CartItemView> items;
  final double shopSubtotal;
  final double shopDeposit;

  const CartGroupView({
    required this.shopId,
    required this.shopName,
    required this.items,
    required this.shopSubtotal,
    required this.shopDeposit,
  });

  factory CartGroupView.fromJson(Map<String, dynamic> j) {
    double toDbl(dynamic v) => v == null
        ? 0
        : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0);
    return CartGroupView(
      shopId: j['shopId'] as String,
      shopName: j['shopName'] as String,
      items: (j['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(CartItemView.fromJson)
          .toList(),
      shopSubtotal: toDbl(j['shopSubtotal']),
      shopDeposit: toDbl(j['shopDeposit']),
    );
  }
}

class CartView {
  final List<CartGroupView> shops;
  final int itemCount;
  final double grandSubtotal;
  final double grandDeposit;
  final double grandTotal;

  const CartView({
    required this.shops,
    required this.itemCount,
    required this.grandSubtotal,
    required this.grandDeposit,
    required this.grandTotal,
  });

  factory CartView.fromJson(Map<String, dynamic> j) {
    double toDbl(dynamic v) => v == null
        ? 0
        : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0);
    return CartView(
      shops: (j['shops'] as List)
          .cast<Map<String, dynamic>>()
          .map(CartGroupView.fromJson)
          .toList(),
      itemCount: (j['itemCount'] as num).toInt(),
      grandSubtotal: toDbl(j['grandSubtotal']),
      grandDeposit: toDbl(j['grandDeposit']),
      grandTotal: toDbl(j['grandTotal']),
    );
  }

  static const empty = CartView(
    shops: [],
    itemCount: 0,
    grandSubtotal: 0,
    grandDeposit: 0,
    grandTotal: 0,
  );

  bool get hasProducts =>
      shops.any((g) => g.items.any((i) => !i.isRental));
  bool get hasRentals =>
      shops.any((g) => g.items.any((i) => i.isRental));
}
