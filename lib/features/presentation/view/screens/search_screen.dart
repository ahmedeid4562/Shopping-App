import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/api/product_api.dart';
import '../../../data/api/admin_product_api.dart';
import '../../../data/model/product_model.dart';
import '../widgets/product_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final ProductApi _productApi = ProductApi();
  final AdminProductApi _adminProductApi = AdminProductApi();
  final TextEditingController _searchController = TextEditingController();

  late Stream<List<ProductModel>> _storeProductsStream;

  Timer? _debounce;
  List<ProductModel> _apiProducts = [];
  bool _isLoading = false;
  bool _hasFailed = false;
  String _searchQuery = '';
  int _searchRequestId = 0;

  @override
  void initState() {
    super.initState();
    _storeProductsStream = _adminProductApi.watchProducts();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _searchRequestId++;
    final query = value.trim();

    setState(() {
      _searchQuery = query;
      _apiProducts = [];
      _hasFailed = false;
      _isLoading = query.isNotEmpty;
    });

    if (query.isEmpty) return;

    _debounce = Timer(
      const Duration(milliseconds: 500),
      () => _searchProducts(query),
    );
  }

  Future<void> _searchProducts(String query) async {
    _debounce?.cancel();
    if (query.isEmpty) return;

    final requestId = ++_searchRequestId;

    setState(() {
      _searchQuery = query;
      _isLoading = true;
      _hasFailed = false;
    });

    try {
      final products = await _productApi.searchProducts(query);

      if (!mounted || requestId != _searchRequestId) return;

      setState(() {
        _apiProducts = products;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Search failed: $e');

      if (!mounted || requestId != _searchRequestId) return;

      setState(() {
        _hasFailed = true;
        _isLoading = false;
      });
    }
  }

  void _retry() {
    setState(() {
      _storeProductsStream = _adminProductApi.watchProducts();
    });
    _searchProducts(_searchQuery);
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  List<ProductModel> _mergeProducts(List<ProductModel> storeProducts) {
    final query = _searchQuery.toLowerCase();
    final storeMatches = storeProducts.where(
      (product) => product.title.toLowerCase().contains(query),
    );

    final identifiers = <String>{};

    return [..._apiProducts, ...storeMatches].where((product) {
      final identifier = product.firestoreId != null
          ? 'store_${product.firestoreId}'
          : 'api_${product.id}';

      return identifiers.add(identifier);
    }).toList();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(BorderSide side) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: side,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.searchProducts,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => _searchProducts(value.trim()),
              decoration: InputDecoration(
                hintText: l.searchForProducts,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.close),
                      )
                    : null,
                filled: true,
                fillColor: colors.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                border: _border(BorderSide.none),
                enabledBorder: _border(
                  BorderSide(color: colors.outline.withValues(alpha: 0.15)),
                ),
                focusedBorder: _border(
                  const BorderSide(color: AppColors.primaryColor, width: 1.5),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ProductModel>>(
              stream: _storeProductsStream,
              builder: (context, snapshot) => _buildResults(snapshot, l),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
    AsyncSnapshot<List<ProductModel>> snapshot,
    AppLocalizations l,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (_searchQuery.isEmpty) {
      return _buildMessage(
        Icons.search,
        l.findFavoriteProducts,
        subtitle: l.searchByProductName,
      );
    }

    if (_isLoading || snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }

    final products = _mergeProducts(snapshot.data ?? []);

    if (products.isEmpty) {
      if (_hasFailed || snapshot.hasError) {
        return _buildMessage(
          Icons.error_outline,
          l.failedToLoadSearchResults,
          action: ElevatedButton.icon(
            onPressed: _retry,
            icon: const Icon(Icons.refresh),
            label: Text(l.tryAgain),
          ),
        );
      }

      return _buildMessage(
        Icons.inventory_2_outlined,
        l.noProductsFound,
        subtitle: l.trySearchingAnotherName,
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l.searchResults,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${products.length} ${l.items}',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: products.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 250,
              mainAxisSpacing: 15,
              crossAxisSpacing: 15,
              mainAxisExtent: 280,
            ),
            itemBuilder: (context, index) =>
                ProductCard(product: products[index]),
          ),
        ),
      ],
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
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              icon,
              size: 70,
              color: colors.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action],
          ],
        ),
      ),
    );
  }
}