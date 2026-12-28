import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../data/models/attendance_result.dart';
import '../data/models/entry_result.dart';
import '../data/models/spot_registration_models.dart';
import '../data/models/staff_group.dart';
import '../data/repositories/event_duty_repository.dart';

class EventDutyController extends ChangeNotifier {
  final EventDutyRepository _repository;

  List<AssignedEvent> _events = const [];
  AssignedEvent? _selectedEvent;
  bool _isLoadingEvents = false;
  bool _isScanning = false;
  bool _isSubmittingSpot = false;
  bool _isLoadingAttendance = false;
  bool _isCheckingEntry = false;
  String? _errorMessage;

  AttendanceScanResult? _lastScanResult;
  SchoolEntryResult? _lastEntryResult;
  String? _lastScannedQr;
  SpotRegistrationResult? _lastSpotResult;
  List<AttendanceRecordItem> _recentAttendance = const [];

  EventDutyController(this._repository);

  List<AssignedEvent> get events => _events;
  AssignedEvent? get selectedEvent => _selectedEvent;
  bool get isLoadingEvents => _isLoadingEvents;
  bool get isScanning => _isScanning;
  bool get isSubmittingSpot => _isSubmittingSpot;
  bool get isLoadingAttendance => _isLoadingAttendance;
  bool get isCheckingEntry => _isCheckingEntry;
  String? get errorMessage => _errorMessage;

  AttendanceScanResult? get lastScanResult => _lastScanResult;
  SchoolEntryResult? get lastEntryResult => _lastEntryResult;
  String? get lastScannedQr => _lastScannedQr;
  SpotRegistrationResult? get lastSpotResult => _lastSpotResult;
  List<AttendanceRecordItem> get recentAttendance => _recentAttendance;

  void syncFromGroup(StaffGroup? group) {
    if (group == null) {
      reset();
      return;
    }
    _events = group.assignedEvents;
    if (_events.isEmpty) {
      _selectedEvent = null;
    } else if (_selectedEvent == null ||
        !_events.any((e) => e.id == _selectedEvent!.id)) {
      _selectedEvent = _events.first;
    } else {
      _selectedEvent = _events.firstWhere((e) => e.id == _selectedEvent!.id);
    }
    notifyListeners();
  }

  void selectEvent(AssignedEvent event) {
    _selectedEvent = event;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> refreshAssignedEvents() async {
    _isLoadingEvents = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _events = await _repository.fetchAssignedEvents();
      if (_events.isEmpty) {
        _selectedEvent = null;
      } else if (_selectedEvent == null ||
          !_events.any((e) => e.id == _selectedEvent!.id)) {
        _selectedEvent = _events.first;
      } else {
        _selectedEvent = _events.firstWhere((e) => e.id == _selectedEvent!.id);
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load assigned events.';
    } finally {
      _isLoadingEvents = false;
      notifyListeners();
    }
  }

  Future<AttendanceScanResult?> scanAttendance(String qrPayload) async {
    final event = _selectedEvent;
    if (event == null) {
      _errorMessage = 'Select an assigned event first.';
      notifyListeners();
      return null;
    }

    _isScanning = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _repository.scanAttendance(
        qrPayload: qrPayload,
        eventId: event.id,
      );
      _lastScanResult = res;
      if (res.status == AttendanceScanStatus.valid) {
        await refreshAssignedEvents();
      }
      return res;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Unexpected error while verifying QR pass.';
      return null;
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<void> loadRecentAttendance() async {
    final event = _selectedEvent;
    if (event == null) return;
    _isLoadingAttendance = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _recentAttendance = await _repository.fetchRecentAttendance(event.id);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not load attendance log.';
    } finally {
      _isLoadingAttendance = false;
      notifyListeners();
    }
  }

  Future<SpotRegistrationResult?> submitSpotRegistration(
    SpotRegistrationRequest request,
  ) async {
    _isSubmittingSpot = true;
    _errorMessage = null;
    _lastSpotResult = null;
    notifyListeners();
    try {
      final res = await _repository.createSpotRegistration(request);
      _lastSpotResult = res;
      await refreshAssignedEvents();
      return res;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Unexpected error while submitting spot registration.';
      return null;
    } finally {
      _isSubmittingSpot = false;
      notifyListeners();
    }
  }

  Future<SchoolEntryResult?> checkSchoolEntry(
    String qrPayload, {
    int? eventId,
  }) async {
    _isCheckingEntry = true;
    _errorMessage = null;
    _lastScannedQr = qrPayload;
    notifyListeners();
    try {
      final res = await _repository.checkSchoolEntry(
        qrPayload: qrPayload,
        eventId: eventId,
      );
      _lastEntryResult = res;
      return res;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Unexpected error while checking school entry pass.';
      return null;
    } finally {
      _isCheckingEntry = false;
      notifyListeners();
    }
  }

  Future<SchoolEntryResult?> confirmSchoolEntry({int? eventId}) async {
    final qr = _lastScannedQr;
    if (qr == null || qr.isEmpty) {
      _errorMessage = 'Scan a ticket first before confirming entry.';
      notifyListeners();
      return null;
    }
    _isCheckingEntry = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await _repository.confirmSchoolEntry(
        qrPayload: qr,
        eventId: eventId,
      );
      _lastEntryResult = res;
      return res;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Unexpected error while confirming school entry.';
      return null;
    } finally {
      _isCheckingEntry = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearSpotResult() {
    _lastSpotResult = null;
    notifyListeners();
  }

  void reset() {
    _events = const [];
    _selectedEvent = null;
    _errorMessage = null;
    _lastScanResult = null;
    _lastEntryResult = null;
    _lastScannedQr = null;
    _lastSpotResult = null;
    _recentAttendance = const [];
    notifyListeners();
  }
}
