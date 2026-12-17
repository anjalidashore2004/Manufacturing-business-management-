import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerModel {
  final String id;
  final String customerCode;
  final String customerName;

  final String? contactPerson;
  final String? phone;
  final String? email;

  final String? billingAddress;
  final String? deliveryAddress;

  final String? gstNumber;
  final String? state;
  final String? city;

  final String? notes;

  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;

  const CustomerModel({
    required this.id,
    required this.customerCode,
    required this.customerName,
    this.contactPerson,
    this.phone,
    this.email,
    this.billingAddress,
    this.deliveryAddress,
    this.gstNumber,
    this.state,
    this.city,
    this.notes,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'customerCode': customerCode,
      'customerName': customerName,
      'contactPerson': contactPerson,
      'phone': phone,
      'email': email,
      'billingAddress': billingAddress,
      'deliveryAddress': deliveryAddress,
      'gstNumber': gstNumber,
      'state': state,
      'city': city,
      'notes': notes,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'createdBy': createdBy,
    };
  }

  factory CustomerModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return CustomerModel(
      id: id,
      customerCode: map['customerCode'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      contactPerson: map['contactPerson'] as String?,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      billingAddress: map['billingAddress'] as String?,
      deliveryAddress: map['deliveryAddress'] as String?,
      gstNumber: map['gstNumber'] as String?,
      state: map['state'] as String?,
      city: map['city'] as String?,
      notes: map['notes'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: map['createdBy'] as String? ?? '',
    );
  }
}
