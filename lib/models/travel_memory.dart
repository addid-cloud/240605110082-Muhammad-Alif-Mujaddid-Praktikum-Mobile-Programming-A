import 'dart:convert';
import 'dart:typed_data';

class MemoryPhoto {
  const MemoryPhoto({required this.bytes, required this.name});
  final Uint8List bytes;
  final String name;

  Map<String, Object?> toJson() => {'name': name, 'data': base64Encode(bytes)};
  factory MemoryPhoto.fromJson(Map<String, Object?> json) => MemoryPhoto(
    bytes: base64Decode(json['data'] as String),
    name: json['name'] as String,
  );
}

class TravelMemory {
  const TravelMemory({
    required this.id,
    required this.authorEmail,
    required this.authorName,
    required this.destinationName,
    required this.region,
    required this.caption,
    required this.visitedAt,
    required this.createdAt,
    required this.photos,
    required this.likedBy,
    this.destinationId,
  });

  final String id;
  final String authorEmail;
  final String authorName;
  final String? destinationId;
  final String destinationName;
  final String region;
  final String caption;
  final DateTime visitedAt;
  final DateTime createdAt;
  final List<MemoryPhoto> photos;
  final List<String> likedBy;

  factory TravelMemory.fromJson(String id, Map<String, Object?> json) =>
      TravelMemory(
        id: id,
        authorEmail: json['authorEmail'] as String,
        authorName: json['authorName'] as String,
        destinationId: json['destinationId'] as String?,
        destinationName: json['destinationName'] as String,
        region: json['region'] as String,
        caption: json['caption'] as String,
        visitedAt: DateTime.parse(json['visitedAt'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
        photos: (json['photos'] as List)
            .map(
              (photo) =>
                  MemoryPhoto.fromJson(Map<String, Object?>.from(photo as Map)),
            )
            .toList(),
        likedBy: List<String>.from(json['likedBy'] as List),
      );
}

String memoryDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
