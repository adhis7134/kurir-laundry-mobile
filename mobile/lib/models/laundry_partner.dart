class LaundryPartner {
  final int idLaundry;
  final String? kodeLaundry;
  final String namaLaundry;
  final String? alamat;
  final String? noHp;
  final int totalOrder;
  final int orderAktif;

  const LaundryPartner({
    required this.idLaundry,
    this.kodeLaundry,
    required this.namaLaundry,
    this.alamat,
    this.noHp,
    this.totalOrder = 0,
    this.orderAktif = 0,
  });

  factory LaundryPartner.fromJson(Map<String, dynamic> json) {
    return LaundryPartner(
      idLaundry: _asInt(json['id_laundry']),
      kodeLaundry: _nullableText(json['kode_laundry']),
      namaLaundry: (json['nama_laundry'] ?? '').toString(),
      alamat: _nullableText(json['alamat']),
      noHp: _nullableText(json['no_hp']),
      totalOrder: _asInt(json['total_order']),
      orderAktif: _asInt(json['order_aktif']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_laundry': idLaundry,
      'kode_laundry': kodeLaundry,
      'nama_laundry': namaLaundry,
      'alamat': alamat,
      'no_hp': noHp,
      'total_order': totalOrder,
      'order_aktif': orderAktif,
    };
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String? _nullableText(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
