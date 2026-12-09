class TourismProvince {
  const TourismProvince({required this.id, required this.name});

  final String id;
  final String name;

  factory TourismProvince.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String || name is! String) {
      throw const FormatException('Format data provinsi tidak dikenali.');
    }
    return TourismProvince(id: id, name: name);
  }
}
