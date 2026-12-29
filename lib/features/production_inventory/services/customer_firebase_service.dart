import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/customer_model.dart';

class CustomerFirebaseService {
  CustomerFirebaseService._();

  static final CustomerFirebaseService instance = CustomerFirebaseService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _customers => _firestore.collection('customers');

  // Check duplicate customer code.
  Future<bool> customerCodeExists(String customerCode, {String? excludeCustomerId}) async {
    final query = await _customers.where('customerCode', isEqualTo: customerCode.trim().toUpperCase()).limit(2).get();

    return query.docs.any((doc) => doc.id != excludeCustomerId);
  }

  // Watch customers in real time.
  Stream<List<CustomerModel>> watchCustomers({bool activeOnly = false}) {
    Query<Map<String, dynamic>> query = _customers;

    if (activeOnly) {
      query = query.where('isActive', isEqualTo: true);
    }

    return query.snapshots().map((snapshot) {
      final customers = snapshot.docs.map((doc) => CustomerModel.fromMap(doc.id, doc.data())).toList();

      customers.sort((a, b) => a.customerName.toLowerCase().compareTo(b.customerName.toLowerCase()));

      return customers;
    });
  }

  // Get customer by ID.
  Future<CustomerModel?> getCustomerById(String customerId) async {
    final doc = await _customers.doc(customerId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return CustomerModel.fromMap(doc.id, doc.data()!);
  }

  // Add customer.
  Future<String> addCustomer(CustomerModel customer) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    _validateCustomer(customer);

    final code = customer.customerCode.trim().toUpperCase();

    if (await customerCodeExists(code)) {
      throw Exception('Customer code already exists.');
    }

    final docRef = _customers.doc();

    final now = DateTime.now();

    final newCustomer = CustomerModel(id: docRef.id, customerCode: code, customerName: customer.customerName.trim(), contactPerson: customer.contactPerson, phone: customer.phone, alternatePhone: customer.alternatePhone, email: customer.email, billingAddress: customer.billingAddress, deliveryAddress: customer.deliveryAddress, gstNumber: customer.gstNumber, state: customer.state, city: customer.city, pincode: customer.pincode, notes: customer.notes, isActive: customer.isActive, createdAt: now, updatedAt: now, createdBy: user.uid);

    await docRef.set(newCustomer.toMap());

    return docRef.id;
  }

  // Update customer.
  Future<void> updateCustomer(CustomerModel customer) async {
    if (customer.id.isEmpty) {
      throw Exception('Invalid customer ID.');
    }

    _validateCustomer(customer);

    final code = customer.customerCode.trim().toUpperCase();

    if (await customerCodeExists(code, excludeCustomerId: customer.id)) {
      throw Exception('Customer code already exists.');
    }

    await _customers.doc(customer.id).update({'customerCode': code, 'customerName': customer.customerName.trim(), 'contactPerson': customer.contactPerson?.trim(), 'phone': customer.phone?.trim(), 'alternatePhone': customer.alternatePhone?.trim(), 'email': customer.email?.trim(), 'billingAddress': customer.billingAddress?.trim(), 'deliveryAddress': customer.deliveryAddress?.trim(), 'gstNumber': customer.gstNumber?.trim().toUpperCase(), 'state': customer.state?.trim(), 'city': customer.city?.trim(), 'pincode': customer.pincode?.trim(), 'notes': customer.notes?.trim(), 'updatedAt': FieldValue.serverTimestamp()});
  }

  // Activate or deactivate customer.
  Future<void> setCustomerActive(String customerId, bool isActive) async {
    if (customerId.isEmpty) {
      throw Exception('Invalid customer ID.');
    }

    await _customers.doc(customerId).update({'isActive': isActive, 'updatedAt': FieldValue.serverTimestamp()});
  }

  // Validate customer.
  void _validateCustomer(CustomerModel customer) {
    if (customer.customerCode.trim().isEmpty) {
      throw Exception('Customer code is required.');
    }

    if (customer.customerName.trim().isEmpty) {
      throw Exception('Customer name is required.');
    }

    if (customer.phone != null && customer.phone!.trim().isNotEmpty && customer.phone!.trim().length < 10) {
      throw Exception('Please enter a valid phone number.');
    }

    if (customer.alternatePhone != null && customer.alternatePhone!.trim().isNotEmpty && customer.alternatePhone!.trim().length < 10) {
      throw Exception('Please enter a valid alternate phone number.');
    }

    if (customer.pincode != null && customer.pincode!.trim().isNotEmpty && !RegExp(r'^\d{6}$').hasMatch(customer.pincode!.trim())) {
      throw Exception('Please enter a valid 6-digit PIN code.');
    }
  }
}
