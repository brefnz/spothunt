import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/spot_model.dart';
import '../models/user_model.dart';
import '../models/wishlist_model.dart';
import '../models/gear_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  CollectionReference<Map<String, dynamic>> get _spots =>
      _db.collection('spots');

  CollectionReference<Map<String, dynamic>> get _wishlists =>
      _db.collection('wishlists');

  CollectionReference<Map<String, dynamic>> get _gears =>
      _db.collection('gears');

  // ==========================================
  // USER PROFILE
  // ==========================================

  Future<void> createUser(UserModel user) async {
    await _users.doc(user.uid).set(user.toMap());
  }

  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return UserModel.fromMap(doc.data()!, doc.id);
  }

  // ==========================================
  // SPOT PHOTOGRAPHY
  // ==========================================

  Future<String> addSpot(SpotModel spot) async {
    final doc = _spots.doc();

    final data = spot.toMap();
    data['userId'] = spot.userId;
    data['status'] = 'pending';
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = null;

    await doc.set(data);

    return doc.id;
  }

  Stream<List<SpotModel>> getPublishedSpots() {
    return _spots.where('status', isEqualTo: 'published').snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return SpotModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Stream<List<SpotModel>> getUserSpots(String userId) {
    return _spots.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return SpotModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Future<SpotModel?> getSpotById(String spotId) async {
    final doc = await _spots.doc(spotId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return SpotModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> updateSpot(SpotModel spot) async {
    await _spots.doc(spot.id).update({
      'title': spot.title,
      'description': spot.description,
      'category': spot.category,
      'address': spot.address,
      'latitude': spot.latitude,
      'longitude': spot.longitude,
      'imageUrls': spot.imageUrls,
      'iso': spot.iso,
      'shutterSpeed': spot.shutterSpeed,
      'aperture': spot.aperture,
      'bestTime': spot.bestTime,
      'status': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteSpot(String spotId) async {
    await _spots.doc(spotId).delete();
  }

  // ==========================================
  // WISHLIST
  // ==========================================

  String _wishlistId(String userId, String spotId) {
    return '${userId}_$spotId';
  }

  Future<void> addToWishlist({
    required String userId,
    required String spotId,
  }) async {
    final id = _wishlistId(userId, spotId);

    final wishlist = WishlistModel(
      id: id,
      userId: userId,
      spotId: spotId,
      createdAt: DateTime.now(),
    );

    await _wishlists.doc(id).set({
      ...wishlist.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<WishlistModel>> getWishlist(String userId) {
    return _wishlists.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return WishlistModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Future<void> removeFromWishlist({
    required String userId,
    required String spotId,
  }) async {
    final id = _wishlistId(userId, spotId);

    await _wishlists.doc(id).delete();
  }

  // ==========================================
  // MY GEAR
  // ==========================================

  Future<String> addGear(GearModel gear) async {
    final doc = _gears.doc();

    await doc.set({
      ...gear.toMap(),
      'created_at': FieldValue.serverTimestamp(),
    });

    return doc.id;
  }

  Stream<List<GearModel>> getUserGears(String userId) {
    return _gears.where('user_id', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return GearModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Future<void> updateGear(GearModel gear) async {
    await _gears.doc(gear.id).update({
      'nama_gear': gear.name,
      'jenis_gear': gear.type,
      'merek': gear.brand,
      'model': gear.model,
    });
  }

  Future<void> deleteGear(String gearId) async {
    await _gears.doc(gearId).delete();
  }
}
