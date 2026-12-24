import 'package:cloud_firestore/cloud_firestore.dart';

class SupplierModel {
  final String id;
  final String supplierCode;
  final String supplierName;
  final String contactPerson;
  final String phone;
  final String alternatePhone;
  final String email;
  final String gstNumber;
  final String address;
  final String city;
  final String state;
  final String pincode;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String createdBy;

  const SupplierModel({this.id = '', required this.supplierCode, required this.supplierName, this.contactPerson = '', required this.phone, this.alternatePhone = '', this.email = '', this.gstNumber = '', this.address = '', this.city = '', this.state = '', this.pincode = '', this.isActive = true, this.createdAt, this.updatedAt, this.createdBy = ''});

  factory SupplierModel.fromMap(Map<String, dynamic> map, String documentId) {
    return SupplierModel(id: documentId, supplierCode: map['supplierCode'] ?? '', supplierName: map['supplierName'] ?? '', contactPerson: map['contactPerson'] ?? '', phone: map['phone'] ?? '', alternatePhone: map['alternatePhone'] ?? '', email: map['email'] ?? '', gstNumber: map['gstNumber'] ?? '', address: map['address'] ?? '', city: map['city'] ?? '', state: map['state'] ?? '', pincode: map['pincode'] ?? '', isActive: map['isActive'] ?? true, createdAt: _dateFromValue(map['createdAt']), updatedAt: _dateFromValue(map['updatedAt']), createdBy: map['createdBy'] ?? '');
  }

  Map<String, dynamic> toMap() {
    return {'supplierCode': supplierCode.trim(), 'supplierName': supplierName.trim(), 'contactPerson': contactPerson.trim(), 'phone': phone.trim(), 'alternatePhone': alternatePhone.trim(), 'email': email.trim(), 'gstNumber': gstNumber.trim().toUpperCase(), 'address': address.trim(), 'city': city.trim(), 'state': state.trim(), 'pincode': pincode.trim(), 'isActive': isActive, 'createdAt': createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!), 'updatedAt': FieldValue.serverTimestamp(), 'createdBy': createdBy};
  }

  static DateTime? _dateFromValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  SupplierModel copyWith({String? id, String? supplierCode, String? supplierName, String? contactPerson, String? phone, String? alternatePhone, String? email, String? gstNumber, String? address, String? city, String? state, String? pincode, bool? isActive, DateTime? createdAt, DateTime? updatedAt, String? createdBy}) {
    return SupplierModel(id: id ?? this.id, supplierCode: supplierCode ?? this.supplierCode, supplierName: supplierName ?? this.supplierName, contactPerson: contactPerson ?? this.contactPerson, phone: phone ?? this.phone, alternatePhone: alternatePhone ?? this.alternatePhone, email: email ?? this.email, gstNumber: gstNumber ?? this.gstNumber, address: address ?? this.address, city: city ?? this.city, state: state ?? this.state, pincode: pincode ?? this.pincode, isActive: isActive ?? this.isActive, createdAt: createdAt ?? this.createdAt, updatedAt: updatedAt ?? this.updatedAt, createdBy: createdBy ?? this.createdBy);
  }
}
