import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/raw_material_model.dart';

class RawMaterialFirebaseService {
  RawMaterialFirebaseService._();

  static final RawMaterialFirebaseService instance = RawMaterialFirebaseService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _materials => _firestore.collection('rawMaterials');

  // Check whether material code already exists.
  Future<bool> materialCodeExists(
    String materialCode, {
    String? excludeMaterialId,
  }) async {
    final normalizedCode = materialCode.trim().toUpperCase();

    if (normalizedCode.isEmpty) return false;

    final snapshot = await _materials.where('materialCode', isEqualTo: normalizedCode).limit(2).get();

    return snapshot.docs.any(
      (doc) => doc.id != excludeMaterialId,
    );
  }

  // Watch all raw materials.
  Stream<List<RawMaterialModel>> watchMaterials({
    bool activeOnly = false,
  }) {
    return _materials.snapshots().map((snapshot) {
      final materials = snapshot.docs.map((doc) {
        return RawMaterialModel.fromMap(doc.id, doc.data());
      }).toList();

      final filteredMaterials = activeOnly ? materials.where((material) => material.isActive).toList() : materials;

      filteredMaterials.sort(
        (a, b) => a.materialName.toLowerCase().compareTo(
              b.materialName.toLowerCase(),
            ),
      );

      return filteredMaterials;
    });
  }

  // Name expected by ItemManagementScreen.
  Stream<List<RawMaterialModel>> watchRawMaterials({
    bool activeOnly = false,
  }) {
    return watchMaterials(activeOnly: activeOnly);
  }

  // Get one raw material.
  Future<RawMaterialModel?> getMaterialById(String materialId) async {
    final doc = await _materials.doc(materialId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return RawMaterialModel.fromMap(doc.id, doc.data()!);
  }

  // Add raw material.
  Future<String> addMaterial(RawMaterialModel material) async {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      throw StateError(
        'Please log in before adding a raw material.',
      );
    }

    _validateMaterial(material);

    final normalizedCode = material.materialCode.trim().toUpperCase();

    if (await materialCodeExists(normalizedCode)) {
      throw ArgumentError('This material code already exists.');
    }

    final docRef = _materials.doc();
    final data = material.toMap();

    data['materialCode'] = normalizedCode;
    data['createdBy'] = currentUser.uid;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();

    await docRef.set(data);

    return docRef.id;
  }

  // Name expected by ItemManagementScreen.
  Future<String> addRawMaterial(RawMaterialModel material) {
    return addMaterial(material);
  }

  // Update raw material.
  Future<void> updateMaterial(RawMaterialModel material) async {
    if (material.id.trim().isEmpty) {
      throw ArgumentError('Material ID is required.');
    }

    _validateMaterial(material);

    final normalizedCode = material.materialCode.trim().toUpperCase();

    if (await materialCodeExists(
      normalizedCode,
      excludeMaterialId: material.id,
    )) {
      throw ArgumentError('This material code already exists.');
    }

    final data = material.toMap();

    data['materialCode'] = normalizedCode;

    // Preserve original creation details.
    data.remove('createdAt');
    data.remove('createdBy');

    data['updatedAt'] = FieldValue.serverTimestamp();

    await _materials.doc(material.id).update(data);
  }

  // Name expected by ItemManagementScreen.
  Future<void> updateRawMaterial(RawMaterialModel material) {
    return updateMaterial(material);
  }

  // Activate or deactivate raw material.
  Future<void> setMaterialActive({
    required String materialId,
    required bool isActive,
  }) async {
    if (materialId.trim().isEmpty) {
      throw ArgumentError('Material ID is required.');
    }

    await _materials.doc(materialId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Name expected by ItemManagementScreen.
  Future<void> setRawMaterialActive({
    required String materialId,
    required bool isActive,
  }) {
    return setMaterialActive(
      materialId: materialId,
      isActive: isActive,
    );
  }

  // Validate raw material.
  void _validateMaterial(RawMaterialModel material) {
    if (material.materialCode.trim().isEmpty) {
      throw ArgumentError('Material code is required.');
    }

    if (material.materialName.trim().isEmpty) {
      throw ArgumentError('Material name is required.');
    }

    if (!['steel', 'aluminium', 'other'].contains(material.metalType)) {
      throw ArgumentError(
        'Metal type must be steel, aluminium or other.',
      );
    }

    if (material.baseUnitCode.trim().isEmpty) {
      throw ArgumentError('Base measurement unit is required.');
    }

    if (material.supportedUnitCodes.isEmpty) {
      throw ArgumentError('Select at least one supported unit.');
    }

    if (!material.supportedUnitCodes.contains(material.baseUnitCode)) {
      throw ArgumentError(
        'Base unit must be included in supported measurement units.',
      );
    }

    if (!material.reorderLevel.isFinite || material.reorderLevel < 0) {
      throw ArgumentError(
        'Reorder level must be a valid non-negative number.',
      );
    }
  }
}
