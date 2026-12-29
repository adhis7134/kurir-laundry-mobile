class Pelanggan {
  final int idPelanggan;
  final String kodePelanggan;
  final String namaPelanggan;
  final String? noHp;
  final String? alamat;
  final int totalOrder;
  final int orderAktif;

  const Pelanggan({
    required this.idPelanggan,
    required this.kodePelanggan,
    required this.namaPelanggan,
    this.noHp,
    this.alamat,
    this.totalOrder = 0,
    this.orderAktif = 0,
  });

  factory Pelanggan.fromJson(Map<String, dynamic> json) {
    return Pelanggan(
      idPelanggan: int.tryParse(json['id_pelanggan']?.toString() ?? '') ?? 0,
      kodePelanggan: (json['kode_pelanggan'] ?? '').toString(),
      namaPelanggan: (json['nama_pelanggan'] ?? '').toString(),
      noHp: _optText(json['no_hp']),
      alamat: _optText(json['alamat']),
      totalOrder: int.tryParse(json['total_order']?.toString() ?? '') ?? 0,
      orderAktif: int.tryParse(json['order_aktif']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_pelanggan': idPelanggan,
      'kode_pelanggan': kodePelanggan,
      'nama_pelanggan': namaPelanggan,
      'no_hp': noHp,
      'alamat': alamat,
      'total_order': totalOrder,
      'order_aktif': orderAktif,
    };
  }
}

String? _optText(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}
