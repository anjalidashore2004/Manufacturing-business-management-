import 'package:cloud_firestore/cloud_firestore.dart';

class StockMovementModel {
  final String id;

  // Movement information
  final String movementType;
  final String materialId;
  final String materialCode;
  final String materialName;

  // Quantity is always stored as a positive number.
  final double quantity;
  final String unitCode;

  // Reference to the transaction that caused this movement.
  final String referenceType;
  final String referenceId;
  final String referenceNumber;

  final String notes;
  final String createdBy;
  final DateTime createdAt;

  StockMovementModel({required this.id, required this.movementType, required this.materialId, required this.materialCode, required this.materialName, required this.quantity, required this.unitCode, required this.referenceType, required this.referenceId, required this.referenceNumber, this.notes = '', required this.createdBy, required this.createdAt});

  // Movement types
  static const String purchaseIn = 'purchase_in';
  static const String productionIn = 'production_in';
  static const String productionOut = 'production_out';
  static const String adjustmentIn = 'adjustment_in';
  static const String adjustmentOut = 'adjustment_out';
  static const String returnOut = 'return_out';

  // Convert model into Firestore data.
  Map<String, dynamic> toMap() {
    return {'movementType': movementType, 'materialId': materialId, 'materialCode': materialCode, 'materialName': materialName, 'quantity': quantity, 'unitCode': unitCode, 'referenceType': referenceType, 'referenceId': referenceId, 'referenceNumber': referenceNumber, 'notes': notes, 'createdBy': createdBy, 'createdAt': Timestamp.fromDate(createdAt)};
  }

  // Create model from Firestore data.
  factory StockMovementModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      }

      if (value is DateTime) {
        return value;
      }

      return DateTime.now();
    }

    double readDouble(dynamic value) {
      if (value is num) {
        return value.toDouble();
      }

      return 0.0;
    }

    return StockMovementModel(id: id, movementType: map['movementType'] ?? '', materialId: map['materialId'] ?? '', materialCode: map['materialCode'] ?? '', materialName: map['materialName'] ?? '', quantity: readDouble(map['quantity']), unitCode: map['unitCode'] ?? '', referenceType: map['referenceType'] ?? '', referenceId: map['referenceId'] ?? '', referenceNumber: map['referenceNumber'] ?? '', notes: map['notes'] ?? '', createdBy: map['createdBy'] ?? '', createdAt: readDate(map['createdAt']));
  }

  // Calculate stock impact.
  // Positive result = stock increases.
  // Negative result = stock decreases.
  double get stockImpact {
    switch (movementType) {
      case purchaseIn:
      case productionIn:
      case adjustmentIn:
        return quantity;

      case productionOut:
      case adjustmentOut:
      case returnOut:
        return -quantity;

      default:
        return 0.0;
    }
  }
}
