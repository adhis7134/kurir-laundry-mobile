class RiwayatStatus {
  final int idRiwayat;
  final int idTransaksi;
  final String? statusSebelumnya;
  final String statusBaru;
  final String? keterangan;
  final String waktuUbah;

  const RiwayatStatus({
    required this.idRiwayat,
    required this.idTransaksi,
    this.statusSebelumnya,
    required this.statusBaru,
    this.keterangan,
    required this.waktuUbah,
  });

  factory RiwayatStatus.fromJson(Map<String, dynamic> json) {
    return RiwayatStatus(
      idRiwayat: int.tryParse(json['id_riwayat']?.toString() ?? '') ?? 0,
      idTransaksi: int.tryParse(json['id_transaksi']?.toString() ?? '') ?? 0,
      statusSebelumnya: _opt(json['status_sebelumnya']),
      statusBaru: (json['status_baru'] ?? '').toString(),
      keterangan: _opt(json['keterangan']),
      waktuUbah: (json['waktu_ubah'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_riwayat': idRiwayat,
      'id_transaksi': idTransaksi,
      'status_sebelumnya': statusSebelumnya,
      'status_baru': statusBaru,
      'keterangan': keterangan,
      'waktu_ubah': waktuUbah,
    };
  }
}

String? _opt(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}
