import 'package:image_picker/image_picker.dart';

import '../../domain/models/image_attachment.dart';
import '../../domain/services/image_picker_service.dart';

class DeviceImagePickerService implements ImagePickerService {
  DeviceImagePickerService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<ImageAttachment?> pickImageFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
      maxWidth: 1800,
      requestFullMetadata: false,
    );

    if (file == null) {
      return null;
    }

    final name = file.name.trim().isEmpty ? '图片消息' : file.name;
    return ImageAttachment(name: name, sourcePath: file.path);
  }
}
