import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../../data/api/admin_product_api.dart';
import '../../../../data/model/product_model.dart';

class AddProductScreen extends StatefulWidget {
  final ProductModel? product;

  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  static const Color primaryColor = Color(0xFF385CF2);

  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();

  final AdminProductApi _productApi = AdminProductApi();
  final ImagePicker _imagePicker = ImagePicker();

  final List<_VariantDraft> _variants = [];

  bool _isLoading = false;
  bool _isPickingImages = false;

  bool get _isEditing => widget.product != null;

  AppLocalizations get l => AppLocalizations.of(context)!;

  static const Map<String, List<String>> _categoryOptions = {
    'clothing': ['clothing'],
    'men': ['men', "men's clothing", 'mens clothing'],
    'women': ['women', "women's clothing", 'womens clothing'],
    'kids': ['kids', 'children', "children's clothing"],
    'accessories': ['accessories'],
    'watches': ['watches', 'watch'],
    'bags': ['bags', 'bag'],
    'jewelry': ['jewelry', 'jewellery'],
    'sunglasses': ['sunglasses', 'sunglass'],
    'belts': ['belts', 'belt'],
    'wallets': ['wallets', 'wallet'],
    'tops': ['tops'],
    'shoes': ['shoes'],
    'dresses': ['dresses'],
    'electronics': ['electronics'],
  };

  static const List<String> _availableCategories = [
    'clothing',
    'men',
    'women',
    'kids',
    'accessories',
    'watches',
    'bags',
    'jewelry',
    'sunglasses',
    'belts',
    'wallets',
    'tops',
    'shoes',
    'dresses',
    'electronics',
  ];

  static const List<String> _clothingSizes = [
    'XS',
    'S',
    'M',
    'L',
    'XL',
    'XXL',
  ];

  static const List<String> _shoeSizes = [
    '36',
    '37',
    '38',
    '39',
    '40',
    '41',
    '42',
    '43',
    '44',
    '45',
  ];

  static const List<_ColorOption> _colorOptions = [
    _ColorOption('أسود | Black', Color(0xFF000000)),
    _ColorOption('أبيض | White', Color(0xFFFFFFFF)),
    _ColorOption('أوف وايت | Off White', Color(0xFFF5F0E6)),
    _ColorOption('رمادي | Gray', Color(0xFF808080)),
    _ColorOption('رصاصي | Dark Gray', Color(0xFF424242)),
    _ColorOption('أحمر | Red', Color(0xFFE53935)),
    _ColorOption('نبيتي | Burgundy', Color(0xFF800020)),
    _ColorOption('أزرق | Blue', Color(0xFF2196F3)),
    _ColorOption('كحلي | Navy', Color(0xFF172554)),
    _ColorOption('سماوي | Sky Blue', Color(0xFF87CEEB)),
    _ColorOption('أخضر | Green', Color(0xFF2E7D32)),
    _ColorOption('زيتي | Olive', Color(0xFF808000)),
    _ColorOption('بيج | Beige', Color(0xFFD6C2A1)),
    _ColorOption('بني | Brown', Color(0xFF795548)),
    _ColorOption('جملي | Camel', Color(0xFFC19A6B)),
    _ColorOption('أصفر | Yellow', Color(0xFFFFEB3B)),
    _ColorOption('برتقالي | Orange', Color(0xFFFF9800)),
    _ColorOption('وردي | Pink', Color(0xFFE91E63)),
    _ColorOption('موف | Purple', Color(0xFF9C27B0)),
    _ColorOption('لبني | Light Blue', Color(0xFFB3E5FC)),
  ];

  String _normalizeCategory(String value) {
    final normalized = value.trim().toLowerCase();

    for (final entry in _categoryOptions.entries) {
      if (entry.key == normalized ||
          entry.value.any((alias) => alias.toLowerCase() == normalized)) {
        return entry.key;
      }
    }

    return normalized;
  }

  String _localizedCategoryName(String slug) {
    switch (slug) {
      case 'clothing':
        return l.categoryClothing;
      case 'men':
        return l.categoryMen;
      case 'women':
        return l.categoryWomen;
      case 'kids':
        return l.categoryKids;
      case 'accessories':
        return l.categoryAccessories;
      case 'watches':
        return l.categoryWatches;
      case 'bags':
        return l.categoryBags;
      case 'jewelry':
        return l.categoryJewelry;
      case 'sunglasses':
        return l.categorySunglasses;
      case 'belts':
        return l.categoryBelts;
      case 'wallets':
        return l.categoryWallets;
      case 'tops':
        return l.categoryTops;
      case 'shoes':
        return l.categoryShoes;
      case 'dresses':
        return l.categoryDresses;
      case 'electronics':
        return l.categoryElectronics;
      default:
        return slug;
    }
  }

  bool get _isShoes {
    return _normalizeCategory(_categoryController.text) == 'shoes';
  }

  List<String> get _suggestedSizes {
    return _isShoes ? _shoeSizes : _clothingSizes;
  }

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    if (product != null) {
      _titleController.text = product.title;
      _priceController.text = product.price.toString();
      _descriptionController.text = product.description;
      _categoryController.text = _normalizeCategory(product.category);

      if (product.variants.isNotEmpty) {
        for (final variant in product.variants) {
          _variants.add(
            _VariantDraft(
              colorName: variant.colorName,
              colorHex: variant.colorHex,
              images: variant.images
                  .map((url) => _VariantImageDraft(url: url))
                  .toList(),
              sizes: variant.sizes,
            ),
          );
        }
      } else {
        _variants.add(
          _VariantDraft(
            colorName: 'أبيض | White',
            colorHex: '#FFFFFF',
            images: product.image.isNotEmpty
                ? [_VariantImageDraft(url: product.image)]
                : [],
          ),
        );
      }
    } else {
      _variants.add(
        _VariantDraft(
          colorName: 'أسود | Black',
          colorHex: '#000000',
        ),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();

    for (final variant in _variants) {
      variant.dispose();
    }

    super.dispose();
  }

  void _addVariant() {
    if (_isLoading || _isPickingImages) return;

    setState(() {
      _variants.add(
        _VariantDraft(
          colorName: '',
          colorHex: '#FFFFFF',
        ),
      );
    });
  }

  void _removeVariant(int index) {
    if (_isLoading || _isPickingImages) return;

    if (_variants.length == 1) {
      _showMessage('يجب أن يحتوي المنتج على لون واحد على الأقل');
      return;
    }

    setState(() {
      final variant = _variants.removeAt(index);
      variant.dispose();
    });
  }

  Future<void> _pickImages(int variantIndex) async {
    if (_isPickingImages || _isLoading) return;

    setState(() => _isPickingImages = true);

    try {
      final pickedImages = await _imagePicker.pickMultiImage(
        imageQuality: 85,
      );

      if (pickedImages.isEmpty) return;

      final newImages = await Future.wait(
        pickedImages.map((file) async {
          final bytes = await file.readAsBytes();

          return _VariantImageDraft(
            file: file,
            bytes: bytes,
          );
        }),
      );

      if (!mounted || variantIndex >= _variants.length) return;

      setState(() {
        _variants[variantIndex].images.addAll(newImages);
      });
    } catch (_) {
      if (!mounted) return;

      _showMessage(l.failedSelectImages, isError: true);
    } finally {
      if (mounted) {
        setState(() => _isPickingImages = false);
      }
    }
  }

  void _removeImage(int variantIndex, int imageIndex) {
    if (_isLoading || _isPickingImages) return;

    setState(() {
      _variants[variantIndex].images.removeAt(imageIndex);
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primaryColor,
      ),
    );
  }

  Color _colorFromHex(String hex) {
    try {
      final value = hex.replaceAll('#', '').trim();

      if (value.length != 6) return Colors.white;

      return Color(int.parse('FF$value', radix: 16));
    } catch (_) {
      return Colors.white;
    }
  }

  String _hexFromColor(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  Future<void> _showColorPicker(int index) async {
    final variant = _variants[index];

    final selected = await showModalBottomSheet<_ColorOption>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'اختر لون المنتج',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'اختار اللون المناسب للمنتج من الألوان المتاحة',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: _colorOptions.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.35,
                        ),
                    itemBuilder: (context, colorIndex) {
                      final option = _colorOptions[colorIndex];

                      final isSelected =
                          variant.colorHexController.text.toUpperCase() ==
                          _hexFromColor(option.color);

                      return InkWell(
                        onTap: () => Navigator.pop(context, option),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? primaryColor
                                  : Colors.grey.withValues(alpha: 0.3),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 27,
                                height: 27,
                                decoration: BoxDecoration(
                                  color: option.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.grey.withValues(alpha: 0.4),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Flexible(
                                child: Text(
                                  option.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final customColor = await showDialog<Color>(
                        context: context,
                        builder: (dialogContext) {
                          return const _CustomColorDialog();
                        },
                      );

                      if (customColor != null && context.mounted) {
                        Navigator.pop(
                          context,
                          _ColorOption(
                            'لون مخصص | Custom',
                            customColor,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.colorize),
                    label: const Text('اختيار لون مخصص'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || !mounted) return;

    setState(() {
      variant.colorNameController.text = selected.name;
      variant.colorHexController.text = _hexFromColor(selected.color);
    });
  }

  void _addSuggestedSizes(int variantIndex) {
    final variant = _variants[variantIndex];

    setState(() {
      for (final size in _suggestedSizes) {
        variant.addSize(size);
      }
    });
  }

  Future<void> _addCustomSize(int variantIndex) async {
    final controller = TextEditingController();

    final size = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('إضافة مقاس جديد'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'اسم المقاس',
              hintText: 'مثال: XXXL أو 46 أو Free Size',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = controller.text.trim();

                if (value.isEmpty) return;

                Navigator.pop(dialogContext, value);
              },
              child: const Text('إضافة'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (size == null || !mounted) return;

    final cleanSize = size.trim();

    if (cleanSize.isEmpty) return;

    final variant = _variants[variantIndex];

    if (variant.sizes.any(
      (item) => item.name.toLowerCase() == cleanSize.toLowerCase(),
    )) {
      _showMessage('المقاس موجود بالفعل');
      return;
    }

    setState(() {
      variant.addSize(cleanSize);
    });
  }

  Future<List<ProductVariant>> _prepareVariants() async {
    final result = <ProductVariant>[];

    for (var i = 0; i < _variants.length; i++) {
      final variant = _variants[i];

      final colorName = variant.colorNameController.text.trim();
      final colorHex = variant.colorHexController.text.trim();

      if (colorName.isEmpty) {
        throw Exception(l.enterColorName(i + 1));
      }

      if (variant.images.isEmpty) {
        throw Exception(l.addAtLeastOneImage(colorName));
      }

      final imageUrls = <String>[];

      for (final image in variant.images) {
        if (image.url != null && image.url!.isNotEmpty) {
          imageUrls.add(image.url!);
          continue;
        }

        if (image.bytes != null && image.file != null) {
          final imageUrl = await _productApi.uploadProductImage(
            imageBytes: image.bytes!,
            fileName: image.file!.name,
          );

          imageUrls.add(imageUrl);
        }
      }

      if (imageUrls.isEmpty) {
        throw Exception(l.noValidImages(colorName));
      }

      final sizes = variant.sizes.map((size) {
        final quantity = int.tryParse(size.quantityController.text.trim()) ?? 0;

        return ProductSize(
          name: size.name,
          quantity: quantity,
        );
      }).toList();

      result.add(
        ProductVariant(
          colorName: colorName,
          colorHex: colorHex,
          images: imageUrls,
          sizes: sizes,
        ),
      );
    }

    return result;
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (_variants.isEmpty) {
      _showMessage(l.addAtLeastOneColor, isError: true);
      return;
    }

    final colorNames = <String>{};

    for (final variant in _variants) {
      final name = variant.colorNameController.text.trim().toLowerCase();

      if (name.isEmpty) {
        _showMessage(l.enterAllColorNames, isError: true);
        return;
      }

      if (!colorNames.add(name)) {
        _showMessage(l.uniqueColorNames, isError: true);
        return;
      }

      if (variant.sizes.isEmpty) {
        _showMessage(
          'أضف مقاسًا واحدًا على الأقل للون $name',
          isError: true,
        );
        return;
      }

      for (final size in variant.sizes) {
        final quantity = int.tryParse(size.quantityController.text.trim());

        if (quantity == null || quantity < 0) {
          _showMessage(
            'تأكد من إدخال كمية صحيحة للمقاس ${size.name}',
            isError: true,
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      final title = _titleController.text.trim();
      final price = double.parse(_priceController.text.trim());
      final description = _descriptionController.text.trim();
      final category = _normalizeCategory(_categoryController.text);

      final variants = await _prepareVariants();

      if (variants.isEmpty || variants.first.images.isEmpty) {
        throw Exception(l.addProductImages);
      }

      final mainImage = variants.first.images.first;

      if (_isEditing) {
        final productId = widget.product!.firestoreId;

        if (productId == null || productId.isEmpty) {
          throw Exception(l.productIdMissing);
        }

        await _productApi.updateProduct(
          productId: productId,
          title: title,
          price: price,
          description: description,
          category: category,
          imageUrl: mainImage,
          variants: variants,
        );
      } else {
        await _productApi.addProduct(
          title: title,
          price: price,
          description: description,
          category: category,
          imageUrl: mainImage,
          variants: variants,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      _showMessage('${l.failedSaveProduct}: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        enabled: !_isLoading,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        validator: validator ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return l.pleaseEnterField(label);
              }

              return null;
            },
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    final selectedCategory = _categoryController.text.isEmpty
        ? null
        : _normalizeCategory(_categoryController.text);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        initialValue: _availableCategories.contains(selectedCategory)
            ? selectedCategory
            : null,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: l.category,
          prefixIcon: const Icon(Icons.category_outlined),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        hint: Text(l.categoryExample),
        items: _availableCategories.map((category) {
          return DropdownMenuItem<String>(
            value: category,
            child: Text(_localizedCategoryName(category)),
          );
        }).toList(),
        onChanged: _isLoading
            ? null
            : (value) {
                if (value == null) return;

                setState(() {
                  _categoryController.text = value;
                });
              },
        validator: (value) {
          if (value == null || value.isEmpty) {
            return l.pleaseEnterField(l.category);
          }

          return null;
        },
      ),
    );
  }

  Widget _buildImagePreview(_VariantImageDraft image) {
    if (image.bytes != null) {
      return Image.memory(
        image.bytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (image.url != null) {
      return Image.network(
        image.url!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) {
          return const Icon(
            Icons.broken_image_outlined,
            color: Colors.grey,
            size: 35,
          );
        },
      );
    }

    return const Icon(Icons.image_outlined, color: Colors.grey);
  }

  Widget _buildSizeSection(int index) {
    final variant = _variants[index];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Row(
          children: [
            Icon(Icons.straighten, color: primaryColor),
            SizedBox(width: 8),
            Text(
              'المقاسات والمخزون',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'اختار المقاسات المتاحة وحدد كمية كل مقاس.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestedSizes.map((size) {
            final selected = variant.hasSize(size);

            return FilterChip(
              label: Text(size),
              selected: selected,
              showCheckmark: true,
              selectedColor: primaryColor.withValues(alpha: 0.14),
              checkmarkColor: primaryColor,
              onSelected: _isLoading
                  ? null
                  : (value) {
                      setState(() {
                        if (value) {
                          variant.addSize(size);
                        } else {
                          variant.removeSize(size);
                        }
                      });
                    },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isLoading ? null : () => _addCustomSize(index),
          icon: const Icon(Icons.add),
          label: const Text('إضافة مقاس مخصص'),
        ),
        if (variant.sizes.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'المقاس',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        'الكمية المتاحة',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                ...variant.sizes.map((size) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            size.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 100,
                          height: 42,
                          child: TextField(
                            controller: size.quantityController,
                            enabled: !_isLoading,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              hintText: '0',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _isLoading
                              ? null
                              : () {
                                  setState(() {
                                    variant.removeSize(size.name);
                                  });
                                },
                          icon: const Icon(
                            Icons.close,
                            color: Colors.red,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVariantCard(int index) {
    final variant = _variants[index];
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colors.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: primaryColor.withValues(alpha: 0.1),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    variant.colorNameController.text.isEmpty
                        ? 'اللون ${index + 1}'
                        : variant.colorNameController.text,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _isLoading || _isPickingImages
                      ? null
                      : () => _removeVariant(index),
                  tooltip: l.removeColor,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _isLoading
                  ? null
                  : () => _showColorPicker(index),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _colorFromHex(
                          variant.colorHexController.text,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.grey.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'لون المنتج',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            variant.colorNameController.text.isEmpty
                                ? 'اضغط لاختيار اللون'
                                : variant.colorNameController.text,
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      color: primaryColor,
                    ),
                  ],
                ),
              ),
            ),
            _buildSizeSection(index),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'صور اللون',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${variant.images.length} صورة',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (variant.images.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 38,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 8),
                    Text('لم تتم إضافة صور لهذا اللون'),
                  ],
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: variant.images.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.85,
                    ),
                itemBuilder: (context, imageIndex) {
                  final image = variant.images[imageIndex];

                  return Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _buildImagePreview(image),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Material(
                          color: Colors.black54,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: _isLoading || _isPickingImages
                                ? null
                                : () => _removeImage(index, imageIndex),
                            customBorder: const CircleBorder(),
                            child: const Padding(
                              padding: EdgeInsets.all(5),
                              child: Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _isLoading || _isPickingImages
                    ? null
                    : () => _pickImages(index),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  _isPickingImages
                      ? l.openingGallery
                      : l.addImagesFromDevice,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: const BorderSide(color: primaryColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? l.editProduct : l.addProduct,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.productInformation,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              _buildTextField(
                controller: _titleController,
                label: l.productName,
                icon: Icons.shopping_bag_outlined,
              ),
              _buildTextField(
                controller: _priceController,
                label: l.price,
                icon: Icons.attach_money,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final price = double.tryParse(value?.trim() ?? '');

                  if (price == null || price <= 0) {
                    return l.validPrice;
                  }

                  return null;
                },
              ),
              _buildCategoryDropdown(),
              _buildTextField(
                controller: _descriptionController,
                label: l.description,
                icon: Icons.description_outlined,
                maxLines: 4,
                hint: 'اكتب وصف المنتج بالعربي',
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l.productColorsImages,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    l.colorsCount(_variants.length),
                    style: const TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'أضف ألوان المنتج، وحدد المقاسات والكميات والصور الخاصة بكل لون.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              ...List.generate(
                _variants.length,
                (index) => _buildVariantCard(index),
              ),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _isLoading || _isPickingImages
                      ? null
                      : _addVariant,
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة لون آخر'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: const BorderSide(
                      color: primaryColor,
                      width: 1.3,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading || _isPickingImages
                      ? null
                      : _saveProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 23,
                          height: 23,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _isEditing ? l.saveChanges : l.addProduct,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorOption {
  final String name;
  final Color color;

  const _ColorOption(this.name, this.color);
}

class _VariantImageDraft {
  final XFile? file;
  final Uint8List? bytes;
  final String? url;

  _VariantImageDraft({
    this.file,
    this.bytes,
    this.url,
  });
}

class _SizeDraft {
  final String name;
  final TextEditingController quantityController;

  _SizeDraft({
    required this.name,
    int quantity = 0,
  }) : quantityController = TextEditingController(
         text: quantity.toString(),
       );

  void dispose() {
    quantityController.dispose();
  }
}

class _VariantDraft {
  final TextEditingController colorNameController;
  final TextEditingController colorHexController;

  final List<_VariantImageDraft> images;
  final List<_SizeDraft> sizes = [];

  _VariantDraft({
    required String colorName,
    required String colorHex,
    List<_VariantImageDraft>? images,
    List<ProductSize>? sizes,
  }) : colorNameController = TextEditingController(text: colorName),
       colorHexController = TextEditingController(text: colorHex),
       images = images ?? [] {
    for (final size in sizes ?? []) {
      this.sizes.add(
        _SizeDraft(
          name: size.name,
          quantity: size.quantity,
        ),
      );
    }
  }

  bool hasSize(String name) {
    return sizes.any(
      (size) => size.name.toLowerCase() == name.toLowerCase(),
    );
  }

  void addSize(String name) {
    if (hasSize(name)) return;

    sizes.add(_SizeDraft(name: name));
  }

  void removeSize(String name) {
    final index = sizes.indexWhere(
      (size) => size.name.toLowerCase() == name.toLowerCase(),
    );

    if (index == -1) return;

    sizes.removeAt(index).dispose();
  }

  void dispose() {
    colorNameController.dispose();
    colorHexController.dispose();

    for (final size in sizes) {
      size.dispose();
    }
  }
}

class _CustomColorDialog extends StatefulWidget {
  const _CustomColorDialog();

  @override
  State<_CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<_CustomColorDialog> {
  double _red = 0;
  double _green = 0;
  double _blue = 0;

  @override
  Widget build(BuildContext context) {
    final color = Color.fromARGB(
      255,
      _red.round(),
      _green.round(),
      _blue.round(),
    );

    return AlertDialog(
      title: const Text('اختيار لون مخصص'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 20),
            _buildSlider('أحمر', _red, (value) {
              setState(() => _red = value);
            }),
            _buildSlider('أخضر', _green, (value) {
              setState(() => _green = value);
            }),
            _buildSlider('أزرق', _blue, (value) {
              setState(() => _blue = value);
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, color),
          child: const Text('اختيار اللون'),
        ),
      ],
    );
  }

  Widget _buildSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ${value.round()}'),
        Slider(
          value: value,
          min: 0,
          max: 255,
          divisions: 255,
          onChanged: onChanged,
        ),
      ],
    );
  }
}