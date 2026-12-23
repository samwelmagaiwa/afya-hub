import '../../../../core/network/api_client.dart';
import '../../../../shared/models/json_helpers.dart';
import '../../../../shared/models/payout_models.dart';

/// Earnings and payouts for the signed-in professional. Every route answers for the caller only: the professional, the
/// destination and the state are never sent, and a request body has only the one field the API allows.
class PayoutRepository {
  PayoutRepository(this._api);
  final ApiClient _api;

  Future<PayoutBalance> balance() => _api.getObject('/api/v1/payouts/balance', PayoutBalance.fromJson);

  Future<PayoutAccount> account() => _api.getObject('/api/v1/payouts/account', PayoutAccount.fromJson);

  /// Sets or replaces the waiting number. The number becomes active only after the server's waiting time. It is sent
  /// once and never kept: the answer holds only masked numbers.
  Future<PayoutAccount> setNumber(String phoneNumber) =>
      _api.putObject('/api/v1/payouts/account', PayoutAccount.fromJson, body: {'phoneNumber': phoneNumber});

  Future<PayoutAccount> cancelPendingNumber() =>
      _api.deleteObject('/api/v1/payouts/account/pending', PayoutAccount.fromJson);

  /// Asks for [amount] whole shillings. [idempotencyKey] makes a retry return the first request, not a second one.
  Future<Payout> request({required int amount, required String idempotencyKey}) => _api.postObject(
    '/api/v1/payouts',
    Payout.fromJson,
    idempotencyKey: idempotencyKey,
    body: {'amount': amount},
  );

  Future<List<Payout>> mine({int limit = 20, int offset = 0}) => _api.getObject<List<Payout>>(
    '/api/v1/payouts',
    (j) => objectList(j, 'items', Payout.fromJson),
    query: {'limit': '$limit', 'offset': '$offset'},
  );

  Future<Payout> cancel(String id) => _api.postObject('/api/v1/payouts/$id/cancel', Payout.fromJson);
}
