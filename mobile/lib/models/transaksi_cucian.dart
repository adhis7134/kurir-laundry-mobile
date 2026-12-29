import 'cucian_photo.dart';
import 'riwayat_status.dart';

class TransaksiCucian {
  final int idTransaksi;
  final String? kodeTransaksi;
  final String? clientUid;
  final int? idPelanggan;
  final String? kodePelanggan;
  final String namaPelanggan;
  final String? noHpPelanggan;
  final String? alamatJemput;
  final int idLaundry;
  final String? kodeLaundry;
  final String namaLaundry;
  final String? alamatLaundry;
  final String? catatanPakaian;
  final double? beratKg;
  final int totalBiaya;
  final String statusBayar;
  final String status;
  final String waktuKirim;
  final String? waktuAmbil;
  final List<CucianPhoto> fotoKotor;
  final List<CucianPhoto> fotoBersih;
  final List<RiwayatStatus> riwayatStatus;
  final bool isOfflineDraft;
  final List<String> localPhotoPaths;

  const TransaksiCucian({
    required this.idTransaksi,
    this.kodeTransaksi,
    this.clientUid,
    this.idPelanggan,
    this.kodePelanggan,
    required this.namaPelanggan,
    this.noHpPelanggan,
    this.alamatJemput,
    required this.idLaundry,
    this.kodeLaundry,
    required this.namaLaundry,
    this.alamatLaundry,
    this.catatanPakaian,
    this.beratKg,
    this.totalBiaya = 0,
    this.statusBayar = 'Belum Lunas',
    this.status = 'Dikirim ke Laundry',
    required this.waktuKirim,
    this.waktuAmbil,
    this.fotoKotor = const [],
    this.fotoBersih = const [],
    this.riwayatStatus = const [],
    this.isOfflineDraft = false,
    this.localPhotoPaths = const [],
  });

  bool get isSelesai => status == 'Selesai Diambil';
  bool get isSiapDiambil => status == 'Siap Diambil';
  bool get isLunas => statusBayar == 'Lunas';
  int get jumlahFotoKotor =>
      isOfflineDraft ? localPhotoPaths.length : fotoKotor.length;
  int get jumlahFotoBersih => fotoBersih.length;

  String get displayKode {
    if (isOfflineDraft) return 'DRAFT-OFFLINE';
    if (kodeTransaksi != null && kodeTransaksi!.isNotEmpty) {
      return kodeTransaksi!;
    }
    return 'TRX-#$idTransaksi';
  }

  factory TransaksiCucian.fromJson(Map<String, dynamic> json) {
    final kotorList = (json['foto_kotor'] as List<dynamic>? ?? [])
        .map((e) => CucianPhoto.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final bersihList = (json['foto_bersih'] as List<dynamic>? ?? [])
        .map((e) => CucianPhoto.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final historyList = (json['riwayat_status'] as List<dynamic>? ?? [])
        .map((e) => RiwayatStatus.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final localPaths = (json['local_photo_paths'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();

    return TransaksiCucian(
      idTransaksi: int.tryParse(json['id_transaksi']?.toString() ?? '') ?? 0,
      kodeTransaksi: _optStr(json['kode_transaksi']),
      clientUid: _optStr(json['client_uid']),
      idPelanggan: json['id_pelanggan'] == null
          ? null
          : int.tryParse(json['id_pelanggan'].toString()),
      kodePelanggan: _optStr(json['kode_pelanggan']),
      namaPelanggan: (json['nama_pelanggan'] ?? '').toString(),
      noHpPelanggan: _optStr(json['no_hp_pelanggan']),
      alamatJemput: _optStr(json['alamat_jemput']),
      idLaundry: int.tryParse(json['id_laundry']?.toString() ?? '') ?? 0,
      kodeLaundry: _optStr(json['kode_laundry']),
      namaLaundry: (json['nama_laundry'] ?? '').toString(),
      alamatLaundry: _optStr(json['alamat_laundry']),
      catatanPakaian: _optStr(json['catatan_pakaian']),
      beratKg: json['berat_kg'] == null
          ? null
          : double.tryParse(json['berat_kg'].toString()),
      totalBiaya: int.tryParse(json['total_biaya']?.toString() ?? '') ?? 0,
      statusBayar: (json['status_bayar'] ?? 'Belum Lunas').toString(),
      status: (json['status'] ?? 'Dikirim ke Laundry').toString(),
      waktuKirim: (json['waktu_kirim'] ?? '').toString(),
      waktuAmbil: _optStr(json['waktu_ambil']),
      fotoKotor: kotorList,
      fotoBersih: bersihList,
      riwayatStatus: historyList,
      isOfflineDraft: json['is_offline_draft'] == true,
      localPhotoPaths: localPaths,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_transaksi': idTransaksi,
      'kode_transaksi': kodeTransaksi,
      'client_uid': clientUid,
      'id_pelanggan': idPelanggan,
      'kode_pelanggan': kodePelanggan,
      'nama_pelanggan': namaPelanggan,
      'no_hp_pelanggan': noHpPelanggan,
      'alamat_jemput': alamatJemput,
      'id_laundry': idLaundry,
      'kode_laundry': kodeLaundry,
      'nama_laundry': namaLaundry,
      'alamat_laundry': alamatLaundry,
      'catatan_pakaian': catatanPakaian,
      'berat_kg': beratKg,
      'total_biaya': totalBiaya,
      'status_bayar': statusBayar,
      'status': status,
      'waktu_kirim': waktuKirim,
      'waktu_ambil': waktuAmbil,
      'foto_kotor': fotoKotor.map((e) => e.toJson()).toList(),
      'foto_bersih': fotoBersih.map((e) => e.toJson()).toList(),
      'riwayat_status': riwayatStatus.map((e) => e.toJson()).toList(),
      'is_offline_draft': isOfflineDraft,
      'local_photo_paths': localPhotoPaths,
    };
  }
}

class DashboardSummary {
  final int totalTransaksi;
  final int dikirim;
  final int siapDiambil;
  final int selesai;
  final int aktifBelumLunas;
  final int masukHariIni;
  final int selesaiHariIni;

  const DashboardSummary({
    this.totalTransaksi = 0,
    this.dikirim = 0,
    this.siapDiambil = 0,
    this.selesai = 0,
    this.aktifBelumLunas = 0,
    this.masukHariIni = 0,
    this.selesaiHariIni = 0,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalTransaksi: int.tryParse(json['total_transaksi']?.toString() ?? '') ?? 0,
      dikirim: int.tryParse(json['dikirim']?.toString() ?? '') ?? 0,
      siapDiambil: int.tryParse(json['siap_diambil']?.toString() ?? '') ?? 0,
      selesai: int.tryParse(json['selesai']?.toString() ?? '') ?? 0,
      aktifBelumLunas:
          int.tryParse(json['aktif_belum_lunas']?.toString() ?? '') ?? 0,
      masukHariIni: int.tryParse(json['masuk_hari_ini']?.toString() ?? '') ?? 0,
      selesaiHariIni:
          int.tryParse(json['selesai_hari_ini']?.toString() ?? '') ?? 0,
    );
  }

  factory DashboardSummary.fromList(List<TransaksiCucian> list) {
    var dikirim = 0;
    var siap = 0;
    var selesai = 0;
    var belumLunas = 0;
    for (final item in list) {
      if (item.status == 'Dikirim ke Laundry') dikirim++;
      if (item.status == 'Siap Diambil') siap++;
      if (item.status == 'Selesai Diambil') selesai++;
      if (!item.isLunas && !item.isSelesai) belumLunas++;
    }
    return DashboardSummary(
      totalTransaksi: list.length,
      dikirim: dikirim,
      siapDiambil: siap,
      selesai: selesai,
      aktifBelumLunas: belumLunas,
    );
  }
}

String? _optStr(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}
