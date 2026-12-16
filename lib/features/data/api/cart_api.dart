import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/product_model.dart';

class CartApi {
  static const String _cartKey = 'shopping_cart';

  String _getProductKey(ProductModel product) {
    final productId =
        product.firestoreId?.isNotEmpty == true
        ? product.firestoreId!
        : product.id.toString();

    return '$productId|${product.selectedColorName}|${product.selectedSize}';
  }

  int _getStockLimit(ProductModel product) {
    if (product.availableStock >= 0) {
      return product.availableStock;
    }

    if (product.hasVariants) {
      if (product.selectedColorName.isNotEmpty) {
        final variant = product.variants.firstWhere(
          (item) => item.colorName == product.selectedColorName,
          orElse: () => product.variants.first,
        );

        if (product.selectedSize.isNotEmpty) {
          final size = variant.sizes.where(
            (item) => item.name == product.selectedSize,
          );

          if (size.isNotEmpty) {
            return size.first.quantity;
          }
        }

        if (variant.sizes.isNotEmpty) {
          return variant.totalStock;
        }
      }

      return product.totalStock;
    }

    return product.quantity;
  }

  Future<List<ProductModel>> getCart() async {
    final prefs = await SharedPreferences.getInstance();

    final cartData = prefs.getStringList(_cartKey) ?? [];

    final products = <ProductModel>[];

    for (final item in cartData) {
      try {
        final json = jsonDecode(item) as Map<String, dynamic>;
        products.add(ProductModel.fromJson(json));
      } catch (_) {
        continue;
      }
    }

    return products;
  }

  Future<void> _saveCart(List<ProductModel> products) async {
    final prefs = await SharedPreferences.getInstance();

    final cartData = products
        .map((product) => jsonEncode(product.toJson()))
        .toList();

    await prefs.setStringList(_cartKey, cartData);
  }

  Future<void> addToCart(ProductModel product) async {
    final cart = await getCart();

    final productKey = _getProductKey(product);

    final index = cart.indexWhere(
      (item) => _getProductKey(item) == productKey,
    );

    final stockLimit = _getStockLimit(product);

    if (stockLimit <= 0) {
      throw Exception('This product is out of stock');
    }

    if (index != -1) {
      final currentProduct = cart[index];

      final newQuantity = currentProduct.quantity + product.quantity;

      cart[index] = currentProduct.copyWith(
        quantity: newQuantity.clamp(1, stockLimit),
        availableStock: stockLimit,
      );
    } else {
      cart.add(
        product.copyWith(
          quantity: product.quantity.clamp(1, stockLimit),
          availableStock: stockLimit,
        ),
      );
    }

    await _saveCart(cart);
  }

  Future<void> updateQuantity(ProductModel product, int quantity) async {
    final cart = await getCart();

    final productKey = _getProductKey(product);

    final index = cart.indexWhere(
      (item) => _getProductKey(item) == productKey,
    );

    if (index == -1) return;

    if (quantity <= 0) {
      cart.removeAt(index);
    } else {
      final stockLimit = _getStockLimit(cart[index]);

      cart[index] = cart[index].copyWith(
        quantity: quantity.clamp(1, stockLimit),
      );
    }

    await _saveCart(cart);
  }

  Future<void> increaseQuantity(ProductModel product) async {
    final stockLimit = _getStockLimit(product);

    if (product.quantity >= stockLimit) return;

    await updateQuantity(product, product.quantity + 1);
  }

  Future<void> decreaseQuantity(ProductModel product) async {
    await updateQuantity(product, product.quantity - 1);
  }

  Future<void> removeProduct(ProductModel product) async {
    final cart = await getCart();

    final productKey = _getProductKey(product);

    cart.removeWhere(
      (item) => _getProductKey(item) == productKey,
    );

    await _saveCart(cart);
  }

  Future<void> removeFromCart(int productId) async {
    final cart = await getCart();

    cart.removeWhere((product) => product.id == productId);

    await _saveCart(cart);
  }

  Future<void> removeFromCartByFirestoreId(String firestoreId) async {
    final cart = await getCart();

    cart.removeWhere(
      (product) => product.firestoreId == firestoreId,
    );

    await _saveCart(cart);
  }

  Future<void> clearCart() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_cartKey);
  }
}