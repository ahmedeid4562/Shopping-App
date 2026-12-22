import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/features/presentation/view/widgets/app_ui.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/model/product_model.dart';
import '../../view_model/cart_cubit.dart';
import '../../view_model/cart_state.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  static const Color primaryColor = AppColors.primaryColor;

  Color _parseColor(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.myCart,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          BlocBuilder<CartCubit, CartState>(
            builder: (context, state) {
              if (state is! CartLoaded || state.products.isEmpty) {
                return const SizedBox.shrink();
              }
              return IconButton(
                onPressed: () => _showClearConfirmation(context, l),
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: l.clearCart,
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<CartCubit, CartState>(
        builder: (context, state) {
          if (state is CartLoading || state is CartInitial) {
            return const Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          if (state is CartError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 55),
                    const SizedBox(height: 12),
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    AppButton(
                      text: l.retry,
                      onPressed: () => context.read<CartCubit>().loadCart(),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is CartLoaded) {
            if (state.products.isEmpty) return _buildEmptyCart(context, l);
            return _buildCartContent(context, state, l);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Future<void> _showClearConfirmation(
    BuildContext context,
    AppLocalizations l,
  ) async {
    final cubit = context.read<CartCubit>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.clearCart),
        content: Text(l.clearCartConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l.clearCart, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) await cubit.clearCart();
  }

  Widget _buildEmptyCart(BuildContext context, AppLocalizations l) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 58,
              backgroundColor: primaryColor.withValues(alpha: 0.1),
              child: const Icon(
                Icons.shopping_cart_outlined,
                size: 56,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l.yourCartIsEmpty,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text(
              l.emptyCartDescription,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartContent(
    BuildContext context,
    CartLoaded state,
    AppLocalizations l,
  ) {
    final theme = Theme.of(context);
    final products = state.products;

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: products.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _buildCartItem(context, products[index], l),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${l.totalAmount}\n${state.totalQuantity} ${l.items}',
                        style: TextStyle(
                          height: 1.6,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      formatEgp(state.totalPrice),
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AppButton(
                  text: l.proceedToCheckout,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCartItem(
    BuildContext context,
    ProductModel product,
    AppLocalizations l,
  ) {
    final colors = Theme.of(context).colorScheme;
    final canIncrease = product.quantity < product.stockLimit;
    final secondary = TextStyle(color: colors.onSurfaceVariant, fontSize: 12);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 90,
            height: 90,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: product.image.isEmpty
                ? const Icon(Icons.image_not_supported_outlined)
                : CachedNetworkImage(
                    imageUrl: product.image,
                    fit: BoxFit.contain,
                    placeholder: (_, _) => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    errorWidget: (_, _, _) =>
                        const Icon(Icons.image_not_supported_outlined),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                if (product.selectedColorName.isNotEmpty)
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 6,
                        backgroundColor: _parseColor(product.selectedColorHex),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(product.selectedColorName, style: secondary),
                      ),
                    ],
                  ),
                if (product.selectedSize.isNotEmpty)
                  Text(l.sizeLabel(product.selectedSize), style: secondary),
                const SizedBox(height: 6),
                Text(
                  formatEgp(product.price),
                  style: const TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _quantityButton(
                      icon: Icons.remove,
                      onPressed: () =>
                          context.read<CartCubit>().decreaseQuantity(product),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        '${product.quantity}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    _quantityButton(
                      icon: Icons.add,
                      onPressed: canIncrease
                          ? () => context
                              .read<CartCubit>()
                              .increaseQuantity(product)
                          : null,
                    ),
                  ],
                ),
                if (!canIncrease)
                  Text(
                    l.maxQuantityReached,
                    style: const TextStyle(color: Colors.orange, fontSize: 11),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => context.read<CartCubit>().removeProduct(product),
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return IconButton.filledTonal(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      visualDensity: VisualDensity.compact,
    );
  }
}