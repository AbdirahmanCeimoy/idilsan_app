class OrderItemModel {
  final String id;
  final String productId;
  final String productName;
  final double unitPrice;
  final int quantity;
  final double subtotal;

  const OrderItemModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> j) {
    double toDbl(dynamic v) =>
        v == null ? 0 : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0);
    return OrderItemModel(
      id: j['id'] as String,
      productId: j['product_id'] as String,
      productName: j['product_name'] as String,
      unitPrice: toDbl(j['unit_price']),
      quantity: (j['quantity'] as num).toInt(),
      subtotal: toDbl(j['subtotal']),
    );
  }
}

class OrderModel {
  final String id;
  final String orderNumber;
  final String customerId;
  final String shopId;
  final String? shopName;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final String status;
  final String paymentStatus;
  final String? paymentMethod;
  final String? deliveryAddressId;
  final String? notes;
  final DateTime createdAt;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.shopId,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    required this.status,
    required this.paymentStatus,
    required this.createdAt,
    required this.items,
    this.shopName,
    this.paymentMethod,
    this.deliveryAddressId,
    this.notes,
  });

  factory OrderModel.fromJson(Map<String, dynamic> j) {
    double toDbl(dynamic v) =>
        v == null ? 0 : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0);
    final itemsList = (j['items'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    return OrderModel(
      id: j['id'] as String,
      orderNumber: j['order_number'] as String,
      customerId: j['customer_id'] as String,
      shopId: j['shop_id'] as String,
      shopName: j['shop_name'] as String?,
      subtotal: toDbl(j['subtotal']),
      deliveryFee: toDbl(j['delivery_fee']),
      discount: toDbl(j['discount']),
      total: toDbl(j['total']),
      status: j['status'] as String,
      paymentStatus: j['payment_status'] as String,
      paymentMethod: j['payment_method'] as String?,
      deliveryAddressId: j['delivery_address_id'] as String?,
      notes: j['notes'] as String?,
      createdAt: DateTime.parse(j['created_at'] as String),
      items: itemsList.map(OrderItemModel.fromJson).toList(),
    );
  }
}
