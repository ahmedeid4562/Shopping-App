class ProductModel {
  final int id;
  final String title;
  final double price;
  final String description;
  final String descriptionAr;
  final String descriptionEn;
  final String category;
  final String image;
  final double rating;
  final int ratingCount;
  final String? firestoreId;
  final List<ProductVariant> variants;
  final int quantity;
  final String selectedColorName;
  final String selectedColorHex;
  final String selectedSize;
  final int availableStock;

  const ProductModel({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.image,
    required this.rating,
    required this.ratingCount,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.firestoreId,
    this.variants = const [],
    this.quantity = 1,
    this.selectedColorName = '',
    this.selectedColorHex = '',
    this.selectedSize = '',
    this.availableStock = -1,
  });

  ProductModel copyWith({
    int? id,
    String? title,
    double? price,
    String? description,
    String? descriptionAr,
    String? descriptionEn,
    String? category,
    String? image,
    double? rating,
    int? ratingCount,
    String? firestoreId,
    List<ProductVariant>? variants,
    int? quantity,
    String? selectedColorName,
    String? selectedColorHex,
    String? selectedSize,
    int? availableStock,
  }) {
    return ProductModel(
      id: id ?? this.id,
      title: title ?? this.title,
      price: price ?? this.price,
      description: description ?? this.description,
      descriptionAr: descriptionAr ?? this.descriptionAr,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      category: category ?? this.category,
      image: image ?? this.image,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      firestoreId: firestoreId ?? this.firestoreId,
      variants: variants ?? this.variants,
      quantity: quantity ?? this.quantity,
      selectedColorName: selectedColorName ?? this.selectedColorName,
      selectedColorHex: selectedColorHex ?? this.selectedColorHex,
      selectedSize: selectedSize ?? this.selectedSize,
      availableStock: availableStock ?? this.availableStock,
    );
  }

  double get totalPrice => price * quantity;

  int get totalStock {
    if (variants.isEmpty) return quantity;

    final hasSizes = variants.any((variant) => variant.sizes.isNotEmpty);

    if (!hasSizes) return quantity;

    return variants.fold(
      0,
      (total, variant) => total + variant.totalStock,
    );
  }

  int get stockLimit {
    if (availableStock >= 0) return availableStock;
    return totalStock;
  }

  bool get hasSizes {
    return variants.any((variant) => variant.sizes.isNotEmpty);
  }

  String descriptionForLanguage(String languageCode) {
    if (languageCode == 'ar') {
      return descriptionAr.isNotEmpty ? descriptionAr : description;
    }

    return descriptionEn.isNotEmpty ? descriptionEn : description;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final ratingData = json['rating'];

    double rating = 0;
    int ratingCount = 0;

    if (ratingData is num) {
      rating = ratingData.toDouble();
    } else if (ratingData is Map) {
      rating = (ratingData['rate'] as num?)?.toDouble() ?? 0;
      ratingCount = (ratingData['count'] as num?)?.toInt() ?? 0;
    }

    if (json['reviews'] is List && ratingCount == 0) {
      ratingCount = (json['reviews'] as List).length;
    }

    final variants = _parseVariants(json['variants']);
    final images = json['images'];

    final variantImage =
        variants.isNotEmpty && variants.first.images.isNotEmpty
        ? variants.first.images.first
        : '';

    final image =
        json['thumbnail'] ??
        json['image'] ??
        (images is List && images.isNotEmpty ? images.first : null) ??
        variantImage;

    final rawDescription = json['description'];

    final description = rawDescription is Map
        ? rawDescription['ar']?.toString() ??
              rawDescription['en']?.toString() ??
              ''
        : rawDescription?.toString() ?? '';

    return ProductModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      description: description,
      descriptionAr:
          json['descriptionAr']?.toString() ??
          (rawDescription is Map ? rawDescription['ar']?.toString() ?? '' : ''),
      descriptionEn:
          json['descriptionEn']?.toString() ??
          (rawDescription is Map ? rawDescription['en']?.toString() ?? '' : ''),
      category: json['category']?.toString() ?? '',
      image: image.toString(),
      rating: rating,
      ratingCount: ratingCount,
      firestoreId: json['firestoreId']?.toString(),
      variants: variants,
      quantity: ((json['quantity'] as num?)?.toInt() ?? 1).clamp(0, 999999),
      selectedColorName: json['selectedColorName']?.toString() ?? '',
      selectedColorHex: json['selectedColorHex']?.toString() ?? '',
      selectedSize: json['selectedSize']?.toString() ?? '',
      availableStock:
          (json['availableStock'] as num?)?.toInt() ?? -1,
    );
  }

  factory ProductModel.fromFirestore(
    String documentId,
    Map<String, dynamic> json,
  ) {
    final variants = _parseVariants(json['variants']);

    final variantImage =
        variants.isNotEmpty && variants.first.images.isNotEmpty
        ? variants.first.images.first
        : '';

    final storedImage = json['image']?.toString() ?? '';

    final ratingData = json['rating'];

    double rating = 0;
    int ratingCount = 0;

    if (ratingData is num) {
      rating = ratingData.toDouble();
    } else if (ratingData is Map) {
      rating = (ratingData['rate'] as num?)?.toDouble() ?? 0;
      ratingCount = (ratingData['count'] as num?)?.toInt() ?? 0;
    }

    ratingCount = (json['ratingCount'] as num?)?.toInt() ?? ratingCount;

    final rawDescription = json['description'];

    final description = rawDescription is Map
        ? rawDescription['ar']?.toString() ??
              rawDescription['en']?.toString() ??
              ''
        : rawDescription?.toString() ?? '';

    return ProductModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      description: description,
      descriptionAr:
          json['descriptionAr']?.toString() ??
          (rawDescription is Map ? rawDescription['ar']?.toString() ?? '' : ''),
      descriptionEn:
          json['descriptionEn']?.toString() ??
          (rawDescription is Map ? rawDescription['en']?.toString() ?? '' : ''),
      category: json['category']?.toString() ?? '',
      image: storedImage.isNotEmpty ? storedImage : variantImage,
      rating: rating,
      ratingCount: ratingCount,
      firestoreId: documentId,
      variants: variants,
      quantity: ((json['quantity'] as num?)?.toInt() ?? 1).clamp(0, 999999),
      selectedColorName: json['selectedColorName']?.toString() ?? '',
      selectedColorHex: json['selectedColorHex']?.toString() ?? '',
      selectedSize: json['selectedSize']?.toString() ?? '',
      availableStock:
          (json['availableStock'] as num?)?.toInt() ?? -1,
    );
  }

  static List<ProductVariant> _parseVariants(dynamic value) {
    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map(
          (item) => ProductVariant.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  List<String> get allImages {
    final images = <String>[];

    if (image.trim().isNotEmpty) {
      images.add(image.trim());
    }

    for (final variant in variants) {
      for (final variantImage in variant.images) {
        final cleanImage = variantImage.trim();

        if (cleanImage.isNotEmpty && !images.contains(cleanImage)) {
          images.add(cleanImage);
        }
      }
    }

    return images;
  }

  bool get hasVariants => variants.isNotEmpty;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'price': price,
      'description': description,
      'descriptionAr': descriptionAr,
      'descriptionEn': descriptionEn,
      'category': category,
      'image': image,
      'rating': {
        'rate': rating,
        'count': ratingCount,
      },
      'ratingCount': ratingCount,
      'firestoreId': firestoreId,
      'variants': variants.map((variant) => variant.toJson()).toList(),
      'quantity': quantity,
      'selectedColorName': selectedColorName,
      'selectedColorHex': selectedColorHex,
      'selectedSize': selectedSize,
      'availableStock': availableStock,
    };
  }
}

class ProductVariant {
  final String colorName;
  final String colorHex;
  final List<String> images;
  final List<ProductSize> sizes;

  const ProductVariant({
    required this.colorName,
    required this.colorHex,
    required this.images,
    this.sizes = const [],
  });

  int get totalStock {
    return sizes.fold(0, (total, size) => total + size.quantity);
  }

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'];

    final images = rawImages is List
        ? rawImages
              .map((image) => image.toString())
              .where((image) => image.trim().isNotEmpty)
              .toList()
        : <String>[];

    final rawSizes = json['sizes'];

    final sizes = rawSizes is List
        ? rawSizes
              .whereType<Map>()
              .map(
                (item) => ProductSize.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : <ProductSize>[];

    return ProductVariant(
      colorName: json['colorName']?.toString() ?? 'Default',
      colorHex: json['colorHex']?.toString() ?? '#FFFFFF',
      images: images,
      sizes: sizes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'colorName': colorName,
      'colorHex': colorHex,
      'images': images,
      'sizes': sizes.map((size) => size.toJson()).toList(),
    };
  }
}

class ProductSize {
  final String name;
  final int quantity;

  const ProductSize({
    required this.name,
    required this.quantity,
  });

  factory ProductSize.fromJson(Map<String, dynamic> json) {
    return ProductSize(
      name: json['name']?.toString() ??
          json['size']?.toString() ??
          '',
      quantity: ((json['quantity'] as num?)?.toInt() ?? 0)
          .clamp(0, 999999),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity,
    };
  }
}