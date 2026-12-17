import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/product_model.dart';

class ProductFirebaseService {
  ProductFirebaseService._();

  static final ProductFirebaseService instance = ProductFirebaseService._();

  /// Check whether a product code already exists.
  Future<bool> productCodeExists(
    String productCode, {
    String? excludeProductId,
  }) async {
    final normalizedCode = productCode.trim().toUpperCase();

    if (normalizedCode.isEmpty) {
      return false;
    }

    final snapshot = await _products.where('productCode', isEqualTo: normalizedCode).limit(2).get();

    return snapshot.docs.any(
      (doc) => doc.id != excludeProductId,
    );
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _products => _firestore.collection('products');

  /// Get all products.
  /// When activeOnly is true, return only active products.
  Stream<List<ProductModel>> watchProducts({
    bool activeOnly = false,
  }) {
    return _products.snapshots().map((snapshot) {
      final products = snapshot.docs.map((doc) {
        return ProductModel.fromMap(doc.id, doc.data());
      }).toList();

      final filteredProducts = activeOnly ? products.where((product) => product.isActive).toList() : products;

      filteredProducts.sort(
        (a, b) => a.productName.toLowerCase().compareTo(
              b.productName.toLowerCase(),
            ),
      );

      return filteredProducts;
    });
  }

  /// Get one product by its Firestore document ID.
  Future<ProductModel?> getProductById(String productId) async {
    final doc = await _products.doc(productId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return ProductModel.fromMap(doc.id, doc.data()!);
  }

  /// Add a new product.
  Future<String> addProduct(ProductModel product) async {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      throw StateError('Please log in before adding a product.');
    }

    _validateProduct(product);
    final normalizedCode = product.productCode.trim().toUpperCase();

    if (await productCodeExists(normalizedCode)) {
      throw ArgumentError('This product code already exists.');
    }
    final docRef = _products.doc();

    final data = product.toMap();
    data['productCode'] = product.productCode.trim().toUpperCase();
    data['createdBy'] = currentUser.uid;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();

    await docRef.set(data);

    return docRef.id;
  }

  /// Update an existing product.
  Future<void> updateProduct(ProductModel product) async {
    if (product.id.trim().isEmpty) {
      throw ArgumentError('Product ID is required.');
    }

    _validateProduct(product);
    final normalizedCode = product.productCode.trim().toUpperCase();

    if (await productCodeExists(
      normalizedCode,
      excludeProductId: product.id,
    )) {
      throw ArgumentError('This product code already exists.');
    }
    final data = product.toMap();
    data['productCode'] = product.productCode.trim().toUpperCase();
    // These fields must not change during an update.
    data.remove('createdAt');
    data.remove('createdBy');

    data['updatedAt'] = FieldValue.serverTimestamp();

    await _products.doc(product.id).update(data);
  }

  /// Activate or deactivate a product.
  /// We deactivate instead of permanently deleting records.
  Future<void> setProductActive({
    required String productId,
    required bool isActive,
  }) async {
    if (productId.trim().isEmpty) {
      throw ArgumentError('Product ID is required.');
    }

    await _products.doc(productId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Basic product validation.
  void _validateProduct(ProductModel product) {
    if (product.productCode.trim().isEmpty) {
      throw ArgumentError('Product code is required.');
    }

    if (product.productName.trim().isEmpty) {
      throw ArgumentError('Product name is required.');
    }

    if (!['steel', 'aluminium'].contains(product.metalType)) {
      throw ArgumentError(
        'Metal type must be steel or aluminium.',
      );
    }

    if (!['standard', 'customized'].contains(product.productType)) {
      throw ArgumentError(
        'Product type must be standard or customized.',
      );
    }

    if (product.baseUnitCode.trim().isEmpty) {
      throw ArgumentError('Base measurement unit is required.');
    }

    if (!product.supportedUnitCodes.contains(product.baseUnitCode)) {
      throw ArgumentError(
        'Base unit must be included in supported measurement units.',
      );
    }

    if (product.productType == 'customized' && (product.customerId == null || product.customerId!.trim().isEmpty)) {
      throw ArgumentError(
        'Customer is required for a customized product.',
      );
    }
  }
}
