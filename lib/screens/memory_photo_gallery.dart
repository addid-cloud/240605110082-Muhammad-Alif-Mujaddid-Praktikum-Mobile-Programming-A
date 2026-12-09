import 'package:flutter/material.dart';

import '../models/travel_memory.dart';

class MemoryPhotoGallery extends StatefulWidget {
  const MemoryPhotoGallery({
    super.key,
    required this.photos,
    required this.destinationName,
  });
  final List<MemoryPhoto> photos;
  final String destinationName;

  @override
  State<MemoryPhotoGallery> createState() => _MemoryPhotoGalleryState();
}

class _MemoryPhotoGalleryState extends State<MemoryPhotoGallery> {
  int _index = 0;

  void _openPhoto(int selected) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: PageView.builder(
                controller: PageController(initialPage: selected),
                itemCount: widget.photos.length,
                itemBuilder: (context, index) => InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child: Image.memory(
                      widget.photos[index].bytes,
                      fit: BoxFit.contain,
                      semanticLabel:
                          'Foto ${index + 1} di ${widget.destinationName}',
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: IconButton.filled(
                  tooltip: 'Tutup foto',
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        children: [
          Positioned.fill(
            child: PageView.builder(
              key: PageStorageKey('photos-${widget.photos.first.name}'),
              itemCount: widget.photos.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) => Semantics(
                label:
                    'Perbesar foto ${index + 1} di ${widget.destinationName}',
                button: true,
                child: GestureDetector(
                  onTap: () => _openPhoto(index),
                  child: Image.memory(
                    widget.photos[index].bytes,
                    fit: BoxFit.cover,
                    cacheWidth: 1000,
                    errorBuilder: (_, error, stack) => const ColoredBox(
                      color: Color(0xFFE5EDDE),
                      child: Center(
                        child: Icon(Icons.broken_image_outlined, size: 40),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.photos.length > 1)
            Positioned(
              right: 14,
              top: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  child: Text(
                    '${_index + 1}/${widget.photos.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ),
          if (widget.photos.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.photos.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: index == _index ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: index == _index ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
