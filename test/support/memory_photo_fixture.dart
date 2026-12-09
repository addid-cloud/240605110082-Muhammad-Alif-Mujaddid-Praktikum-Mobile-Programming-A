import 'dart:io';

import 'package:flutter_application_1/models/travel_memory.dart';

MemoryPhoto memoryPhotoFixture() => MemoryPhoto(
  bytes: File('assets/images/raja-ampat.jpg').readAsBytesSync(),
  name: 'perjalanan.jpg',
);
