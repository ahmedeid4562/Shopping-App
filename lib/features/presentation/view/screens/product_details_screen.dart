import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/model/product_model.dart';
import '../../view_model/cart_cubit.dart';

class ProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailsScreen({
    super.key,
    required this.product,
  });

  static const Color primaryColor = Color(0xFF385CF2);

  @override
  State<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _currentImageIndex = 0;
  int _selectedVariantIndex = 0;

  String? _selectedSize;

  bool _isAddingToCart = false;

  ProductVariant? get _selectedVariant {
    if (widget.product.variants.isEmpty) return null;

    return widget.product.variants[_selectedVariantIndex];
  }

  List<String> get _currentImages {
    final variant = _selectedVariant;

    if (variant != null && variant.images.isNotEmpty) {
      return variant.images;
    }

    if (widget.product.image.isNotEmpty) {
      return [widget.product.image];
    }

    return widget.product.allImages;
  }

  int get _availableStock {
    final variant = _selectedVariant;

    if (variant == null) {
      return widget.product.quantity;
    }

    if (variant.sizes.isNotEmpty) {
      if (_selectedSize == null) return 0;

      final size = variant.sizes.where(
        (item) => item.name == _selectedSize,
      );

      if (size.isEmpty) return 0;

      return size.first.quantity;
    }

    return variant.totalStock > 0
        ? variant.totalStock
        : widget.product.quantity;
  }

  @override
  void initState() {
    super.initState();

    if (widget.product.variants.isNotEmpty) {
      final availableIndex = widget.product.variants.indexWhere(
        (variant) => variant.totalStock > 0,
      );

      if (availableIndex != -1) {
        _selectedVariantIndex = availableIndex;
      }

      _updateDefaultSize();
    }
  }

  void _updateDefaultSize() {
    final variant = _selectedVariant;

    if (variant == null || variant.sizes.isEmpty) {
      _selectedSize = null;
      return;
    }

    final availableSize = variant.sizes.firstWhere(
      (size) => size.quantity > 0,
      orElse: () => variant.sizes.first,
    );

    _selectedSize = availableSize.name;
  }

  void _selectVariant(int index) {
    setState(() {
      _selectedVariantIndex = index;
      _currentImageIndex = 0;
      _updateDefaultSize();
    });
  }

  void _selectSize(String size) {
    setState(() {
      _selectedSize = size;
    });
  }

  Future<void> _addToCart() async {
    if (_isAddingToCart) return;

    final variant = _selectedVariant;

    if (variant != null && variant.sizes.isNotEmpty && _selectedSize == null) {
      _showMessage('Please select a size', Colors.orange);
      return;
    }

    if (_availableStock <= 0) {
      _showMessage('This option is out of stock', Colors.red);
      return;
    }

    setState(() => _isAddingToCart = true);

    try {
      final selectedProduct = widget.product.copyWith(
        image: variant != null && variant.images.isNotEmpty
            ? variant.images.first
            : widget.product.image,
        quantity: 1,
        selectedColorName: variant?.colorName ?? '',
        selectedColorHex: variant?.colorHex ?? '',
        selectedSize: _selectedSize ?? '',
        availableStock: _availableStock,
      );

      await context.read<CartCubit>().addToCart(selectedProduct);

      if (!mounted) return;

      final l = AppLocalizations.of(context)!;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.productAddedToCart(widget.product.title)),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      _showMessage('Failed to add product to cart', Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isAddingToCart = false);
      }
    }
  }

  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
  }

  Color _parseColor(String hex) {
    try {
      final value = hex.replaceAll('#', '');

      return Color(
        int.parse('FF$value', radix: 16),
      );
    } catch (_) {
      return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = AppLocalizations.of(context)!;

    final product = widget.product;
    final productImages = _currentImages;
    final variant = _selectedVariant;

    final hasSizes = variant != null && variant.sizes.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.productDetails,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: 300,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: productImages.isEmpty
                      ? const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            size: 60,
                            color: Colors.grey,
                          ),
                        )
                      : PageView.builder(
                          key: ValueKey(_selectedVariantIndex),
                          itemCount: productImages.length,
                          onPageChanged: (index) {
                            setState(() {
                              _currentImageIndex = index;
                            });
                          },
                          itemBuilder: (context, index) {
                            return CachedNetworkImage(
                              imageUrl: productImages[index],
                              fit: BoxFit.contain,
                              placeholder: (_, _) => const Center(
                                child: CircularProgressIndicator(
                                  color: ProductDetailsScreen.primaryColor,
                                ),
                              ),
                              errorWidget: (_, _, _) => const Icon(
                                Icons.image_not_supported_outlined,
                                size: 60,
                                color: Colors.grey,
                              ),
                            );
                          },
                        ),
                ),
              ),
              if (productImages.length > 1) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(productImages.length, (index) {
                    final selected = _currentImageIndex == index;

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: selected ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: selected
                            ? ProductDetailsScreen.primaryColor
                            : colors.outlineVariant,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                product.category.toUpperCase(),
                style: const TextStyle(
                  color: ProductDetailsScreen.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                product.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 22),
                  const SizedBox(width: 5),
                  Text(
                    product.rating.toStringAsFixed(1),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (product.ratingCount > 0) ...[
                    const SizedBox(width: 5),
                    Text(
                      '(${product.ratingCount} ${l.reviews})',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              Text(
                '\$${product.price.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: ProductDetailsScreen.primaryColor,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (product.variants.isNotEmpty) ...[
                const SizedBox(height: 28),
                Text(
                  'Choose Color',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  children: List.generate(
                    product.variants.length,
                    (index) {
                      final item = product.variants[index];
                      final selected = index == _selectedVariantIndex;

                      return GestureDetector(
                        onTap: () => _selectVariant(index),
                        child: Column(
                          children: [
                            Container(
                              width: 43,
                              height: 43,
                              decoration: BoxDecoration(
                                color: _parseColor(item.colorHex),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? ProductDetailsScreen.primaryColor
                                      : colors.outlineVariant,
                                  width: selected ? 3 : 1,
                                ),
                              ),
                              child: selected
                                  ? Icon(
                                      Icons.check,
                                      color: _parseColor(item.colorHex)
                                                  .computeLuminance() >
                                              0.5
                                          ? Colors.black
                                          : Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.colorName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
              if (hasSizes) ...[
                const SizedBox(height: 28),
                Text(
                  'Choose Size',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: variant.sizes.map((size) {
                    final selected = _selectedSize == size.name;
                    final available = size.quantity > 0;

                    return ChoiceChip(
                      label: Text(
                        available
                            ? '${size.name} (${size.quantity})'
                            : '${size.name} (Sold out)',
                      ),
                      selected: selected,
                      onSelected: available
                          ? (_) => _selectSize(size.name)
                          : null,
                      selectedColor:
                          ProductDetailsScreen.primaryColor.withValues(
                        alpha: 0.15,
                      ),
                      labelStyle: TextStyle(
                        color: !available
                            ? Colors.grey
                            : selected
                                ? ProductDetailsScreen.primaryColor
                                : colors.onSurface,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 20),
              if (variant != null || product.variants.isEmpty)
                Text(
                  _availableStock > 0
                      ? 'Available quantity: $_availableStock'
                      : 'Out of stock',
                  style: TextStyle(
                    color: _availableStock > 0
                        ? Colors.green
                        : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              const SizedBox(height: 28),
              Text(
                l.description,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                product.description,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: _isAddingToCart || _availableStock <= 0
                      ? null
                      : _addToCart,
                  icon: _isAddingToCart
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.shopping_cart_outlined),
                  label: Text(
                    _availableStock <= 0
                        ? 'Out of stock'
                        : _isAddingToCart
                            ? l.loading
                            : l.addToCart,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ProductDetailsScreen.primaryColor,
                    disabledBackgroundColor: Colors.grey,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}