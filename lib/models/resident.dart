class Resident {
  const Resident({
    required this.id,
    required this.name,
    required this.phone,
    this.parcel,
  });

  final String id;
  final String name;
  final String phone;
  final int? parcel;
}
