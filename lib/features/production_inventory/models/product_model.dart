import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String id;
  final String productCode;
  final String productName;

  /// steel or aluminium
  final String metalType;

  /// standard or customized
  final String productType;

  /// Optional grade, such as SS304, MS, or Aluminium 6061.
  final String? grade;

  /// Optional product description and specifications.
  final String? description;

  /// Default unit code from MeasurementUnits.
  /// Examples: PCS, KG, M.
  final String baseUnitCode;

  /// Additional units in which this product can be measured.
  /// Example: ['PCS', 'KG'].
  final List<String> supportedUnitCodes;

  /// Used for customer-specific products.
  final String? customerId;
  final String? customerName;

  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;

  const ProductModel({
    required this.id,
    required this.productCode,
    required this.productName,
    required this.metalType,
    required this.productType,
    this.grade,
    this.description,
    required this.baseUnitCode,
    required this.supportedUnitCodes,
    this.customerId,
    this.customerName,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'productCode': productCode,
      'productName': productName,
      'metalType': metalType,
      'productType': productType,
      'grade': grade,
      'description': description,
      'baseUnitCode': baseUnitCode,
      'supportedUnitCodes': supportedUnitCodes,
      'customerId': customerId,
      'customerName': customerName,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'createdBy': createdBy,
    };
  }

  factory ProductModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return ProductModel(
      id: id,
      productCode: map['productCode'] as String? ?? '',
      productName: map['productName'] as String? ?? '',
      metalType: map['metalType'] as String? ?? 'steel',
      productType: map['productType'] as String? ?? 'standard',
      grade: map['grade'] as String?,
      description: map['description'] as String?,
      baseUnitCode: map['baseUnitCode'] as String? ?? 'PCS',
      supportedUnitCodes: List<String>.from(map['supportedUnitCodes'] ?? ['PCS']),
      customerId: map['customerId'] as String?,
      customerName: map['customerName'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: map['createdBy'] as String? ?? '',
    );
  }
}
