import '../models/contact_models.dart';

abstract class ContactsRepository {
  Future<ContactsPayload> load();
}
