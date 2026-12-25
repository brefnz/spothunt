import 'package:cloud_firestore/cloud_firestore.dart';

class SpotModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String category;
  final String address;

  final double latitude;
  final double longitude;

  final List<String> imageUrls;

  // Camera settings
  final String? iso;
  final String? shutterSpeed;
  final String? aperture;

  // Photography information
  final String? bestTime;

  // Publication status: pending, published, rejected
  final String status;

  final DateTime createdAt;
  final DateTime? updatedAt;

  SpotModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.imageUrls,
    this.iso,
    this.shutterSpeed,
    this.aperture,
    this.bestTime,
    this.status = 'pending',
    required this.createdAt,
    this.updatedAt,
  });

  factory SpotModel.fromMap(Map<String, dynamic> map, String documentId) {
    return SpotModel(
      id: documentId,
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      address: map['address'] ?? '',
      latitude: (map['latitude'] ?? 0).toDouble(),
      longitude: (map['longitude'] ?? 0).toDouble(),
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      iso: map['iso'],
      shutterSpeed: map['shutterSpeed'],
      aperture: map['aperture'],
      bestTime: map['bestTime'],
      status: map['status'] ?? 'pending',
      createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'category': category,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'imageUrls': imageUrls,
      'iso': iso,
      'shutterSpeed': shutterSpeed,
      'aperture': aperture,
      'bestTime': bestTime,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
