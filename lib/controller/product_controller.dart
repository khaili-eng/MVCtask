import '../core/network/product_service.dart';
import '../model/api_response.dart';
import '../model/product_model.dart';

class ProductController {
  final ProductService _productService;
  List<Product> _cachedProducts = [];

  ProductController({required ProductService productService})
      : _productService = productService;

  // Get all products with caching
  Future<ApiResponse<List<Product>>> getAllProducts({bool forceRefresh = false}) async {
    if (_cachedProducts.isNotEmpty && !forceRefresh) {
      return ApiResponse.success(_cachedProducts);
    }

    final response = await _productService.getAllProducts();

    if (response.success && response.data != null) {
      _cachedProducts = (response.data! as List<dynamic>)
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();

      return ApiResponse.success(_cachedProducts);
    } else {
      return ApiResponse.error(
        response.message ?? 'Failed to load products',
        statusCode: response.statusCode,
      );
    }
  }
  Future<ApiResponse<List<Product>>> getProductsByName(String productName) async {
    if (productName.trim().isEmpty) {
      return await getAllProducts();
    }
    try {
      if (_cachedProducts.isNotEmpty) {
        final cachedResults = _cachedProducts.where((product) {
          return _matchesProductName(product, productName);
        }).toList();
        if (cachedResults.isNotEmpty) {
          return ApiResponse.success(cachedResults);
        }
      }
      final allProductsResponse = await getAllProducts();
      if (!allProductsResponse.success) {
        return ApiResponse.error('Failed to load products for search');
      }
      final allProducts = allProductsResponse.data ?? [];
      final filteredProducts = allProducts.where((product) {
        return _matchesProductName(product, productName);
      }).toList();
      if (filteredProducts.isEmpty) {
        return ApiResponse.error(
          'No products found with name "$productName"',
          statusCode: 404,
        );
      }
      return ApiResponse.success(filteredProducts);
    } catch (e) {
      return ApiResponse.error('Search failed: ${e.toString()}');
    }
  }
  Future<ApiResponse<List<Product>>> getProductsByNameAdvanced({
    required String productName,
    bool exactMatch = false,
    bool caseSensitive = false,
    int? minPrice,
    int? maxPrice,
    String? category,
  }) async {
    if (productName.trim().isEmpty) {
      return await getAllProducts();
    }
    try {
      final allProductsResponse = await getAllProducts();
      if (!allProductsResponse.success) {
        return allProductsResponse;
      }
      final allProducts = allProductsResponse.data ?? [];
      final filteredProducts = allProducts.where((product) {
        bool nameMatch;
        if (exactMatch) {
          nameMatch = caseSensitive
              ? product.title == productName
              : product.title.toLowerCase() == productName.toLowerCase();
        } else {
          nameMatch = caseSensitive
              ? product.title.contains(productName)
              : product.title.toLowerCase().contains(productName.toLowerCase());
        }

        if (!nameMatch) return false;
        if (minPrice != null && product.price < minPrice) return false;
        if (maxPrice != null && product.price > maxPrice) return false;
        if (category != null && category.isNotEmpty) {
          final categoryMatch = caseSensitive
              ? product.category == category
              : product.category.toLowerCase() == category.toLowerCase();
          if (!categoryMatch) return false;
        }
        return true;
      }).toList();
      if (filteredProducts.isEmpty) {
        return ApiResponse.error(
          'No products found with the specified criteria',
          statusCode: 404,
        );
      }
      return ApiResponse.success(filteredProducts);
    } catch (e) {
      return ApiResponse.error('Advanced search failed: ${e.toString()}');
    }
  }
  bool _matchesProductName(Product product, String searchName) {
    final productTitle = product.title.toLowerCase();
    final searchQuery = searchName.toLowerCase().trim();
    if (productTitle.contains(searchQuery)) {
      return true;
    }
    final productDescription = product.description.toLowerCase();
    if (productDescription.contains(searchQuery)) {
      return true;
    }
    return false;
  }
  Future<ApiResponse<List<String>>> searchProductSuggestions(String query) async {
    if (query.length < 2) {
      return ApiResponse.success([]);
    }

    try {
      final allProductsResponse = await getAllProducts();

      if (!allProductsResponse.success) {
        return ApiResponse.success([]);
      }

      final allProducts = allProductsResponse.data ?? [];
      final suggestions = <String>{};

      for (var product in allProducts) {
        final title = product.title.toLowerCase();
        final searchQuery = query.toLowerCase();

        if (title.contains(searchQuery)) {
          suggestions.add(product.title);
          final words = product.title.split(' ');
          for (var word in words) {
            if (word.toLowerCase().contains(searchQuery) && word.length > 2) {
              suggestions.add(word);
            }
          }
        }
      }

      return ApiResponse.success(suggestions.toList());
    } catch (e) {
      return ApiResponse.success([]);
    }
  }
  Future<ApiResponse<Product>> getProductById(int id) async {
    final cachedProduct = _cachedProducts.firstWhere(
          (product) => product.id == id,
      orElse: () => Product(
        id: 0,
        title: '',
        price: 0,
        description: '',
        category: '',
        image: '',
        rating: Rating(rate: 0, count: 0),
      ),
    );

    if (cachedProduct.id != 0) {
      return ApiResponse.success(cachedProduct);
    }

    final response = await _productService.getProductById(id);

    if (response.success && response.data != null) {
      final product = Product.fromJson(response.data! as Map<String, dynamic>);
      return ApiResponse.success(product);
    } else {
      return ApiResponse.error(
        response.message ?? 'Failed to load product',
        statusCode: response.statusCode,
      );
    }
  }
  Future<ApiResponse<List<Product>>> searchProducts(String query) async {
    if (query.trim().isEmpty) {
      return await getAllProducts();
    }
    final response = await _productService.searchProducts(query);

    if (response.success && response.data != null) {
      final products = (response.data! as List<dynamic>)
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();

      return ApiResponse.success(products);
    } else {
      return ApiResponse.error(
        response.message ?? 'Search failed',
        statusCode: response.statusCode,
      );
    }
  }

  // Get products by category
  Future<ApiResponse<List<Product>>> getProductsByCategory(String category) async {
    final response = await _productService.getProductsByCategory(category);

    if (response.success && response.data != null) {
      final products = (response.data! as List<dynamic>)
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();

      return ApiResponse.success(products);
    } else {
      return ApiResponse.error(
        response.message ?? 'Failed to load category products',
        statusCode: response.statusCode,
      );
    }
  }

  // Get all categories
  Future<ApiResponse<List<String>>> getAllCategories() async {
    final response = await _productService.getAllCategories();

    if (response.success && response.data != null) {
      final categories = (response.data! as List<dynamic>).cast<String>();

      return ApiResponse.success(categories);
    } else {
      return ApiResponse.error(
        response.message ?? 'Failed to load categories',
        statusCode: response.statusCode,
      );
    }
  }

  // Get limited products
  Future<ApiResponse<List<Product>>> getLimitedProducts(int limit) async {
    final response = await _productService.getLimitedProducts(limit);

    if (response.success && response.data != null) {
      final products = (response.data! as List<dynamic>)
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();

      return ApiResponse.success(products);
    } else {
      return ApiResponse.error(
        response.message ?? 'Failed to load limited products',
        statusCode: response.statusCode,
      );
    }
  }
  Future<ApiResponse<List<Product>>> getTopRatedProducts({int limit = 10}) async {
    try {
      final allProductsResponse = await getAllProducts();
      if (!allProductsResponse.success) {
        return allProductsResponse;
      }

      final allProducts = allProductsResponse.data ?? [];


      final sortedProducts = List<Product>.from(allProducts)
        ..sort((a, b) => b.rating.rate.compareTo(a.rating.rate));
      final topProducts = sortedProducts.take(limit).toList();

      return ApiResponse.success(topProducts);

    } catch (e) {
      return ApiResponse.error('Failed to get top rated products: ${e.toString()}');
    }
  }
  Future<ApiResponse<List<Product>>> getProductsByPriceRange({
    required double minPrice,
    required double maxPrice,
  }) async {
    try {
      final allProductsResponse = await getAllProducts();

      if (!allProductsResponse.success) {
        return allProductsResponse;
      }

      final allProducts = allProductsResponse.data ?? [];

      final filteredProducts = allProducts.where((product) {
        return product.price >= minPrice && product.price <= maxPrice;
      }).toList();

      return ApiResponse.success(filteredProducts);

    } catch (e) {
      return ApiResponse.error('Failed to get products by price range: ${e.toString()}');
    }
  }
  List<Product> filterProductsByCategory(String category) {
    return _cachedProducts
        .where((product) => product.category.toLowerCase() == category.toLowerCase())
        .toList();
  }

  // Clear cache
  void clearCache() {
    _cachedProducts.clear();

  }
}