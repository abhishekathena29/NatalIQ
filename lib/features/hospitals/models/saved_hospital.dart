/// A hospital or clinic the user saved to their own directory. Details live in
/// Google Maps (reviews, opening hours, directions); we only keep what's
/// needed to find it again and call it.
class SavedHospital {
  final String id;
  final String name;

  /// Area or city, added to the Maps search so the right branch comes up.
  final String area;
  final String phone;

  /// The user's own maternity unit — shown first, with a one-tap Call
  /// button on the Baby Movements and weekly cards. At most one.
  final bool isMyUnit;

  const SavedHospital({
    required this.id,
    required this.name,
    this.area = '',
    this.phone = '',
    this.isMyUnit = false,
  });

  String get mapsQuery => [name, area].where((s) => s.trim().isNotEmpty).join(', ');

  SavedHospital copyWith({bool? isMyUnit}) =>
      SavedHospital(id: id, name: name, area: area, phone: phone, isMyUnit: isMyUnit ?? this.isMyUnit);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'area': area,
        'phone': phone,
        'isMyUnit': isMyUnit,
      };

  factory SavedHospital.fromJson(Map<String, dynamic> json) => SavedHospital(
        id: json['id'] as String,
        name: json['name'] as String,
        area: json['area'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        isMyUnit: json['isMyUnit'] as bool? ?? false,
      );
}
