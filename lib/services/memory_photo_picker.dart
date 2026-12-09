import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/travel_memory.dart';
import 'memories_service.dart';

typedef MemoryPhotoPicker = Future<List<MemoryPhoto>> Function(int remaining);

bool get canUseCamera =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

Future<MemoryPhoto?> takeMemoryPhoto() async {
  final photos = await pickMemoryPhotos(1, source: ImageSource.camera);
  return photos.firstOrNull;
}

Future<List<MemoryPhoto>> pickMemoryPhotos(
  int remaining, {
  ImageSource source = ImageSource.gallery,
}) async {
  final picker = ImagePicker();
  final List<XFile> files;
  if (remaining == 1) {
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
      requestFullMetadata: false,
    );
    files = file == null ? [] : [file];
  } else {
    files = await picker.pickMultiImage(
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
      limit: remaining,
      requestFullMetadata: false,
    );
  }
  if (files.length > remaining) {
    throw const MemoryException('Satu kenangan dapat berisi maksimal 4 foto.');
  }
  final photos = <MemoryPhoto>[];
  for (final file in files) {
    if (await file.length() > MemoriesService.maxPhotoBytes) {
      throw const MemoryException(
        'Ukuran setiap foto maksimal 2 MB. Pilih foto yang lebih kecil.',
      );
    }
    final photo = MemoryPhoto(bytes: await file.readAsBytes(), name: file.name);
    MemoriesService.validatePhoto(photo);
    try {
      final codec = await ui.instantiateImageCodec(
        photo.bytes,
        targetWidth: 1,
        targetHeight: 1,
      );
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      codec.dispose();
    } catch (_) {
      throw const MemoryException(
        'Foto ini tidak dapat dibaca. Pilih foto lain.',
      );
    }
    photos.add(photo);
  }
  return photos;
}
