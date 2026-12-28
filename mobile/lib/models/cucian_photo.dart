class CucianPhoto {
  final int idFoto;
  final int idTransaksi;
  final String namaFileFoto;
  final String kategoriFoto; // 'Kotor' | 'Bersih_Struk'
  final String waktuFoto;
  final String url;
  final String? localPath;

  const CucianPhoto({
    required this.idFoto,
    required this.idTransaksi,
    required this.namaFileFoto,
    required this.kategoriFoto,
    required this.waktuFoto,
    required this.url,
    this.localPath,
  });

  bool get isKotor => kategoriFoto == 'Kotor';
  bool get isBersih => kategoriFoto == 'Bersih_Struk';

  factory CucianPhoto.fromJson(Map<String, dynamic> json) {
    return CucianPhoto(
      idFoto: int.tryParse(json['id_foto']?.toString() ?? '') ?? 0,
      idTransaksi: int.tryParse(json['id_transaksi']?.toString() ?? '') ?? 0,
      namaFileFoto: (json['nama_file_foto'] ?? '').toString(),
      kategoriFoto: (json['kategori_foto'] ?? 'Kotor').toString(),
      waktuFoto: (json['waktu_foto'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      localPath: json['local_path']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_foto': idFoto,
      'id_transaksi': idTransaksi,
      'nama_file_foto': namaFileFoto,
      'kategori_foto': kategoriFoto,
      'waktu_foto': waktuFoto,
      'url': url,
      if (localPath != null) 'local_path': localPath,
    };
  }
}
