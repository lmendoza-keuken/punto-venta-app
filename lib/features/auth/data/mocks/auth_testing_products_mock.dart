import 'package:punto_venta_app/features/auth/data/mocks/auth_testing_mock.dart';
import 'package:punto_venta_app/features/pos/data/models/barcode_model.dart';
import 'package:punto_venta_app/features/pos/data/models/category_model.dart';
import 'package:punto_venta_app/features/pos/data/models/product_model.dart';

// =============================================================================
// TEMP MOCK — Catálogo (articles / categories / barcodes) para auth testing.
// Shape alineado a ProductModel / CategoryModel / BarcodeModel (API).
// =============================================================================

/// Categories — shape de `GET categories/`.
List<Map<String, dynamic>> kAuthMockCategoriesJson() => const [
      {'id': '1', 'description': 'Almacén'},
      {'id': '2', 'description': 'Bebidas'},
      {'id': '3', 'description': 'Lácteos'},
    ];

/// Articles — shape de `GET articles/` (campos que usa [ProductModel.fromJson]).
List<Map<String, dynamic>> kAuthMockProductsJson() => const [
      {
        'id': 1001,
        'description': 'Agua mineral 500ml',
        'fractional': 1,
        'stock': 50,
        'supplier_id': 1,
        'vat': 21.0,
        'vat_perception': 0.0,
        'internal_tax': 0.0,
        'internal_tax_rate': 0.0,
        'is_weighted': 'N',
        'net_weight': 0.0,
        'category_id': '2',
        'suspended_for_sale': 'N',
        'suspended_for_purchase': 'N',
        'is_active': 'S',
        'category_description': 'Bebidas',
        'price': 850.0,
        'regular_price': 850.0,
        'is_on_sale': 0,
        'purchase_price': 500.0,
      },
      {
        'id': 1002,
        'description': 'Gaseosa cola 1.5L',
        'fractional': 1,
        'stock': 30,
        'supplier_id': 1,
        'vat': 21.0,
        'vat_perception': 0.0,
        'internal_tax': 0.0,
        'internal_tax_rate': 0.0,
        'is_weighted': 'N',
        'net_weight': 0.0,
        'category_id': '2',
        'suspended_for_sale': 'N',
        'suspended_for_purchase': 'N',
        'is_active': 'S',
        'category_description': 'Bebidas',
        'price': 2100.0,
        'regular_price': 2400.0,
        'is_on_sale': 1,
        'purchase_price': 1400.0,
      },
      {
        'id': 1003,
        'description': 'Arroz largo fino 1kg',
        'fractional': 1,
        'stock': 40,
        'supplier_id': 2,
        'vat': 10.5,
        'vat_perception': 0.0,
        'internal_tax': 0.0,
        'internal_tax_rate': 0.0,
        'is_weighted': 'N',
        'net_weight': 0.0,
        'category_id': '1',
        'suspended_for_sale': 'N',
        'suspended_for_purchase': 'N',
        'is_active': 'S',
        'category_description': 'Almacén',
        'price': 1650.0,
        'regular_price': 1650.0,
        'is_on_sale': 0,
        'purchase_price': 1100.0,
      },
      {
        'id': 1004,
        'description': 'Leche entera 1L',
        'fractional': 1,
        'stock': 25,
        'supplier_id': 3,
        'vat': 21.0,
        'vat_perception': 0.0,
        'internal_tax': 0.0,
        'internal_tax_rate': 0.0,
        'is_weighted': 'N',
        'net_weight': 0.0,
        'category_id': '3',
        'suspended_for_sale': 'N',
        'suspended_for_purchase': 'N',
        'is_active': 'S',
        'category_description': 'Lácteos',
        'price': 1200.0,
        'regular_price': 1200.0,
        'is_on_sale': 0,
        'purchase_price': 800.0,
      },
      {
        'id': 1005,
        'description': 'Yogur natural 190g',
        'fractional': 1,
        'stock': 18,
        'supplier_id': 3,
        'vat': 21.0,
        'vat_perception': 0.0,
        'internal_tax': 0.0,
        'internal_tax_rate': 0.0,
        'is_weighted': 'N',
        'net_weight': 0.0,
        'category_id': '3',
        'suspended_for_sale': 'N',
        'suspended_for_purchase': 'N',
        'is_active': 'S',
        'category_description': 'Lácteos',
        'price': 950.0,
        'regular_price': 950.0,
        'is_on_sale': 0,
        'purchase_price': 600.0,
      },
    ];

/// Barcodes — shape de `GET barcodes/`.
List<Map<String, dynamic>> kAuthMockBarcodesJson() => const [
      {
        'id': 1,
        'article_id': 1001,
        'barcode': 7790001001001,
        'units': 1,
        'type': 1,
      },
      {
        'id': 2,
        'article_id': 1002,
        'barcode': 7790001001002,
        'units': 1,
        'type': 1,
      },
      {
        'id': 3,
        'article_id': 1003,
        'barcode': 7790001001003,
        'units': 1,
        'type': 1,
      },
      {
        'id': 4,
        'article_id': 1004,
        'barcode': 7790001001004,
        'units': 1,
        'type': 1,
      },
      {
        'id': 5,
        'article_id': 1005,
        'barcode': 7790001001005,
        'units': 1,
        'type': 1,
      },
    ];

List<CategoryModel> kAuthMockCategories() =>
    kAuthMockCategoriesJson().map(CategoryModel.fromJson).toList();

List<BarcodeModel> kAuthMockBarcodes() =>
    kAuthMockBarcodesJson().map(BarcodeModel.fromJson).toList();

/// Productos ya mapeados con barcodes (como deja el DS tras el join).
List<ProductModel> kAuthMockMappedProducts() {
  final barcodesByProduct = <int, List<BarcodeModel>>{};
  for (final barcode in kAuthMockBarcodes()) {
    final articleId = barcode.articleId;
    if (articleId == null) continue;
    barcodesByProduct.putIfAbsent(articleId, () => []).add(barcode);
  }

  return kAuthMockProductsJson().map((json) {
    final product = ProductModel.fromJson(json);
    final productBarcodes = barcodesByProduct[product.id] ?? const <BarcodeModel>[];
    final fractional = product.fractional ?? 1;
    final productPrice =
        product.price == null ? null : product.price! * fractional;
    final productRegularPrice = product.regularPrice == null
        ? null
        : product.regularPrice! * fractional;

    return product.copyWith(
      barcodes: productBarcodes,
      price: productPrice,
      regularPrice: productRegularPrice,
    );
  }).toList();
}

List<CategoryModel>? tryReadMockCategories() {
  if (!isAuthMockQaSessionActive) return null;
  return kAuthMockCategories();
}

List<BarcodeModel>? tryReadMockBarcodes() {
  if (!isAuthMockQaSessionActive) return null;
  return kAuthMockBarcodes();
}

/// Catálogo mock listo para cache del DS, o `null` fuera de sesión QA.
List<ProductModel>? tryReadMockMappedProducts() {
  if (!isAuthMockQaSessionActive) return null;
  return kAuthMockMappedProducts();
}
