import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

class CameraService {
  CameraService() : _picker = ImagePicker();

  static const maxImageBytes = 1048576;
  final ImagePicker _picker;

  Future<Uint8List?> selectPhoto({required bool useCamera}) async {
    final file = await _picker.pickImage(
      source: useCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 78,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    if (await file.length() > maxImageBytes) {
      throw const FormatException('La imagen debe pesar hasta 1 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxImageBytes) {
      throw const FormatException('Selecciona una imagen de hasta 1 MB.');
    }
    return bytes;
  }
}
