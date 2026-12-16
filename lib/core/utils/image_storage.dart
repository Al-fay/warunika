import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:warunika/core/utils/id.dart';

class ImageStorage {
  ImageStorage._();
  static final ImageStorage instance = ImageStorage._();

  late final Directory _dir;

  Future<void> init() async {
    final base = await getApplicationCacheDirectory();
    _dir = Directory(p.join(base.path, 'product_images'));
    if (!await _dir.exists()) await _dir.create(recursive: true);
  }

  static final _safeName = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|png|webp)$',
  );

  File? fileOf(String? name) {
    if (name == null || !_safeName.hasMatch(name)) return null;
    return File(p.join(_dir.path, name));
  }

  Future<String> save(XFile picked) async {
    var ext = p.extension(picked.path).replaceFirst('.', '').toLowerCase();
    if (ext == 'jpeg') ext = 'jpg';
    if (!const {'jpg', 'png', 'webp'}.contains(ext)) ext = 'jpg';

    final name = '${generateId()}.$ext';
    await File(picked.path).copy(p.join(_dir.path, name));
    return name;
  }

  Future<void> delete(String? name) async {
    final file = fileOf(name);
    if (file != null && await file.exists()) await file.delete();
  }
}
