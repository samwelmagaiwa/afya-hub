import '../../../../core/network/api_client.dart';
import '../../../../shared/models/payment_models.dart';

/// Paying for an appointment. The request names the appointment and nothing else: the amount, currency and breakdown
/// are the price stored on the appointment, so the app cannot ask to pay a different amount.
class PaymentRepository {
  PaymentRepository(this._api);
  final ApiClient _api;

  /// Opens the payment, or returns the live one for the appointment. [idempotencyKey] makes a retry after a dropped
  /// connection return the same payment.
  Future<Payment> open({required String appointmentId, required String idempotencyKey}) => _api.postObject(
    '/api/v1/payments/intents',
    Payment.fromJson,
    idempotencyKey: idempotencyKey,
    body: {'appointmentId': appointmentId},
  );

  /// Only the account that opened the payment can read it. The status becomes `SUCCEEDED` only after the provider's
  /// verified callback, so this is polled, never assumed.
  Future<Payment> get(String id) => _api.getObject('/api/v1/payments/$id', Payment.fromJson);
}
