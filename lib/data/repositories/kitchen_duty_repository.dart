import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/kitchen_models.dart';

class KitchenDutyRepository {
  final ApiClient _api;

  KitchenDutyRepository(this._api);

  Future<KitchenConfig> fetchConfig() async {
    final data = await _api.get('/staff-app/kitchen/config/');
    return KitchenConfig.fromJson(data);
  }

  Future<KitchenScanResult> validateTicket({
    required String qrPayload,
    required int day,
    int memberIndex = 0,
  }) async {
    try {
      final data = await _api.post(
        '/staff-app/kitchen/validate/',
        body: {
          'qr_payload': qrPayload.trim(),
          'day': day,
          'member_index': memberIndex,
        },
      );
      return KitchenScanResult.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isUnauthorized &&
          !e.isNetworkError &&
          e.data != null &&
          e.data!.containsKey('status')) {
        return KitchenScanResult.fromJson(e.data!);
      }
      rethrow;
    }
  }

  Future<KitchenScanResult> confirmMeal({
    required String qrPayload,
    required int day,
    int memberIndex = 0,
  }) async {
    try {
      final data = await _api.post(
        '/staff-app/kitchen/confirm-meal/',
        body: {
          'qr_payload': qrPayload.trim(),
          'day': day,
          'member_index': memberIndex,
        },
      );
      return KitchenScanResult.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isUnauthorized &&
          !e.isNetworkError &&
          e.data != null &&
          e.data!.containsKey('status')) {
        return KitchenScanResult.fromJson(e.data!);
      }
      rethrow;
    }
  }
}
