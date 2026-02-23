import 'package:cloud_firestore/cloud_firestore.dart';

class PilotModel {
  final String id;
  final String uid; // Firebase Auth uid
  final String name;
  final String email;
  final String phone;
  final String? licenseNumber;
  final int? experienceYears;
  final bool isActive;
  final Timestamp? retiredAt;
  final Timestamp createdAt;
  final Timestamp? updatedAt;

  PilotModel({
    required this.id,
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.licenseNumber,
    this.experienceYears,
    this.isActive = true,
    this.retiredAt,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isRetired => retiredAt != null;

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'licenseNumber': licenseNumber,
      'experienceYears': experienceYears,
      'isActive': isActive,
      'retiredAt': retiredAt,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  factory PilotModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return PilotModel(
      id: doc.id,
      uid: data['uid'] ?? '',
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      licenseNumber: data['licenseNumber'] as String?,
      experienceYears: data['experienceYears'] as int?,
      isActive: data['isActive'] ?? true,
      retiredAt: data['retiredAt'] as Timestamp?,
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      updatedAt: data['updatedAt'] as Timestamp?,
    );
  }

  PilotModel copyWith({
    String? id,
    String? uid,
    String? name,
    String? email,
    String? phone,
    String? licenseNumber,
    int? experienceYears,
    bool? isActive,
    Timestamp? retiredAt,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return PilotModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      experienceYears: experienceYears ?? this.experienceYears,
      isActive: isActive ?? this.isActive,
      retiredAt: retiredAt ?? this.retiredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
