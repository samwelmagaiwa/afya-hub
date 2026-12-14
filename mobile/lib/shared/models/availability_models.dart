import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

enum SlotState {
  open,
  booked,
  withdrawn,
  unknown;

  static SlotState parse(Object? raw) => switch (raw) {
    'OPEN' => SlotState.open,
    'BOOKED' => SlotState.booked,
    'WITHDRAWN' => SlotState.withdrawn,
    _ => SlotState.unknown,
  };
}

/// One of the signed-in professional's own published slots (`ProviderSlot`).
@immutable
class ProviderSlot {
  const ProviderSlot({
    required this.id,
    required this.facilityId,
    required this.family,
    required this.mode,
    required this.startsAt,
    required this.endsAt,
    required this.state,
    this.equipmentModel,
  });

  factory ProviderSlot.fromJson(Json j) => ProviderSlot(
    id: reqString(j, 'id'),
    facilityId: reqString(j, 'facilityId'),
    family: ServiceFamily.parse(j['family']),
    mode: ServiceMode.parse(j['mode']),
    equipmentModel: j['equipmentModel'] == null ? null : EquipmentModel.parse(j['equipmentModel']),
    startsAt: reqDateTime(j, 'startsAt'),
    endsAt: reqDateTime(j, 'endsAt'),
    state: SlotState.parse(j['state']),
  );

  final String id;
  final String facilityId;
  final ServiceFamily family;
  final ServiceMode mode;
  final EquipmentModel? equipmentModel;
  final DateTime startsAt;
  final DateTime endsAt;
  final SlotState state;
}
