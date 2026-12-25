import 'dart:async';

import 'package:flutter/material.dart';

import '../models/wishlist_model.dart';
import '../services/firestore_service.dart';

class WishlistProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<WishlistModel> _wishlists = [];

  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<List<WishlistModel>>? _wishlistSubscription;

  List<WishlistModel> get wishlists => _wishlists;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool isSaved(String spotId) {
    return _wishlists.any((item) => item.spotId == spotId);
  }

  void listenWishlist(String userId) {
    _wishlistSubscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _wishlistSubscription = _firestoreService
        .getWishlist(userId)
        .listen(
          (items) {
            _wishlists = items;
            _isLoading = false;
            notifyListeners();
          },
          onError: (error) {
            _isLoading = false;
            _errorMessage = error.toString();
            notifyListeners();
          },
        );
  }

  Future<void> addWishlist({
    required String userId,
    required String spotId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (!isSaved(spotId)) {
        await _firestoreService.addToWishlist(userId: userId, spotId: spotId);
      }
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> removeWishlist({
    required String userId,
    required String spotId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _firestoreService.removeFromWishlist(
        userId: userId,
        spotId: spotId,
      );
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _wishlistSubscription?.cancel();
    super.dispose();
  }
}
