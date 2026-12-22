import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/features/presentation/view/widgets/app_ui.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/model/product_model.dart';
import '../../view_model/cart_cubit.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.product});
  final ProductModel product;
  static const primaryColor = AppColors.primaryColor;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _image = 0;
  int _variantIndex = 0;
  String? _size;
  bool _adding = false;

  ProductVariant? get _variant =>
      widget.product.variants.isEmpty ? null : widget.product.variants[_variantIndex];

  List<String> get _images {
    final v = _variant;
    if (v != null && v.images.isNotEmpty) return v.images;
    if (widget.product.image.isNotEmpty) return [widget.product.image];
    return widget.product.allImages;
  }

  int get _stock {
    final v = _variant;
    if (v == null) return widget.product.quantity;
    if (v.sizes.isNotEmpty) {
      final match = v.sizes.where((s) => s.name == _size);
      return match.isEmpty ? 0 : match.first.quantity;
    }
    return v.totalStock > 0 ? v.totalStock : widget.product.quantity;
  }

  String _tr(String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  @override
  void initState() {
    super.initState();
    final i = widget.product.variants.indexWhere((v) => v.totalStock > 0);
    if (i != -1) _variantIndex = i;
    _setDefaultSize();
  }

  void _setDefaultSize() {
    final v = _variant;
    _size = v == null || v.sizes.isEmpty
        ? null
        : v.sizes.firstWhere((s) => s.quantity > 0, orElse: () => v.sizes.first).name;
  }

  Future<void> _addToCart() async {
    if (_adding || _stock <= 0) return;
    final v = _variant;
    final l = AppLocalizations.of(context)!;
    final failed = _tr('Failed to add product to cart', 'تعذر إضافة المنتج للسلة');
    setState(() => _adding = true);
    try {
      await context.read<CartCubit>().addToCart(widget.product.copyWith(
            image: v != null && v.images.isNotEmpty ? v.images.first : widget.product.image,
            quantity: 1,
            selectedColorName: v?.colorName ?? '',
            selectedColorHex: v?.colorHex ?? '',
            selectedSize: _size ?? '',
            availableStock: _stock,
          ));
      if (mounted) _message(l.productAddedToCart(widget.product.title), Colors.green);
    } catch (_) {
      if (mounted) _message(failed, Colors.red);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  void _message(String text, Color color) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: color, behavior: SnackBarBehavior.floating));

  Color _color(String hex) {
    final value = int.tryParse('FF${hex.replaceAll('#', '')}', radix: 16);
    return value == null ? Colors.grey : Color(value);
  }

  Widget _heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = AppLocalizations.of(context)!;
    final p = widget.product;
    final v = _variant;
    final images = _images;
    const broken = Icon(Icons.image_not_supported_outlined, size: 60, color: Colors.grey);

    return Scaffold(
      appBar: AppBar(title: Text(l.productDetails), centerTitle: true),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(children: [
            Text(formatPrice(p.price, isStoreProduct: p.firestoreId != null),
                style: const TextStyle(
                    color: AppColors.primaryColor, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(width: 20),
            Expanded(
              child: AppButton(
                  text: _stock > 0 ? l.addToCart : _tr('Out of stock', 'غير متوفر'),
                  loading: _adding,
                  onPressed: _stock > 0 ? _addToCart : null),
            ),
          ]),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 320,
            clipBehavior: Clip.antiAlias,
            // خلفية بيضا لأن صور المنتجات غالباً خلفيتها بيضا
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: images.isEmpty
                ? broken
                : PageView.builder(
                    key: ValueKey(_variantIndex),
                    itemCount: images.length,
                    onPageChanged: (i) => setState(() => _image = i),
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: CachedNetworkImage(
                        imageUrl: images[i],
                        fit: BoxFit.contain,
                        placeholder: (_, _) => const Center(child: CircularProgressIndicator()),
                        errorWidget: (_, _, _) => broken,
                      ),
                    ),
                  ),
          ),
          if (images.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < images.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _image == i ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: _image == i ? AppColors.primaryColor : colors.outlineVariant,
                        borderRadius: BorderRadius.circular(8)),
                  ),
              ]),
            ),
          const SizedBox(height: 20),
          Text(p.title,
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.star_rounded, color: Colors.amber),
            const SizedBox(width: 4),
            Text(p.rating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold)),
            if (p.ratingCount > 0) Text('  (${p.ratingCount} ${l.reviews})'),
            const Spacer(),
            Chip(label: Text(p.category), shape: const StadiumBorder()),
          ]),
          if (v != null) ...[
            _heading(_tr('Color', 'اللون')),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (var i = 0; i < p.variants.length; i++)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: _color(p.variants[i].colorHex)),
                  label: Text(p.variants[i].colorName),
                  selected: i == _variantIndex,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                    _variantIndex = i;
                    _image = 0;
                    _setDefaultSize();
                  }),
                ),
            ]),
          ],
          if (v != null && v.sizes.isNotEmpty) ...[
            _heading(_tr('Size', 'المقاس')),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final s in v.sizes)
                ChoiceChip(
                  label: Text(s.name),
                  selected: _size == s.name,
                  onSelected: s.quantity > 0 ? (_) => setState(() => _size = s.name) : null,
                ),
            ]),
          ],
          const SizedBox(height: 16),
          Text(
              _stock > 0
                  ? '${_tr('Available', 'المتاح')}: $_stock'
                  : _tr('Out of stock', 'غير متوفر'),
              style: TextStyle(
                  color: _stock > 0 ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
          _heading(l.description),
          Text(p.description,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.7, color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}