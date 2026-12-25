import 'package:cloud_firestore/cloud_firestore.dart';

class WishlistModel {
  final String id;
  final String userId;
  final String spotId;
  final DateTime createdAt;

  WishlistModel({
    required this.id,
    required this.userId,
    required this.spotId,
    required this.createdAt,
  });

  factory WishlistModel.fromMap(Map<String, dynamic> map, String documentId) {
    return WishlistModel(
      id: documentId,
      userId: map['userId'] ?? '',
      spotId: map['spotId'] ?? '',
      createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'spotId': spotId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
