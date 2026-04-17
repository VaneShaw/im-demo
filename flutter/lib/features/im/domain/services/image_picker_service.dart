import '../models/image_attachment.dart';

abstract class ImagePickerService {
  Future<ImageAttachment?> pickImageFromGallery();
}
