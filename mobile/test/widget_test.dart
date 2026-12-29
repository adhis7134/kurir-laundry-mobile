import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kurir_laundry_app/main.dart';
import 'package:kurir_laundry_app/models/laundry_partner.dart';
import 'package:kurir_laundry_app/models/pelanggan.dart';
import 'package:kurir_laundry_app/models/picked_photo.dart';
import 'package:kurir_laundry_app/models/transaksi_cucian.dart';
import 'package:kurir_laundry_app/screens/order_workspace_pane.dart';
import 'package:kurir_laundry_app/services/api_service.dart';
import 'package:kurir_laundry_app/services/local_storage_service.dart';
import 'package:kurir_laundry_app/state/app_controller.dart';
import 'package:kurir_laundry_app/utils/formatters.dart';

class _FakeStorage extends LocalStorageService {
  _FakeStorage() : super.base();

  String _url = 'http://127.0.0.1/kurir-laundry-api';
  String? _lastSync;

  @override
  Future<String> getServerUrl() async => _url;

  @override
  Future<void> setServerUrl(String url) async => _url = url;

  @override
  Future<String?> getLastSyncAt() async => _lastSync;

  @override
  Future<void> setLastSyncAt(String isoTime) async => _lastSync = isoTime;

  @override
  Future<void> saveCustomersCache(List<Pelanggan> items) async {}

  @override
  Future<List<Pelanggan>> loadCustomersCache() async => const [
        Pelanggan(
          idPelanggan: 1,
          kodePelanggan: 'PLG-0001',
          namaPelanggan: 'Ujang',
        ),
      ];

  @override
  Future<List<LaundryPartner>> loadLaundriesCache() async => const [
        LaundryPartner(
          idLaundry: 1,
          kodeLaundry: 'LND-0001',
          namaLaundry: 'Indomaret',
        ),
        LaundryPartner(
          idLaundry: 2,
          kodeLaundry: 'LND-0002',
          namaLaundry: 'Pink Laundry',
        ),
      ];

  @override
  Future<void> saveLaundriesCache(List<LaundryPartner> items) async {}

  @override
  Future<List<TransaksiCucian>> loadTransactionsCache() async => const [];

  @override
  Future<void> saveTransactionsCache(List<TransaksiCucian> items) async {}

  @override
  Future<void> upsertTransactionCache(TransaksiCucian item) async {}

  @override
  Future<List<String>> persistDraftPhotos(
    String clientUid,
    List<PickedPhoto> photos,
  ) async =>
      const [];

  @override
  Future<List<PickedPhoto>> loadDraftPhotosForUpload(
          TransaksiCucian draft) async =>
      const [];

  @override
  Future<void> saveOfflineDraft(TransaksiCucian draft) async {}

  @override
  Future<List<TransaksiCucian>> loadOfflineDrafts() async => const [];

  @override
  Future<void> deleteOfflineDraft(String clientUid) async {}

  @override
  Future<int> estimateCacheBytes() async => 2048;

  @override
  Future<void> clearReadCacheKeepDrafts() async {}
}

void main() {
  test('Formatters formats rupiah, date, and server URL cleanly', () {
    expect(Formatters.rupiah(25000), 'Rp 25.000');
    expect(Formatters.dateTimeShort('2026-12-28 21:30:00'), '28 Des 2026, 21:30');
    expect(
      Formatters.sanitizeServerUrl('192.168.1.5/kurir-laundry-api/index.php'),
      'http://192.168.1.5/kurir-laundry-api',
    );
    expect(
      Formatters.photoUrl('http://10.0.0.2/kurir-laundry-api/', 'baju.jpg'),
      'http://10.0.0.2/kurir-laundry-api/index.php?action=foto&file=baju.jpg',
    );
  });

  test('TransaksiCucian parses dirty and clean photos properly', () {
    final tx = TransaksiCucian.fromJson({
      'id_transaksi': 7,
      'nama_pelanggan': 'Adhi',
      'id_laundry': 2,
      'nama_laundry': 'Pink Laundry',
      'total_biaya': 18000,
      'status_bayar': 'Lunas',
      'status': 'Selesai Diambil',
      'waktu_kirim': '2026-12-28 10:00:00',
      'waktu_ambil': '2026-12-28 18:00:00',
      'foto_kotor': [
        {
          'id_foto': 1,
          'id_transaksi': 7,
          'nama_file_foto': 'kotor.jpg',
          'kategori_foto': 'Kotor',
          'waktu_foto': '2026-12-28 10:00:00',
          'url': 'http://localhost/kotor.jpg',
        },
      ],
      'foto_bersih': [
        {
          'id_foto': 2,
          'id_transaksi': 7,
          'nama_file_foto': 'bersih.jpg',
          'kategori_foto': 'Bersih_Struk',
          'waktu_foto': '2026-12-28 18:00:00',
          'url': 'http://localhost/bersih.jpg',
        },
      ],
    });

    expect(tx.jumlahFotoKotor, 1);
    expect(tx.jumlahFotoBersih, 1);
    expect(tx.isSelesai, isTrue);
    expect(tx.isLunas, isTrue);
  });

  testWidgets('KurirLaundryApp renders dashboard summary and active task',
      (WidgetTester tester) async {
    final mockClient = MockClient((request) async {
      final action = request.url.queryParameters['action'];
      if (action == 'pelanggan_list') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': [
              {
                'id_pelanggan': 1,
                'kode_pelanggan': 'PLG-0001',
                'nama_pelanggan': 'Budi Santoso',
              },
            ],
          }),
          200,
        );
      }
      if (action == 'laundry_list') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': [
              {
                'id_laundry': 1,
                'kode_laundry': 'LND-0001',
                'nama_laundry': 'Indomaret',
              },
              {
                'id_laundry': 2,
                'kode_laundry': 'LND-0002',
                'nama_laundry': 'Pink Laundry',
              },
            ],
          }),
          200,
        );
      }
      if (action == 'transaksi_list') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': [
              {
                'id_transaksi': 1,
                'kode_transaksi': 'TRX-20261228-0001',
                'id_pelanggan': 1,
                'kode_pelanggan': 'PLG-0001',
                'nama_pelanggan': 'Budi Santoso',
                'id_laundry': 2,
                'kode_laundry': 'LND-0002',
                'nama_laundry': 'Pink Laundry',
                'catatan_pakaian': '3 kemeja putih',
                'total_biaya': 15000,
                'status_bayar': 'Belum Lunas',
                'status': 'Dikirim ke Laundry',
                'waktu_kirim': '2026-12-28 12:00:00',
                'foto_kotor': const [],
                'foto_bersih': const [],
                'riwayat_status': const [],
              },
            ],
          }),
          200,
        );
      }
      if (action == 'dashboard') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'summary': {
              'total_transaksi': 1,
              'dikirim': 1,
              'siap_diambil': 0,
              'selesai': 0,
              'aktif_belum_lunas': 1,
            },
            'recent_active': const [],
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'status': 'ok'}), 200);
    });

    final controller = AppController(
      storage: _FakeStorage(),
      apiService: ApiService(
        baseUrl: 'http://127.0.0.1/kurir-laundry-api',
        client: mockClient,
      ),
    );

    await tester.pumpWidget(KurirLaundryApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Kurir Laundry'), findsOneWidget);
    expect(find.text('XAMPP Online'), findsOneWidget);
    expect(find.text('Tugas Aktif'), findsOneWidget);
    expect(find.text('Arsip Lampau'), findsOneWidget);
    expect(find.text('TRX-20261228-0001'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Pink Laundry'), findsOneWidget);
  });

  testWidgets('Wide Chrome layout renders split-pane and side-by-side photos',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mockClient = MockClient((request) async {
      final action = request.url.queryParameters['action'];
      if (action == 'pelanggan_list') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': [
              {
                'id_pelanggan': 2,
                'kode_pelanggan': 'PLG-0002',
                'nama_pelanggan': 'Siti Aminah',
              },
            ],
          }),
          200,
        );
      }
      if (action == 'laundry_list') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': [
              {
                'id_laundry': 1,
                'kode_laundry': 'LND-0001',
                'nama_laundry': 'Indomaret',
              },
            ],
          }),
          200,
        );
      }
      if (action == 'transaksi_list' || action == 'transaksi_detail') {
        final tx = {
          'id_transaksi': 10,
          'kode_transaksi': 'TRX-20261228-0010',
          'id_pelanggan': 2,
          'kode_pelanggan': 'PLG-0002',
          'nama_pelanggan': 'Siti Aminah',
          'id_laundry': 1,
          'kode_laundry': 'LND-0001',
          'nama_laundry': 'Indomaret',
          'catatan_pakaian': '2 sprei',
          'total_biaya': 20000,
          'status_bayar': 'Belum Lunas',
          'status': 'Siap Diambil',
          'waktu_kirim': '2026-12-28 09:00:00',
          'foto_kotor': const [],
          'foto_bersih': const [],
          'riwayat_status': [
            {
              'id_riwayat': 1,
              'id_transaksi': 10,
              'status_sebelumnya': null,
              'status_baru': 'Dikirim ke Laundry',
              'keterangan': 'Order cucian dicatat',
              'waktu_ubah': '2026-12-28 09:00:00',
            },
          ],
        };
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': action == 'transaksi_detail' ? tx : [tx],
          }),
          200,
        );
      }
      if (action == 'dashboard') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'summary': {
              'total_transaksi': 1,
              'dikirim': 0,
              'siap_diambil': 1,
              'selesai': 0,
              'aktif_belum_lunas': 1,
            },
            'recent_active': const [],
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'status': 'ok'}), 200);
    });

    final controller = AppController(
      storage: _FakeStorage(),
      apiService: ApiService(
        baseUrl: 'http://127.0.0.1/kurir-laundry-api',
        client: mockClient,
      ),
    );

    await tester.pumpWidget(KurirLaundryApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Aktif (1)'), findsOneWidget);
    expect(find.text('Dikirim (0)'), findsOneWidget);
    expect(find.text('Siap Ambil (1)'), findsOneWidget);
    expect(find.text('Belum Lunas (1)'), findsOneWidget);
    expect(
      tester.getTopRight(find.text('Belum Lunas (1)')).dx,
      lessThanOrEqualTo(
        tester.getTopRight(find.byType(OrderWorkspacePane)).dx,
      ),
    );
    expect(find.text('Komparasi Foto (Before / After)'), findsOneWidget);
    expect(find.text('Sebelum (Kotor) (0)'), findsOneWidget);
    expect(find.text('Sesudah (Bersih) (0)'), findsOneWidget);
  });
}
