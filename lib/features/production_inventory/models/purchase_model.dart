import 'package:cloud_firestore/cloud_firestore.dart';

class PurchaseItem {
  final String materialId;
  final String materialCode;
  final String materialName;

  final double quantity;
  final double receivedQuantity;

  final String unitCode;

  final double rate;
  final double amount;

  final double gstRate;
  final double gstAmount;

  const PurchaseItem({required this.materialId, required this.materialCode, required this.materialName, required this.quantity, this.receivedQuantity = 0, required this.unitCode, required this.rate, required this.amount, this.gstRate = 0, this.gstAmount = 0});

  factory PurchaseItem.fromMap(Map<String, dynamic> map) {
    return PurchaseItem(materialId: map['materialId'] ?? '', materialCode: map['materialCode'] ?? '', materialName: map['materialName'] ?? '', quantity: (map['quantity'] as num?)?.toDouble() ?? 0, receivedQuantity: (map['receivedQuantity'] as num?)?.toDouble() ?? 0, unitCode: map['unitCode'] ?? '', rate: (map['rate'] as num?)?.toDouble() ?? 0, amount: (map['amount'] as num?)?.toDouble() ?? 0, gstRate: (map['gstRate'] as num?)?.toDouble() ?? 0, gstAmount: (map['gstAmount'] as num?)?.toDouble() ?? 0);
  }

  Map<String, dynamic> toMap() {
    return {'materialId': materialId, 'materialCode': materialCode, 'materialName': materialName, 'quantity': quantity, 'receivedQuantity': receivedQuantity, 'unitCode': unitCode, 'rate': rate, 'amount': amount, 'gstRate': gstRate, 'gstAmount': gstAmount};
  }
}

class PurchaseModel {
  final String id;
  final String purchaseNumber;

  final String supplierId;
  final String supplierName;

  final DateTime purchaseDate;
  final DateTime? expectedDeliveryDate;
  final DateTime? receivedDate;

  final List<PurchaseItem> items;

  final double subtotal;
  final double discount;
  final double additionalCharges;

  final double totalGst;
  final double grandTotal;

  final String status;
  final String paymentStatus;

  final String? referenceNumber;
  final String? notes;

  final String createdBy;
  final String? approvedBy;

  final DateTime? approvedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PurchaseModel({required this.id, required this.purchaseNumber, required this.supplierId, required this.supplierName, required this.purchaseDate, this.expectedDeliveryDate, this.receivedDate, required this.items, required this.subtotal, this.discount = 0, this.additionalCharges = 0, this.totalGst = 0, required this.grandTotal, this.status = 'draft', this.paymentStatus = 'unpaid', this.referenceNumber, this.notes, required this.createdBy, this.approvedBy, this.approvedAt, this.createdAt, this.updatedAt});

  factory PurchaseModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return PurchaseModel(
      id: doc.id,
      purchaseNumber: data['purchaseNumber'] ?? '',
      supplierId: data['supplierId'] ?? '',
      supplierName: data['supplierName'] ?? '',
      purchaseDate: _readDate(data['purchaseDate']) ?? DateTime.now(),
      expectedDeliveryDate: _readDate(data['expectedDeliveryDate']),
      receivedDate: _readDate(data['receivedDate']),
      items: (data['items'] as List<dynamic>? ?? []).map((item) => PurchaseItem.fromMap(Map<String, dynamic>.from(item as Map))).toList(),
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0,
      discount: (data['discount'] as num?)?.toDouble() ?? 0,
      additionalCharges: (data['additionalCharges'] as num?)?.toDouble() ?? 0,
      totalGst: (data['totalGst'] as num?)?.toDouble() ?? 0,
      grandTotal: (data['grandTotal'] as num?)?.toDouble() ?? 0,
      status: data['status'] ?? 'draft',
      paymentStatus: data['paymentStatus'] ?? 'unpaid',
      referenceNumber: data['referenceNumber'],
      notes: data['notes'],
      createdBy: data['createdBy'] ?? '',
      approvedBy: data['approvedBy'],
      approvedAt: _readDate(data['approvedAt']),
      createdAt: _readDate(data['createdAt']),
      updatedAt: _readDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'purchaseNumber': purchaseNumber,
      'supplierId': supplierId,
      'supplierName': supplierName,
      'purchaseDate': Timestamp.fromDate(purchaseDate),
      'expectedDeliveryDate': expectedDeliveryDate == null ? null : Timestamp.fromDate(expectedDeliveryDate!),
      'receivedDate': receivedDate == null ? null : Timestamp.fromDate(receivedDate!),
      'items': items.map((item) => item.toMap()).toList(),
      'subtotal': subtotal,
      'discount': discount,
      'additionalCharges': additionalCharges,
      'totalGst': totalGst,
      'grandTotal': grandTotal,
      'status': status,
      'paymentStatus': paymentStatus,
      'referenceNumber': referenceNumber,
      'notes': notes,
      'createdBy': createdBy,
      'approvedBy': approvedBy,
      'approvedAt': approvedAt == null ? null : Timestamp.fromDate(approvedAt!),
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
    };
  }

  static DateTime? _readDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static const List<String> purchaseStatuses = ['draft', 'pending', 'approved', 'partially_received', 'received', 'cancelled'];

  static const List<String> paymentStatuses = ['unpaid', 'partially_paid', 'paid'];
}
