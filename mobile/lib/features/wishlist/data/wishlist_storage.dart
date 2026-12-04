import 'package:shared_preferences/shared_preferences.dart';

/// Local-only wishlist persistence. Stores two string sets in SharedPreferences:
/// one for product ids, one for rental-item ids. No backend sync (yet).
class WishlistStorage {
  WishlistStorage(this._prefs);
  final SharedPreferences _prefs;

  static const _kProducts = 'wishlist.productIds';
  static const _kRentals = 'wishlist.rentalIds';

  Set<String> readProducts() =>
      (_prefs.getStringList(_kProducts) ?? const <String>[]).toSet();

  Set<String> readRentals() =>
      (_prefs.getStringList(_kRentals) ?? const <String>[]).toSet();

  Future<void> writeProducts(Set<String> ids) =>
      _prefs.setStringList(_kProducts, ids.toList());

  Future<void> writeRentals(Set<String> ids) =>
      _prefs.setStringList(_kRentals, ids.toList());

  Future<void> clear() async {
    await _prefs.remove(_kProducts);
    await _prefs.remove(_kRentals);
  }
}
