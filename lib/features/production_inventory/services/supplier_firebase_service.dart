import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/supplier_model.dart';

class SupplierFirebaseService {
  SupplierFirebaseService._();

  static final SupplierFirebaseService instance = SupplierFirebaseService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _suppliers => _firestore.collection('suppliers');

  // Check whether supplier code already exists.
  Future<bool> supplierCodeExists(String supplierCode, {String? excludeSupplierId}) async {
    final query = await _suppliers.where('supplierCode', isEqualTo: supplierCode.trim().toUpperCase()).limit(2).get();

    return query.docs.any((doc) => doc.id != excludeSupplierId);
  }

  // Watch suppliers in real time.
  Stream<List<SupplierModel>> watchSuppliers({bool activeOnly = false}) {
    Query<Map<String, dynamic>> query = _suppliers;

    if (activeOnly) {
      query = query.where('isActive', isEqualTo: true);
    }

    return query.snapshots().map((snapshot) {
      final suppliers = snapshot.docs.map((doc) => SupplierModel.fromMap(doc.data(), doc.id)).toList();

      suppliers.sort((a, b) => a.supplierName.toLowerCase().compareTo(b.supplierName.toLowerCase()));

      return suppliers;
    });
  }

  // Get one supplier.
  Future<SupplierModel?> getSupplierById(String supplierId) async {
    final doc = await _suppliers.doc(supplierId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return SupplierModel.fromMap(doc.data()!, doc.id);
  }

  // Add supplier.
  Future<String> addSupplier(SupplierModel supplier) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    _validateSupplier(supplier);

    final code = supplier.supplierCode.trim().toUpperCase();

    if (await supplierCodeExists(code)) {
      throw Exception('Supplier code already exists.');
    }

    final docRef = _suppliers.doc();

    final data = supplier.toMap();
    data['supplierCode'] = code;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    data['createdBy'] = user.uid;

    await docRef.set(data);

    return docRef.id;
  }

  // Update supplier.
  Future<void> updateSupplier(SupplierModel supplier) async {
    if (supplier.id.isEmpty) {
      throw Exception('Invalid supplier ID.');
    }

    _validateSupplier(supplier);

    final code = supplier.supplierCode.trim().toUpperCase();

    if (await supplierCodeExists(code, excludeSupplierId: supplier.id)) {
      throw Exception('Supplier code already exists.');
    }

    await _suppliers.doc(supplier.id).update({'supplierCode': code, 'supplierName': supplier.supplierName.trim(), 'contactPerson': supplier.contactPerson.trim(), 'phone': supplier.phone.trim(), 'alternatePhone': supplier.alternatePhone.trim(), 'email': supplier.email.trim(), 'gstNumber': supplier.gstNumber.trim().toUpperCase(), 'address': supplier.address.trim(), 'city': supplier.city.trim(), 'state': supplier.state.trim(), 'pincode': supplier.pincode.trim(), 'updatedAt': FieldValue.serverTimestamp()});
  }

  // Activate or deactivate supplier.
  Future<void> setSupplierActive(String supplierId, bool isActive) async {
    if (supplierId.isEmpty) {
      throw Exception('Invalid supplier ID.');
    }

    await _suppliers.doc(supplierId).update({'isActive': isActive, 'updatedAt': FieldValue.serverTimestamp()});
  }

  // Validate supplier data.
  void _validateSupplier(SupplierModel supplier) {
    if (supplier.supplierCode.trim().isEmpty) {
      throw Exception('Supplier code is required.');
    }

    if (supplier.supplierName.trim().isEmpty) {
      throw Exception('Supplier name is required.');
    }

    if (supplier.phone.trim().isEmpty) {
      throw Exception('Phone number is required.');
    }

    if (supplier.phone.trim().length < 10) {
      throw Exception('Please enter a valid phone number.');
    }

    if (supplier.pincode.trim().isNotEmpty && !RegExp(r'^\d{6}$').hasMatch(supplier.pincode.trim())) {
      throw Exception('Please enter a valid 6-digit PIN code.');
    }
  }
}
