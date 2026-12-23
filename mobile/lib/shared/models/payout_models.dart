import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

/// What a professional has earned and what can be withdrawn, in whole Tanzanian shillings, exactly as the books say.
/// The app never adds, subtracts or rounds these.
@immutable
class PayoutBalance {
  const PayoutBalance({
    required this.availableAmount,
    required this.inHoldAmount,
    required this.notCompletedAmount,
    required this.disputedAmount,
    required this.committedAmount,
    required this.shortfallAmount,
    required this.minimumAmount,
    required this.maximumAmount,
    required this.holdDays,
    required this.destinationReady,
    required this.payoutOpen,
    required this.currency,
  });

  factory PayoutBalance.fromJson(Json j) => PayoutBalance(
    availableAmount: reqInt(j, 'availableAmount'),
    inHoldAmount: reqInt(j, 'inHoldAmount'),
    notCompletedAmount: reqInt(j, 'notCompletedAmount'),
    disputedAmount: reqInt(j, 'disputedAmount'),
    committedAmount: reqInt(j, 'committedAmount'),
    shortfallAmount: reqInt(j, 'shortfallAmount'),
    minimumAmount: reqInt(j, 'minimumAmount'),
    maximumAmount: reqInt(j, 'maximumAmount'),
    holdDays: reqInt(j, 'holdDays'),
    destinationReady: reqBool(j, 'destinationReady'),
    payoutOpen: reqBool(j, 'payoutOpen'),
    currency: reqString(j, 'currency'),
  );

  final int availableAmount;
  final int inHoldAmount;
  final int notCompletedAmount;
  final int disputedAmount;
  final int committedAmount;
  final int shortfallAmount;
  final int minimumAmount;
  final int maximumAmount;
  final int holdDays;
  final bool destinationReady;
  final bool payoutOpen;
  final String currency;

  /// The most that can be asked for now: the smaller of what is available and the cap. Only a hint for the form; the
  /// server decides.
  int get askableMaximum => availableAmount < maximumAmount ? availableAmount : maximumAmount;

  /// Whether the form can be offered at all (a number is active, nothing is open, enough is available).
  bool get canAsk => destinationReady && !payoutOpen && availableAmount >= minimumAmount;
}

/// The payout number. Both values are masked by the server (`255*****678`); the full number is never returned.
@immutable
class PayoutAccount {
  const PayoutAccount({this.activeNumber, this.activeSince, this.pendingNumber, this.pendingEffectiveAt});

  factory PayoutAccount.fromJson(Json j) => PayoutAccount(
    activeNumber: optString(j, 'activeNumber'),
    activeSince: optDateTime(j, 'activeSince'),
    pendingNumber: optString(j, 'pendingNumber'),
    pendingEffectiveAt: optDateTime(j, 'pendingEffectiveAt'),
  );

  final String? activeNumber;
  final DateTime? activeSince;
  final String? pendingNumber;
  final DateTime? pendingEffectiveAt;

  bool get hasActive => activeNumber != null;
  bool get hasPending => pendingNumber != null;
}

/// One payout request. [destination] is the masked number it was asked to go to.
@immutable
class Payout {
  const Payout({
    required this.id,
    required this.amount,
    required this.currency,
    required this.status,
    required this.destination,
    required this.createdAt,
    this.settledAt,
  });

  factory Payout.fromJson(Json j) => Payout(
    id: reqString(j, 'id'),
    amount: reqInt(j, 'amount'),
    currency: reqString(j, 'currency'),
    status: PayoutStatus.parse(j['status']),
    destination: reqString(j, 'destination'),
    createdAt: reqDateTime(j, 'createdAt'),
    settledAt: optDateTime(j, 'settledAt'),
  );

  final String id;
  final int amount;
  final String currency;
  final PayoutStatus status;
  final String destination;
  final DateTime createdAt;
  final DateTime? settledAt;
}
