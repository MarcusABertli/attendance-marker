import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/attendance_result.dart';
import '../models/entry_result.dart';
import '../models/spot_registration_models.dart';
import '../models/staff_group.dart';

class EventDutyRepository {
  final ApiClient _api;

  EventDutyRepository(this._api);

  Future<List<AssignedEvent>> fetchAssignedEvents() async {
    final data = await _api.get('/staff-app/events/');
    final raw = data['events'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AssignedEvent.fromJson)
        .toList();
  }

  Future<AttendanceScanResult> scanAttendance({
    required String qrPayload,
    required int eventId,
  }) async {
    try {
      final data = await _api.post(
        '/staff-app/attendance/scan/',
        body: {
          'qr_payload': qrPayload.trim(),
          'event_id': eventId,
        },
      );
      return AttendanceScanResult.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isUnauthorized &&
          !e.isNetworkError &&
          e.data != null &&
          e.data!.containsKey('status')) {
        return AttendanceScanResult.fromJson(e.data!);
      }
      rethrow;
    }
  }

  Future<List<AttendanceRecordItem>> fetchRecentAttendance(int eventId) async {
    final data = await _api.get('/staff-app/events/$eventId/attendance/');
    final raw = data['records'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AttendanceRecordItem.fromJson)
        .toList();
  }

  Future<SpotRegistrationResult> createSpotRegistration(
    SpotRegistrationRequest request,
  ) async {
    final data = await _api.post(
      '/staff-app/spot-registration/',
      body: request.toJson(),
    );
    return SpotRegistrationResult.fromJson(data);
  }

  Future<SchoolEntryResult> checkSchoolEntry({
    required String qrPayload,
    int? eventId,
  }) async {
    try {
      final body = <String, dynamic>{'qr_payload': qrPayload.trim()};
      if (eventId != null) body['event_id'] = eventId;
      final data = await _api.post('/staff-app/entry/check/', body: body);
      return SchoolEntryResult.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isUnauthorized &&
          !e.isNetworkError &&
          e.data != null &&
          e.data!.containsKey('status')) {
        return SchoolEntryResult.fromJson(e.data!);
      }
      rethrow;
    }
  }

  Future<SchoolEntryResult> confirmSchoolEntry({
    required String qrPayload,
    int? eventId,
  }) async {
    try {
      final body = <String, dynamic>{'qr_payload': qrPayload.trim()};
      if (eventId != null) body['event_id'] = eventId;
      final data = await _api.post('/staff-app/entry/confirm/', body: body);
      return SchoolEntryResult.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isUnauthorized &&
          !e.isNetworkError &&
          e.data != null &&
          e.data!.containsKey('status')) {
        return SchoolEntryResult.fromJson(e.data!);
      }
      rethrow;
    }
  }
}
