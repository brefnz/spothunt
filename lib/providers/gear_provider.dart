import 'dart:async';

import 'package:flutter/material.dart';

import '../models/gear_model.dart';
import '../services/firestore_service.dart';

class GearProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<GearModel> _gears = [];
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<List<GearModel>>? _gearSubscription;

  List<GearModel> get gears => _gears;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Mengambil daftar gear pengguna
  void listenUserGears(String userId) {
    _gearSubscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _gearSubscription = _firestoreService
        .getUserGears(userId)
        .listen(
          (gears) {
            _gears = gears;
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (error) {
            _isLoading = false;
            _errorMessage = error.toString();
            notifyListeners();
          },
        );
  }

  // Menambahkan gear
  Future<bool> addGear(GearModel gear) async {
    try {
      _errorMessage = null;
      await _firestoreService.addGear(gear);
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      return false;
    }
  }

  // Mengedit gear
  Future<bool> updateGear(GearModel gear) async {
    try {
      _errorMessage = null;
      await _firestoreService.updateGear(gear);
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      return false;
    }
  }

  // Menghapus gear
  Future<bool> deleteGear(String gearId) async {
    try {
      _errorMessage = null;
      await _firestoreService.deleteGear(gearId);
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _gearSubscription?.cancel();
    super.dispose();
  }
}
