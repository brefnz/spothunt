import 'dart:async';

import 'package:flutter/material.dart';

import '../data/sample_spots.dart';
import '../models/spot_model.dart';
import '../services/firestore_service.dart';

class SpotProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<SpotModel> _publishedSpots = [];
  List<SpotModel> _userSpots = [];

  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<List<SpotModel>>? _publishedSubscription;
  StreamSubscription<List<SpotModel>>? _userSubscription;

  List<SpotModel> get publishedSpots {
    // Data contoh yang sudah ada di Firestore tidak ditampilkan dua kali.
    final saved = {for (final s in _publishedSpots) s.id};
    return [
      ..._publishedSpots,
      ...sampleSpots.where((s) => !saved.contains(s.id)),
    ];
  }

  List<SpotModel> get userSpots => _userSpots;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void listenPublishedSpots() {
    _publishedSubscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _publishedSubscription = _firestoreService.getPublishedSpots().listen(
      (spots) {
        _publishedSpots = spots;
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

  void listenUserSpots(String userId) {
    _userSubscription?.cancel();

    _userSubscription = _firestoreService
        .getUserSpots(userId)
        .listen(
          (spots) {
            _userSpots = spots;
            notifyListeners();
          },
          onError: (error) {
            _errorMessage = error.toString();
            notifyListeners();
          },
        );
  }

  Future<String> addSpot(SpotModel spot) async {
    _setLoading(true);

    try {
      return await _firestoreService.addSpot(spot);
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<SpotModel?> getSpotById(String spotId) async {
    _setLoading(true);

    try {
      final sample = sampleSpots.where((s) => s.id == spotId).firstOrNull;
      try {
        return await _firestoreService.getSpotById(spotId) ?? sample;
      } catch (_) {
        if (sample != null) return sample;
        rethrow;
      }
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateSpot(SpotModel spot) async {
    _setLoading(true);

    try {
      await _firestoreService.updateSpot(spot);
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteSpot(String spotId) async {
    _setLoading(true);

    try {
      await _firestoreService.deleteSpot(spotId);
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  @override
  void dispose() {
    _publishedSubscription?.cancel();
    _userSubscription?.cancel();
    super.dispose();
  }
}
