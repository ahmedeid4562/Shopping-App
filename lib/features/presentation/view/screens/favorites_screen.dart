import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/api/favorite_api.dart';
import '../../../data/model/product_model.dart';
import '../widgets/product_card.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  // الـ stream بيتعمل مرة واحدة مش مع كل build
  late Stream<List<ProductModel>> _favorites = FavoriteApi().watchFavorites();

  void _retry() {
    setState(() => _favorites = FavoriteApi().watchFavorites());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l.myFavorites), centerTitle: true),
      body: StreamBuilder<List<ProductModel>>(
        stream: _favorites,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryColor),
            );
          }

          if (snapshot.hasError) {
            return _buildMessage(
              Icons.error_outline,
              l.failedToLoadFavorites,
              action: ElevatedButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh),
                label: Text(l.tryAgain),
              ),
            );
          }

          final favorites = snapshot.data ?? [];

          if (favorites.isEmpty) {
            return _buildMessage(
              Icons.favorite_border,
              l.noFavoritesYet,
              subtitle: l.addProductsToFavorites,
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: favorites.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 250,
              mainAxisSpacing: 15,
              crossAxisSpacing: 15,
              mainAxisExtent: 280,
            ),
            itemBuilder: (context, index) =>
                ProductCard(product: favorites[index]),
          );
        },
      ),
    );
  }

  Widget _buildMessage(
    IconData icon,
    String title, {
    String? subtitle,
    Widget? action,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            CircleAvatar(
              radius: 55,
              backgroundColor: AppColors.primaryColor.withValues(alpha: 0.1),
              child: Icon(icon, size: 55, color: AppColors.primaryColor),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant, height: 1.5),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action],
          ],
        ),
      ),
    );
  }
}