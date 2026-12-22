import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/features/presentation/view/widgets/app_ui.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/api/auth_api.dart';
import '../../view_model/home_cubit.dart';
import '../../view_model/home_state.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';

class ShopHomeScreen extends StatelessWidget {
  const ShopHomeScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
      create: (_) => HomeCubit()..getProducts(), child: const _ShopHomeView());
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.logoutFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.appTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
        scrolledUnderElevation: 0,
        actions: [
          IconButton.filledTonal(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const CartScreen())),
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: l.myCart,
          ),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: l.logout),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state is HomeLoading || state is HomeInitial) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryColor));
          }
          if (state is HomeError) return _buildError(context, l);
          if (state is! HomeSuccess) return const SizedBox.shrink();

          final categories = state.products
              .map((p) => p.category)
              .where((c) => c.isNotEmpty)
              .toSet()
              .toList()
            ..sort();
          final selected = categories.contains(_selectedCategory) ? _selectedCategory : null;
          final query = _searchQuery.trim().toLowerCase();
          final products = state.products
              .where((p) =>
                  (selected == null || p.category == selected) &&
                  p.title.toLowerCase().contains(query))
              .toList();

          return RefreshIndicator(
            onRefresh: () => context.read<HomeCubit>().refreshProducts(),
            color: AppColors.primaryColor,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: _buildHeader(l, categories, selected, products.length)),
                if (products.isEmpty)
                  SliverFillRemaining(
                      hasScrollBody: false, child: Center(child: Text(l.noProductsFound)))
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverGrid.builder(
                      itemCount: products.length,
                      itemBuilder: (context, i) => ProductCard(product: products[i]),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 250,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        mainAxisExtent: 280,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildError(BuildContext context, AppLocalizations l) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.wifi_off_rounded, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(l.somethingWentWrong,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          AppButton(text: l.tryAgain, onPressed: () => context.read<HomeCubit>().getProducts()),
        ]),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l, List<String> categories, String? selected, int count) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final titleStyle = theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.helloShopper(AuthApi().currentUser?.displayName ?? l.shopper),
              style: theme.textTheme.titleMedium?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(l.findYourStyle,
              style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: appInput(context,
                hint: l.searchProductsHint,
                icon: Icons.search,
                suffix: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        })),
          ),
          const SizedBox(height: 20),
          AppBanner(title: l.discoverYourStyle, subtitle: l.exploreLatestFashion),
          const SizedBox(height: 26),
          Text(l.categories, style: titleStyle),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final String? category in [null, ...categories])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(category == null
                        ? l.all
                        : category[0].toUpperCase() + category.substring(1)),
                    selected: selected == category,
                    showCheckmark: false,
                    selectedColor: AppColors.primaryColor,
                    shape: const StadiumBorder(),
                    labelStyle: TextStyle(
                        color: selected == category ? Colors.white : colors.onSurface,
                        fontWeight: FontWeight.w600),
                    onSelected: (_) => setState(() => _selectedCategory = category),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 22),
          Row(children: [
            Expanded(child: Text(l.featuredProducts, style: titleStyle)),
            Text(l.itemCount(count), style: TextStyle(color: colors.onSurfaceVariant)),
          ]),
        ],
      ),
    );
  }
}