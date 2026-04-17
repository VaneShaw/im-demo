import '../models/discover_models.dart';

abstract class DiscoverRepository {
  Future<DiscoverPayload> load();
}
