import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

class PickedLocalFile {
  final String name;
  final String? path;
  final int? size;

  const PickedLocalFile({
    required this.name,
    this.path,
    this.size,
  });

  factory PickedLocalFile.fromPlatformFile(PlatformFile file) {
    return PickedLocalFile(
      name: file.name,
      path: file.path,
      size: file.lengthSync(),
    );
  }

  factory PickedLocalFile.fromXFile(XFile file, {required int size}) {
    return PickedLocalFile(
      name: file.name,
      path: file.path,
      size: size,
    );
  }
}
