import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/purchase_model.dart';

class PurchaseFirebaseService {
  PurchaseFirebaseService._();

  static final PurchaseFirebaseService instance = PurchaseFirebaseService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _purchases => _firestore.collection('purchases');

  DocumentReference<Map<String, dynamic>> get _purchaseCounter => _firestore.collection('counters').doc('purchases');

  // Generate a unique purchase number and save the purchase.
  // New purchases always start with draft status.
  Future<String> addPurchase(PurchaseModel purchase) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login before creating a purchase.');
    }

    final purchaseRef = _purchases.doc();

    return _firestore.runTransaction<String>((transaction) async {
      final counterSnapshot = await transaction.get(_purchaseCounter);

      final lastNumber = (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 0;

      final nextNumber = lastNumber + 1;

      final purchaseNumber = 'PO-${nextNumber.toString().padLeft(6, '0')}';

      final purchaseData = purchase.toMap();

      purchaseData['purchaseNumber'] = purchaseNumber;
      purchaseData['status'] = 'draft';
      purchaseData['createdBy'] = user.uid;
      purchaseData['createdAt'] = FieldValue.serverTimestamp();
      purchaseData['updatedAt'] = FieldValue.serverTimestamp();
      purchaseData['approvedBy'] = null;
      purchaseData['approvedAt'] = null;

      transaction.set(_purchaseCounter, {'lastNumber': nextNumber});

      transaction.set(purchaseRef, purchaseData);

      return purchaseRef.id;
    });
  }

  // Get all purchases, with optional filters.
  Stream<List<PurchaseModel>> watchPurchases({String? status, String? supplierId}) {
    Query<Map<String, dynamic>> query = _purchases;

    if (status != null && status.isNotEmpty) {
      query = query.where('status', isEqualTo: status);
    }

    if (supplierId != null && supplierId.isNotEmpty) {
      query = query.where('supplierId', isEqualTo: supplierId);
    }

    return query.snapshots().map((snapshot) {
      final purchases = snapshot.docs.map((doc) => PurchaseModel.fromFirestore(doc)).toList();

      purchases.sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));

      return purchases;
    });
  }

  // Get one purchase by document ID.
  Future<PurchaseModel?> getPurchaseById(String purchaseId) async {
    final doc = await _purchases.doc(purchaseId).get();

    if (!doc.exists) {
      return null;
    }

    return PurchaseModel.fromFirestore(doc);
  }

  // Get purchase history for a particular supplier.
  Stream<List<PurchaseModel>> watchSupplierPurchases(String supplierId) {
    return watchPurchases(supplierId: supplierId);
  }

  // Update an existing draft or pending purchase.
  Future<void> updatePurchase(PurchaseModel purchase) async {
    if (purchase.id.isEmpty) {
      throw Exception('Purchase ID is required.');
    }

    final purchaseRef = _purchases.doc(purchase.id);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(purchaseRef);

      if (!snapshot.exists) {
        throw Exception('Purchase not found.');
      }

      final existingData = snapshot.data()!;
      final currentStatus = existingData['status'] ?? 'draft';

      if (currentStatus != 'draft' && currentStatus != 'pending') {
        throw Exception('Only draft or pending purchases can be edited.');
      }

      final updatedData = purchase.toMap();

      // Preserve system-controlled fields.
      updatedData['purchaseNumber'] = existingData['purchaseNumber'];
      updatedData['createdBy'] = existingData['createdBy'];
      updatedData['createdAt'] = existingData['createdAt'];
      updatedData['status'] = currentStatus;
      updatedData['approvedBy'] = existingData['approvedBy'];
      updatedData['approvedAt'] = existingData['approvedAt'];
      updatedData['updatedAt'] = FieldValue.serverTimestamp();

      transaction.update(purchaseRef, updatedData);
    });
  }

  // Submit a draft purchase for approval.
  Future<void> submitForApproval(String purchaseId) async {
    final purchaseRef = _purchases.doc(purchaseId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(purchaseRef);

      if (!snapshot.exists) {
        throw Exception('Purchase not found.');
      }

      final status = snapshot.data()?['status'] ?? 'draft';

      if (status != 'draft') {
        throw Exception('Only draft purchases can be submitted.');
      }

      transaction.update(purchaseRef, {'status': 'pending', 'updatedAt': FieldValue.serverTimestamp()});
    });
  }

  // Approve a purchase. Only an Admin can approve.
  Future<void> approvePurchase(String purchaseId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login before approving a purchase.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    final purchaseRef = _purchases.doc(purchaseId);

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final purchaseSnapshot = await transaction.get(purchaseRef);

      if (!userSnapshot.exists) {
        throw Exception('User record not found.');
      }

      if (!purchaseSnapshot.exists) {
        throw Exception('Purchase not found.');
      }

      final userData = userSnapshot.data()!;
      final role = (userData['role'] ?? '').toString().toLowerCase();

      if (role != 'admin') {
        throw Exception('Only Admin can approve purchases.');
      }

      if (userData['isActive'] == false) {
        throw Exception('Your account is inactive.');
      }

      final status = purchaseSnapshot.data()?['status'] ?? 'draft';

      if (status != 'pending') {
        throw Exception('Only pending purchases can be approved.');
      }

      transaction.update(purchaseRef, {'status': 'approved', 'approvedBy': user.uid, 'approvedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
    });
  }

  // Cancel a purchase before material receiving begins.
  Future<void> cancelPurchase(String purchaseId) async {
    final purchaseRef = _purchases.doc(purchaseId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(purchaseRef);

      if (!snapshot.exists) {
        throw Exception('Purchase not found.');
      }

      final status = snapshot.data()?['status'] ?? 'draft';

      if (!['draft', 'pending', 'approved'].contains(status)) {
        throw Exception('This purchase cannot be cancelled in its current status.');
      }

      transaction.update(purchaseRef, {'status': 'cancelled', 'updatedAt': FieldValue.serverTimestamp()});
    });
  }
}
