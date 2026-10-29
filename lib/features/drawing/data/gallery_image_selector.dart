import 'package:image_picker/image_picker.dart';

import '../domain/repositories/image_selector.dart';

class GalleryImageSelector implements ImageSelector {
  GalleryImageSelector({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pickFromGallery() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    return file?.path;
  }
}
