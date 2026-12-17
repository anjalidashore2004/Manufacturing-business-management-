import 'package:cloud_firestore/cloud_firestore.dart';

class RawMaterialModel {
  final String id;
  final String materialCode;
  final String materialName;

  /// steel, aluminium, or other
  final String metalType;

  /// Material grade, e.g. SS304, MS, Aluminium 6061.
  final String? grade;

  /// Material form: sheet, coil, rod, pipe, bar, etc.
  final String? materialForm;

  final String? specification;
  final String? description;

  /// Main stock measurement unit, e.g. KG or PCS.
  final String baseUnitCode;

  /// Other supported units, e.g. KG and PCS.
  final List<String> supportedUnitCodes;

  /// Minimum stock level for reorder alerts.
  final double reorderLevel;

  /// Preferred supplier reference.
  final String? preferredSupplierId;
  final String? preferredSupplierName;

  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;

  const RawMaterialModel({
    required this.id,
    required this.materialCode,
    required this.materialName,
    required this.metalType,
    this.grade,
    this.materialForm,
    this.specification,
    this.description,
    required this.baseUnitCode,
    required this.supportedUnitCodes,
    required this.reorderLevel,
    this.preferredSupplierId,
    this.preferredSupplierName,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'materialCode': materialCode,
      'materialName': materialName,
      'metalType': metalType,
      'grade': grade,
      'materialForm': materialForm,
      'specification': specification,
      'description': description,
      'baseUnitCode': baseUnitCode,
      'supportedUnitCodes': supportedUnitCodes,
      'reorderLevel': reorderLevel,
      'preferredSupplierId': preferredSupplierId,
      'preferredSupplierName': preferredSupplierName,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'createdBy': createdBy,
    };
  }

  factory RawMaterialModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return RawMaterialModel(
      id: id,
      materialCode: map['materialCode'] as String? ?? '',
      materialName: map['materialName'] as String? ?? '',
      metalType: map['metalType'] as String? ?? 'steel',
      grade: map['grade'] as String?,
      materialForm: map['materialForm'] as String?,
      specification: map['specification'] as String?,
      description: map['description'] as String?,
      baseUnitCode: map['baseUnitCode'] as String? ?? 'KG',
      supportedUnitCodes: List<String>.from(map['supportedUnitCodes'] ?? ['KG']),
      reorderLevel: (map['reorderLevel'] as num?)?.toDouble() ?? 0,
      preferredSupplierId: map['preferredSupplierId'] as String?,
      preferredSupplierName: map['preferredSupplierName'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: map['createdBy'] as String? ?? '',
    );
  }
}
