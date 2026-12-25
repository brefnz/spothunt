class GearModel {
  final String id;
  final String userId;
  final String name;
  final String type;
  final String brand;
  final String? model;
  final DateTime? createdAt;

  GearModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.brand,
    this.model,
    this.createdAt,
  });

  factory GearModel.fromMap(Map<String, dynamic> map, String documentId) {
    return GearModel(
      id: documentId,
      userId: map['user_id'] ?? '',
      name: map['nama_gear'] ?? '',
      type: map['jenis_gear'] ?? '',
      brand: map['merek'] ?? '',
      model: map['model'],
      createdAt: _parseDate(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'nama_gear': name,
      'jenis_gear': type,
      'merek': brand,
      'model': model,
      'created_at': createdAt,
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    try {
      return value.toDate() as DateTime;
    } catch (_) {
      return null;
    }
  }
}
