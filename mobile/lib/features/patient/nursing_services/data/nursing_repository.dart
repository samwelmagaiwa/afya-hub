import '../../../../core/network/api_client.dart';
import '../../../../shared/models/clinical_models.dart';

/// The catalogue of published nursing procedures. Anyone signed in may read it. It holds nothing until clinical
/// governance writes it, so an empty list is a normal state.
class NursingRepository {
  NursingRepository(this._api);
  final ApiClient _api;

  Future<List<NursingProcedure>> procedures() =>
      _api.getList('/api/v1/nursing/procedures', NursingProcedure.fromJson);

  Future<NursingProcedure> procedure(String code) =>
      _api.getObject('/api/v1/nursing/procedures/$code', NursingProcedure.fromJson);
}
