import '../../../../core/network/api_client.dart';
import '../../../../shared/models/appointment_models.dart';

/// The in-app inbox. Entries name an appointment but carry no name, time or place.
class NotificationRepository {
  NotificationRepository(this._api);
  final ApiClient _api;

  Future<Inbox> inbox({bool unreadOnly = false}) => _api.getObject(
        '/api/v1/notifications',
        Inbox.fromJson,
        query: {'unreadOnly': unreadOnly ? 'true' : null, 'size': '50'},
      );

  Future<void> markRead(String id) => _api.postNoContent('/api/v1/notifications/$id/read');

  Future<void> markAllRead() => _api.postNoContent('/api/v1/notifications/read-all');
}
