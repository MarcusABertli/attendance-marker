import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../data/models/kitchen_models.dart';
import '../data/repositories/kitchen_duty_repository.dart';

class KitchenDutyController extends ChangeNotifier {
  final KitchenDutyRepository _repository;

  KitchenConfig? _config;
  int _selectedDay = 1;
  bool _isLoadingConfig = false;
  bool _isValidating = false;
  bool _isConfirming = false;
  String? _errorMessage;
  String? _lastScannedQr;
  KitchenScanResult? _lastResult;

  KitchenDutyController(this._repository);

  KitchenConfig? get config => _config;
  int get selectedDay => _selectedDay;
  bool get isLoadingConfig => _isLoadingConfig;
  bool get isValidating => _isValidating;
  bool get isConfirming => _isConfirming;
  String? get errorMessage => _errorMessage;
  String? get lastScannedQr => _lastScannedQr;
  KitchenScanResult? get lastResult => _lastResult;

  void selectDay(int day) {
    if (day != 1 && day != 2) return;
    _selectedDay = day;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadConfig() async {
    _isLoadingConfig = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _config = await _repository.fetchConfig();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not load kitchen policy configuration.';
    } finally {
      _isLoadingConfig = false;
      notifyListeners();
    }
  }

  Future<KitchenScanResult?> validateTicket(
    String qrPayload, {
    int memberIndex = 0,
  }) async {
    _isValidating = true;
    _errorMessage = null;
    _lastScannedQr = qrPayload;
    notifyListeners();
    try {
      final res = await _repository.validateTicket(
        qrPayload: qrPayload,
        day: _selectedDay,
        memberIndex: memberIndex,
      );
      _lastResult = res;
      return res;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Unexpected error while validating meal eligibility.';
      return null;
    } finally {
      _isValidating = false;
      notifyListeners();
    }
  }

  Future<KitchenScanResult?> switchTeamMember(int memberIndex) async {
    final qr = _lastScannedQr;
    if (qr == null || qr.isEmpty) return null;
    return validateTicket(qr, memberIndex: memberIndex);
  }

  Future<KitchenScanResult?> confirmMealGiven() async {
    final qr = _lastScannedQr;
    final current = _lastResult;
    if (qr == null || current == null) return null;

    _isConfirming = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await _repository.confirmMeal(
        qrPayload: qr,
        day: _selectedDay,
        memberIndex: current.selectedMemberIndex,
      );
      _lastResult = res;
      return res;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Unexpected error while confirming meal claim.';
      return null;
    } finally {
      _isConfirming = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void reset() {
    _config = null;
    _selectedDay = 1;
    _errorMessage = null;
    _lastScannedQr = null;
    _lastResult = null;
    notifyListeners();
  }
}
