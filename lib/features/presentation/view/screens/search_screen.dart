import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/features/presentation/view/widgets/app_ui.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/api/admin_product_api.dart';
import '../../../data/api/product_api.dart';
import '../../../data/model/product_model.dart';
import '../widgets/product_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _productApi = ProductApi();
  final _adminApi = AdminProductApi();
  final _controller = TextEditingController();
  late Stream<List<ProductModel>> _storeStream = _adminApi.watchProducts();
  Timer? _debounce;
  List<ProductModel> _apiProducts = [];
  bool _loading = false, _failed = false;
  String _query = '';
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _requestId++;
    final query = value.trim();
    setState(() {
      _query = query;
      _apiProducts = [];
      _failed = false;
      _loading = query.isNotEmpty;
    });
    if (query.isNotEmpty) {
      _debounce = Timer(const Duration(milliseconds: 500), () => _search(query));
    }
  }

  Future<void> _search(String query) async {
    _debounce?.cancel();
    if (query.isEmpty) return;
    final id = ++_requestId;
    setState(() {
      _query = query;
      _loading = true;
      _failed = false;
    });
    try {
      final products = await _productApi.searchProducts(query);
      if (!mounted || id != _requestId) return;
      setState(() {
        _apiProducts = products;
        _loading = false;
      });
    } catch (e) {
      debugPrint('Search failed: $e');
      if (!mounted || id != _requestId) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  List<ProductModel> _merge(List<ProductModel> store) {
    final query = _query.toLowerCase();
    final ids = <String>{};
    return [..._apiProducts, ...store.where((p) => p.title.toLowerCase().contains(query))]
        .where((p) => ids.add(p.firestoreId != null ? 'store_${p.firestoreId}' : 'api_${p.id}'))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
          title: Text(l.searchProducts, style: const TextStyle(fontWeight: FontWeight.w800)),
          centerTitle: true),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: TextField(
            controller: _controller,
            onChanged: _onChanged,
            onSubmitted: (v) => _search(v.trim()),
            textInputAction: TextInputAction.search,
            decoration: appInput(context,
                hint: l.searchForProducts,
                icon: Icons.search,
                suffix: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _controller.clear();
                          _onChanged('');
                        })),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<ProductModel>>(
              stream: _storeStream, builder: (_, snapshot) => _results(snapshot, l)),
        ),
      ]),
    );
  }

  Widget _results(AsyncSnapshot<List<ProductModel>> snapshot, AppLocalizations l) {
    if (_query.isEmpty) {
      return _message(Icons.search, l.findFavoriteProducts, subtitle: l.searchByProductName);
    }
    if (_loading || snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primaryColor));
    }
    final products = _merge(snapshot.data ?? []);
    if (products.isEmpty) {
      if (_failed || snapshot.hasError) {
        return _message(Icons.error_outline, l.failedToLoadSearchResults,
            action: AppButton(
                text: l.tryAgain,
                onPressed: () {
                  setState(() => _storeStream = _adminApi.watchProducts());
                  _search(_query);
                }));
      }
      return _message(Icons.inventory_2_outlined, l.noProductsFound,
          subtitle: l.trySearchingAnotherName);
    }
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(children: [
          Expanded(
              child: Text(l.searchResults,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
          Text('${products.length} ${l.items}'),
        ]),
      ),
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: products.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 250, mainAxisSpacing: 14, crossAxisSpacing: 14, mainAxisExtent: 280),
          itemBuilder: (_, i) => ProductCard(product: products[i]),
        ),
      ),
    ]);
  }

  Widget _message(IconData icon, String title, {String? subtitle, Widget? action}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(children: [
          CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.primaryColor.withValues(alpha: 0.1),
              child: Icon(icon, size: 46, color: AppColors.primaryColor)),
          const SizedBox(height: 20),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: 24), action],
        ]),
      ),
    );
  }
}