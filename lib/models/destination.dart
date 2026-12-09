class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.region,
    required this.category,
    required this.description,
    required this.rating,
    required this.price,
    required this.duration,
    required this.emoji,
    required this.colorValue,
    required this.tags,
    this.imageUrl,
    this.address,
    this.placeId,
    this.provinceId,
    this.mapUrl,
  });

  final String id;
  final String name;
  final String region;
  final String category;
  final String description;
  final double rating;
  final String price;
  final String duration;
  final String emoji;
  final int colorValue;
  final List<String> tags;
  final String? imageUrl;
  final String? address;
  final String? placeId;
  final String? provinceId;
  final String? mapUrl;

  factory Destination.fromJson(Map<String, Object?> json) {
    return Destination(
      id: json['id']! as String,
      name: json['name']! as String,
      region: json['region']! as String,
      category: json['category']! as String,
      description: json['description']! as String,
      rating: (json['rating']! as num).toDouble(),
      price: json['price']! as String,
      duration: json['duration']! as String,
      emoji: json['emoji']! as String,
      colorValue: json['colorValue']! as int,
      tags: (json['tags']! as List<Object?>).cast<String>(),
      imageUrl: json['imageUrl'] as String?,
      address: json['address'] as String?,
      placeId: json['placeId'] as String?,
      provinceId: json['provinceId'] as String?,
      mapUrl: json['mapUrl'] as String?,
    );
  }

  factory Destination.fromTourismApi(
    Map<String, dynamic> json, {
    required String provinceId,
    required String provinceName,
  }) {
    final apiCategories =
        (json['categories'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<String>()
            .toList();
    final category = json['main_category'] as String? ?? 'Wisata';
    final placeId = json['place_id'] as String? ?? '';
    final categoryLower = category.toLowerCase();

    return Destination(
      id: '$provinceId:$placeId',
      name: json['name'] as String? ?? 'Destinasi wisata',
      region: provinceName,
      category: category,
      description: json['about'] as String? ?? 'Deskripsi belum tersedia.',
      rating: double.tryParse('${json['rating']}') ?? 0,
      price: 'Cek informasi di lokasi',
      duration: 'Atur perjalananmu',
      emoji:
          categoryLower.contains('pantai') ||
              categoryLower.contains('pemandangan')
          ? '🏝️'
          : categoryLower.contains('cagar alam') ||
                categoryLower.contains('alam')
          ? '🌿'
          : categoryLower.contains('museum') ||
                categoryLower.contains('candi') ||
                categoryLower.contains('pura')
          ? '🏛️'
          : '📍',
      colorValue: 0xFF47745C,
      tags: apiCategories.isEmpty ? [category] : apiCategories,
      imageUrl: json['image'] as String?,
      address: json['address'] as String?,
      placeId: placeId.isEmpty ? null : placeId,
      provinceId: provinceId,
      mapUrl: json['link'] as String?,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'region': region,
    'category': category,
    'description': description,
    'rating': rating,
    'price': price,
    'duration': duration,
    'emoji': emoji,
    'colorValue': colorValue,
    'tags': tags,
    'imageUrl': imageUrl,
    'address': address,
    'placeId': placeId,
    'provinceId': provinceId,
    'mapUrl': mapUrl,
  };
}
