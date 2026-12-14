import '../../../../core/constants/east_africa_time.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/availability_models.dart';

/// The signed-in professional's own bookable time. The professional is never sent: the server takes them from the
/// token, so nobody can publish time for someone else.
class AvailabilityRepository {
  AvailabilityRepository(this._api);
  final ApiClient _api;

  /// Own slots from [from] to [to], soonest first.
  Future<List<ProviderSlot>> mine({required DateTime from, required DateTime to}) {
    return _api.getList(
      '/api/v1/professionals/me/availability',
      ProviderSlot.fromJson,
      query: {'from': isoWithEat(from), 'to': isoWithEat(to), 'size': '200'},
    );
  }

  /// Cuts [startsAt]..[endsAt] into equal slots of [slotMinutes]. `equipmentModel` is sent for a home visit only.
  Future<List<ProviderSlot>> publish({
    required String facilityId,
    required ServiceFamily family,
    required ServiceMode mode,
    required DateTime startsAt,
    required DateTime endsAt,
    required int slotMinutes,
    EquipmentModel? equipmentModel,
  }) {
    return _api.postList(
      '/api/v1/professionals/me/availability',
      ProviderSlot.fromJson,
      body: {
        'facilityId': facilityId,
        'family': family.wire,
        'mode': mode.wire,
        if (mode == ServiceMode.homeVisit && equipmentModel != null) 'equipmentModel': equipmentModel.wire,
        'startsAt': isoWithEat(startsAt),
        'endsAt': isoWithEat(endsAt),
        'slotMinutes': slotMinutes,
      },
    );
  }

  Future<void> withdraw(String slotId) => _api.deleteNoContent('/api/v1/professionals/me/availability/$slotId');
}
