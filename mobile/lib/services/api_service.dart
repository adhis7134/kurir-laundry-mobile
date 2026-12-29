import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/laundry_partner.dart';
import '../models/pelanggan.dart';
import '../models/picked_photo.dart';
import '../models/transaksi_cucian.dart';
import '../utils/formatters.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class DashboardResult {
  final DashboardSummary summary;
  final List<TransaksiCucian> recentActive;

  const DashboardResult({
    required this.summary,
    required this.recentActive,
  });
}

class ApiService {
  final http.Client _client;
  String _baseUrl;

  ApiService({
    required String baseUrl,
    http.Client? client,
  })  : _baseUrl = Formatters.sanitizeServerUrl(baseUrl),
        _client = client ?? http.Client();

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String newUrl) {
    _baseUrl = Formatters.sanitizeServerUrl(newUrl);
  }

  Uri _endpoint(String action, [Map<String, String>? query]) {
    final params = <String, String>{'action': action, ...?query};
    return Uri.parse('$_baseUrl/index.php').replace(queryParameters: params);
  }

  Future<Map<String, dynamic>> _getJson(String action,
      [Map<String, String>? query]) async {
    try {
      final response = await _client
          .get(_endpoint(action, query))
          .timeout(const Duration(seconds: 10));
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
          'Koneksi ke server XAMPP timeout. Periksa Apache dan jaringan.');
    } on http.ClientException {
      throw const ApiException(
          'Tidak dapat terhubung ke server XAMPP. Pastikan Apache aktif dan alamat server benar.');
    } catch (e) {
      throw ApiException('Gagal menghubungi server: $e');
    }
  }

  Future<Map<String, dynamic>> _postJson(
      String action, Map<String, dynamic> body) async {
    try {
      final response = await _client
          .post(
            _endpoint(action),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 12));
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Waktu koneksi habis saat mengirim data.');
    } on http.ClientException {
      throw const ApiException(
          'Server XAMPP tidak terjangkau. Periksa IP server atau status Apache.');
    } catch (e) {
      throw ApiException('Gagal mengirim data: $e');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'Respons server tidak valid (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 400 || decoded['status'] == 'error') {
      throw ApiException(
        (decoded['message'] ?? 'Permintaan gagal').toString(),
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  Future<String> ping() async {
    final json = await _getJson('ping');
    return (json['message'] ?? 'Terhubung').toString();
  }

  Future<DashboardResult> fetchDashboard() async {
    final json = await _getJson('dashboard');
    final summary = DashboardSummary.fromJson(
      Map<String, dynamic>.from(json['summary'] as Map? ?? {}),
    );
    final recent = (json['recent_active'] as List<dynamic>? ?? [])
        .map((e) =>
            TransaksiCucian.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return DashboardResult(summary: summary, recentActive: recent);
  }

  Future<List<Pelanggan>> fetchCustomers() async {
    final json = await _getJson('pelanggan_list');
    final rows = json['data'] as List<dynamic>? ?? [];
    return rows
        .map((e) => Pelanggan.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Pelanggan> saveCustomer({
    int? idPelanggan,
    required String namaPelanggan,
    String? noHp,
    String? alamat,
  }) async {
    final json = await _postJson('pelanggan_save', {
      'id_pelanggan': ?idPelanggan,
      'nama_pelanggan': namaPelanggan,
      'no_hp': noHp ?? '',
      'alamat': alamat ?? '',
    });
    return Pelanggan.fromJson(
      Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  Future<void> deleteCustomer(int idPelanggan) async {
    await _postJson('pelanggan_delete', {'id_pelanggan': idPelanggan});
  }

  Future<List<LaundryPartner>> fetchLaundries() async {
    final json = await _getJson('laundry_list');
    final rows = json['data'] as List<dynamic>? ?? [];
    return rows
        .map(
            (e) => LaundryPartner.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<LaundryPartner> saveLaundry({
    int? idLaundry,
    required String namaLaundry,
    String? alamat,
    String? noHp,
  }) async {
    final json = await _postJson('laundry_save', {
      'id_laundry': ?idLaundry,
      'nama_laundry': namaLaundry,
      'alamat': alamat ?? '',
      'no_hp': noHp ?? '',
    });
    return LaundryPartner.fromJson(
      Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  Future<void> deleteLaundry(int idLaundry) async {
    await _postJson('laundry_delete', {'id_laundry': idLaundry});
  }

  Future<List<TransaksiCucian>> fetchTransactions({
    String status = '',
    int idLaundry = 0,
    String query = '',
    int limit = 100,
  }) async {
    final params = <String, String>{'limit': '$limit'};
    if (status.isNotEmpty) params['status'] = status;
    if (idLaundry > 0) params['id_laundry'] = '$idLaundry';
    if (query.trim().isNotEmpty) params['q'] = query.trim();

    final json = await _getJson('transaksi_list', params);
    final rows = json['data'] as List<dynamic>? ?? [];
    return rows
        .map((e) =>
            TransaksiCucian.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<TransaksiCucian> fetchTransactionDetail(int idTransaksi) async {
    final json = await _getJson('transaksi_detail', {'id': '$idTransaksi'});
    return TransaksiCucian.fromJson(
      Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  Future<TransaksiCucian> createTransaction({
    int? idPelanggan,
    required String namaPelanggan,
    String? noHpPelanggan,
    String? alamatJemput,
    required int idLaundry,
    String? catatanPakaian,
    double? beratKg,
    int totalBiaya = 0,
    String statusBayar = 'Belum Lunas',
    String status = 'Dikirim ke Laundry',
    String? clientUid,
    String? waktuKirim,
    List<PickedPhoto> photos = const [],
  }) async {
    try {
      final request =
          http.MultipartRequest('POST', _endpoint('transaksi_create'));
      if (idPelanggan != null && idPelanggan > 0) {
        request.fields['id_pelanggan'] = '$idPelanggan';
      }
      request.fields['nama_pelanggan'] = namaPelanggan;
      request.fields['no_hp_pelanggan'] = noHpPelanggan ?? '';
      request.fields['alamat_jemput'] = alamatJemput ?? '';
      request.fields['id_laundry'] = '$idLaundry';
      request.fields['catatan_pakaian'] = catatanPakaian ?? '';
      if (beratKg != null) request.fields['berat_kg'] = '$beratKg';
      request.fields['total_biaya'] = '$totalBiaya';
      request.fields['status_bayar'] = statusBayar;
      request.fields['status'] = status;
      request.fields['kategori_foto'] = 'Kotor';
      if (clientUid != null && clientUid.isNotEmpty) {
        request.fields['client_uid'] = clientUid;
      }
      if (waktuKirim != null && waktuKirim.isNotEmpty) {
        request.fields['waktu_kirim'] = waktuKirim;
      }

      for (final photo in photos) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'foto[]',
            photo.bytes,
            filename: photo.name,
          ),
        );
      }

      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      final json = _decodeResponse(response);
      return TransaksiCucian.fromJson(
        Map<String, dynamic>.from(json['data'] as Map),
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Waktu koneksi habis saat upload transaksi.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat terhubung ke server XAMPP.');
    } catch (e) {
      throw ApiException('Gagal mengirim transaksi: $e');
    }
  }

  Future<TransaksiCucian> updateTransaction({
    required int idTransaksi,
    String? namaPelanggan,
    String? noHpPelanggan,
    String? alamatJemput,
    int? idLaundry,
    String? catatanPakaian,
    double? beratKg,
    int? totalBiaya,
    String? statusBayar,
    String? status,
  }) async {
    final payload = <String, dynamic>{'id_transaksi': idTransaksi};
    if (namaPelanggan != null) payload['nama_pelanggan'] = namaPelanggan;
    if (noHpPelanggan != null) payload['no_hp_pelanggan'] = noHpPelanggan;
    if (alamatJemput != null) payload['alamat_jemput'] = alamatJemput;
    if (idLaundry != null) payload['id_laundry'] = idLaundry;
    if (catatanPakaian != null) payload['catatan_pakaian'] = catatanPakaian;
    if (beratKg != null) payload['berat_kg'] = beratKg;
    if (totalBiaya != null) payload['total_biaya'] = totalBiaya;
    if (statusBayar != null) payload['status_bayar'] = statusBayar;
    if (status != null) payload['status'] = status;

    final json = await _postJson('transaksi_update', payload);
    return TransaksiCucian.fromJson(
      Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  Future<TransaksiCucian> uploadPhotos({
    required int idTransaksi,
    required String kategoriFoto,
    required List<PickedPhoto> photos,
    String? nextStatus,
    String? statusBayar,
    double? beratKg,
    int? totalBiaya,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _endpoint('upload_foto'));
      request.fields['id_transaksi'] = '$idTransaksi';
      request.fields['kategori_foto'] = kategoriFoto;
      if (nextStatus != null) request.fields['status'] = nextStatus;
      if (statusBayar != null) request.fields['status_bayar'] = statusBayar;
      if (beratKg != null) request.fields['berat_kg'] = '$beratKg';
      if (totalBiaya != null) request.fields['total_biaya'] = '$totalBiaya';

      for (final photo in photos) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'foto[]',
            photo.bytes,
            filename: photo.name,
          ),
        );
      }

      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      final json = _decodeResponse(response);
      return TransaksiCucian.fromJson(
        Map<String, dynamic>.from(json['data'] as Map),
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Waktu koneksi habis saat upload foto.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat terhubung ke server XAMPP.');
    } catch (e) {
      throw ApiException('Gagal mengunggah foto: $e');
    }
  }

  Future<TransaksiCucian> deletePhoto(int idFoto) async {
    final json = await _postJson('hapus_foto', {'id_foto': idFoto});
    return TransaksiCucian.fromJson(
      Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  Future<void> deleteTransaction(int idTransaksi) async {
    await _postJson('transaksi_delete', {'id_transaksi': idTransaksi});
  }
}
