import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

class PickedPhoto {
  final String name;
  final String path;
  final Uint8List bytes;

  const PickedPhoto({
    required this.name,
    required this.path,
    required this.bytes,
  });

  static Future<PickedPhoto> fromXFile(XFile file) async {
    final bytes = await file.readAsBytes();
    final rawName = file.name.trim();
    final safeName = rawName.isEmpty
        ? 'foto_${DateTime.now().millisecondsSinceEpoch}.jpg'
        : (rawName.contains('.') ? rawName : '$rawName.jpg');
    return PickedPhoto(
      name: safeName,
      path: file.path,
      bytes: bytes,
    );
  }
}
