import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/api/auth_api.dart';
import '../../view_model/home_cubit.dart';
import '../../view_model/home_state.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';

class ShopHomeScreen extends StatelessWidget {
  const ShopHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeCubit()..getProducts(),
      child: const _ShopHomeView(),
    );
  }
}

class _ShopHomeView extends StatefulWidget {
  const _ShopHomeView();

  @override
  State<_ShopHomeView> createState() => _ShopHomeViewState();
}

class _ShopHomeViewState extends State<_ShopHomeView> {
  String? _selectedCategory; // null يعني الكل
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    final l = AppLocalizations.of(context)!;

    try {
      await AuthApi().signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.logoutFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.appTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: l.myCart,
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: l.logout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state is HomeLoading || state is HomeInitial) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryColor),
            );
          }

          if (state is HomeError) return _buildError(l);
          if (state is! HomeSuccess) return const SizedBox.shrink();

          final categories = state.products
              .map((product) => product.category)
              .where((category) => category.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

          final selected = categories.contains(_selectedCategory)
              ? _selectedCategory
              : null;
          final query = _searchQuery.trim().toLowerCase();

          final products = state.products.where((product) {
            return (selected == null || product.category == selected) &&
                product.title.toLowerCase().contains(query);
          }).toList();

          return RefreshIndicator(
            onRefresh: () => context.read<HomeCubit>().refreshProducts(),
            color: AppColors.primaryColor,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: _buildHeader(l, categories, selected, products.length),
                ),
                if (products.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: Text(l.noProductsFound)),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverGrid.builder(
                      itemCount: products.length,
                      itemBuilder: (context, index) =>
                          ProductCard(product: products[index]),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 250,
                            mainAxisSpacing: 15,
                            crossAxisSpacing: 15,
                            mainAxisExtent: 280,
                          ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 25)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildError(AppLocalizations l) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 65, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            l.somethingWentWrong,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => context.read<HomeCubit>().getProducts(),
            icon: const Icon(Icons.refresh),
            label: Text(l.tryAgain),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    AppLocalizations l,
    List<String> categories,
    String? selected,
    int count,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final titleStyle = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.bold,
    );

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.helloShopper(AuthApi().currentUser?.displayName ?? l.shopper),
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l.findYourStyle,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: l.searchProductsHint,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: colors.surfaceContainerHighest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 25),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryColor, Color(0xFF7188FF)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.newCollection,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 10),
                Text(
                  l.discoverYourStyle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l.exploreLatestFashion,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(l.categories, style: titleStyle),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final String? category in [null, ...categories])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: ChoiceChip(
                      label: Text(
                        category == null
                            ? l.all
                            : category[0].toUpperCase() + category.substring(1),
                      ),
                      selected: selected == category,
                      selectedColor: AppColors.primaryColor,
                      labelStyle: TextStyle(
                        color: selected == category
                            ? Colors.white
                            : colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        setState(() => _selectedCategory = category);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Text(l.featuredProducts, style: titleStyle)),
              Text(
                l.itemCount(count),
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}