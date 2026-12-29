import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:uuid/uuid.dart';

import '../models/laundry_partner.dart';
import '../models/pelanggan.dart';
import '../models/picked_photo.dart';
import '../models/transaksi_cucian.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../utils/formatters.dart';

class SaveTransactionOutcome {
  final bool savedOffline;
  final String message;
  final TransaksiCucian? transaction;

  const SaveTransactionOutcome({
    required this.savedOffline,
    required this.message,
    this.transaction,
  });
}

class AppController extends ChangeNotifier {
  final LocalStorageService storage;
  late ApiService api;
  final Uuid _uuid = const Uuid();

  String _serverUrl = LocalStorageService.defaultServerUrl;
  String? _lastSyncAt;
  bool _isOnline = false;
  bool _isLoading = false;
  bool _isSyncing = false;
  String? _statusMessage;

  DashboardSummary _summary = const DashboardSummary();
  List<Pelanggan> _customers = const [];
  List<LaundryPartner> _laundries = const [];
  List<TransaksiCucian> _transactions = const [];
  List<TransaksiCucian> _offlineDrafts = const [];
  int _cacheBytes = 0;

  AppController({
    LocalStorageService? storage,
    ApiService? apiService,
  }) : storage = storage ?? LocalStorageService() {
    api = apiService ?? ApiService(baseUrl: _serverUrl);
  }

  String get serverUrl => _serverUrl;
  String? get lastSyncAt => _lastSyncAt;
  bool get isOnline => _isOnline;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get statusMessage => _statusMessage;
  DashboardSummary get summary => _summary;
  List<Pelanggan> get customers => _customers;
  List<LaundryPartner> get laundries => _laundries;
  List<TransaksiCucian> get transactions => _transactions;
  List<TransaksiCucian> get offlineDrafts => _offlineDrafts;
  int get cacheBytes => _cacheBytes;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      _serverUrl = await storage.getServerUrl();
      _lastSyncAt = await storage.getLastSyncAt();
      api.updateBaseUrl(_serverUrl);

      _customers = await storage.loadCustomersCache();
      _laundries = await storage.loadLaundriesCache();
      _transactions = await storage.loadTransactionsCache();
      _offlineDrafts = await storage.loadOfflineDrafts();
      _summary = DashboardSummary.fromList(_transactions);
      _cacheBytes = await storage.estimateCacheBytes();
    } catch (_) {
      // Tetap lanjut agar UI tidak terblokir bila storage awal belum siap.
    }

    _isLoading = false;
    notifyListeners();

    await refreshAll();
  }

  Future<void> refreshAll() async {
    _isLoading = true;
    _statusMessage = null;
    notifyListeners();

    try {
      final customersFuture = api.fetchCustomers();
      final laundriesFuture = api.fetchLaundries();
      final txFuture = api.fetchTransactions(limit: 100);
      final dashFuture = api.fetchDashboard();

      final customers = await customersFuture;
      final laundries = await laundriesFuture;
      final transactions = await txFuture;
      final dashboard = await dashFuture;

      _customers = customers;
      _laundries = laundries;
      _transactions = transactions;
      _summary = dashboard.summary;
      _isOnline = true;
      _lastSyncAt = DateTime.now().toIso8601String();

      await storage.saveCustomersCache(customers);
      await storage.saveLaundriesCache(laundries);
      await storage.saveTransactionsCache(transactions);
      await storage.setLastSyncAt(_lastSyncAt!);
      _offlineDrafts = await storage.loadOfflineDrafts();
      _cacheBytes = await storage.estimateCacheBytes();
    } on ApiException catch (e) {
      _isOnline = false;
      _statusMessage = e.message;
      _summary = DashboardSummary.fromList(_transactions);
    } catch (e) {
      _isOnline = false;
      _statusMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> testAndSaveServerUrl(String inputUrl) async {
    final clean = Formatters.sanitizeServerUrl(inputUrl);
    if (clean.isEmpty) {
      throw const ApiException('Alamat server tidak boleh kosong.');
    }
    _serverUrl = clean;
    api.updateBaseUrl(clean);
    await storage.setServerUrl(clean);

    try {
      final message = await api.ping();
      _isOnline = true;
      _statusMessage = null;
      notifyListeners();
      await refreshAll();
      return message;
    } on ApiException {
      _isOnline = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<SaveTransactionOutcome> createTransaction({
    int? idPelanggan,
    required String namaPelanggan,
    String? noHpPelanggan,
    String? alamatJemput,
    required LaundryPartner laundry,
    String? catatanPakaian,
    double? beratKg,
    int totalBiaya = 0,
    String statusBayar = 'Belum Lunas',
    List<PickedPhoto> photos = const [],
    bool forceOffline = false,
  }) async {
    final clientUid = _uuid.v4();
    final nowIso = DateTime.now()
        .toIso8601String()
        .substring(0, 19)
        .replaceAll('T', ' ');

    if (!forceOffline) {
      try {
        final created = await api.createTransaction(
          idPelanggan: idPelanggan,
          namaPelanggan: namaPelanggan,
          noHpPelanggan: noHpPelanggan,
          alamatJemput: alamatJemput,
          idLaundry: laundry.idLaundry,
          catatanPakaian: catatanPakaian,
          beratKg: beratKg,
          totalBiaya: totalBiaya,
          statusBayar: statusBayar,
          clientUid: clientUid,
          waktuKirim: nowIso,
          photos: photos,
        );
        _isOnline = true;
        await refreshAll();
        return SaveTransactionOutcome(
          savedOffline: false,
          message: 'Transaksi tersimpan langsung ke XAMPP MySQL.',
          transaction: created,
        );
      } on ApiException {
        _isOnline = false;
      }
    }

    final persistedPaths = await storage.persistDraftPhotos(clientUid, photos);
    final draft = TransaksiCucian(
      idTransaksi: -DateTime.now().millisecondsSinceEpoch,
      clientUid: clientUid,
      idPelanggan: idPelanggan,
      namaPelanggan: namaPelanggan,
      noHpPelanggan: noHpPelanggan,
      alamatJemput: alamatJemput,
      idLaundry: laundry.idLaundry,
      namaLaundry: laundry.namaLaundry,
      alamatLaundry: laundry.alamat,
      catatanPakaian: catatanPakaian,
      beratKg: beratKg,
      totalBiaya: totalBiaya,
      statusBayar: statusBayar,
      status: 'Dikirim ke Laundry',
      waktuKirim: nowIso,
      isOfflineDraft: true,
      localPhotoPaths: persistedPaths,
    );

    await storage.saveOfflineDraft(draft);
    _offlineDrafts = await storage.loadOfflineDrafts();
    _cacheBytes = await storage.estimateCacheBytes();
    notifyListeners();

    return SaveTransactionOutcome(
      savedOffline: true,
      message: 'Server tidak terjangkau. Data & foto disimpan ke Antrean Offline.',
      transaction: draft,
    );
  }

  Future<int> syncOfflineDrafts() async {
    if (_isSyncing) return 0;
    _isSyncing = true;
    notifyListeners();

    var syncedCount = 0;
    try {
      final drafts = await storage.loadOfflineDrafts();
      for (final draft in drafts) {
        final uid = draft.clientUid;
        if (uid == null || uid.isEmpty) continue;

        final uploadPhotos = await storage.loadDraftPhotosForUpload(draft);
        await api.createTransaction(
          idPelanggan: draft.idPelanggan,
          namaPelanggan: draft.namaPelanggan,
          noHpPelanggan: draft.noHpPelanggan,
          alamatJemput: draft.alamatJemput,
          idLaundry: draft.idLaundry,
          catatanPakaian: draft.catatanPakaian,
          beratKg: draft.beratKg,
          totalBiaya: draft.totalBiaya,
          statusBayar: draft.statusBayar,
          status: draft.status,
          clientUid: uid,
          waktuKirim: draft.waktuKirim,
          photos: uploadPhotos,
        );
        await storage.deleteOfflineDraft(uid);
        syncedCount++;
      }
      _isOnline = true;
      await refreshAll();
    } finally {
      _offlineDrafts = await storage.loadOfflineDrafts();
      _cacheBytes = await storage.estimateCacheBytes();
      _isSyncing = false;
      notifyListeners();
    }
    return syncedCount;
  }

  Future<void> deleteOfflineDraft(String clientUid) async {
    await storage.deleteOfflineDraft(clientUid);
    _offlineDrafts = await storage.loadOfflineDrafts();
    _cacheBytes = await storage.estimateCacheBytes();
    notifyListeners();
  }

  Future<TransaksiCucian> fetchTransactionDetail(int idTransaksi) async {
    try {
      final detail = await api.fetchTransactionDetail(idTransaksi);
      _isOnline = true;
      _replaceTransactionInMemory(detail);
      await storage.upsertTransactionCache(detail);
      notifyListeners();
      return detail;
    } on ApiException {
      _isOnline = false;
      notifyListeners();
      rethrow;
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
    final updated = await api.updateTransaction(
      idTransaksi: idTransaksi,
      namaPelanggan: namaPelanggan,
      noHpPelanggan: noHpPelanggan,
      alamatJemput: alamatJemput,
      idLaundry: idLaundry,
      catatanPakaian: catatanPakaian,
      beratKg: beratKg,
      totalBiaya: totalBiaya,
      statusBayar: statusBayar,
      status: status,
    );
    _isOnline = true;
    _replaceTransactionInMemory(updated);
    await storage.upsertTransactionCache(updated);
    await refreshAll();
    return updated;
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
    final updated = await api.uploadPhotos(
      idTransaksi: idTransaksi,
      kategoriFoto: kategoriFoto,
      photos: photos,
      nextStatus: nextStatus,
      statusBayar: statusBayar,
      beratKg: beratKg,
      totalBiaya: totalBiaya,
    );
    _isOnline = true;
    _replaceTransactionInMemory(updated);
    await storage.upsertTransactionCache(updated);
    await refreshAll();
    return updated;
  }

  Future<TransaksiCucian> deletePhoto(int idFoto) async {
    final updated = await api.deletePhoto(idFoto);
    _replaceTransactionInMemory(updated);
    await storage.upsertTransactionCache(updated);
    notifyListeners();
    return updated;
  }

  Future<void> deleteTransaction(int idTransaksi) async {
    await api.deleteTransaction(idTransaksi);
    _transactions =
        _transactions.where((t) => t.idTransaksi != idTransaksi).toList();
    await storage.saveTransactionsCache(_transactions);
    await refreshAll();
  }

  Future<void> saveCustomer({
    int? idPelanggan,
    required String namaPelanggan,
    String? noHp,
    String? alamat,
  }) async {
    await api.saveCustomer(
      idPelanggan: idPelanggan,
      namaPelanggan: namaPelanggan,
      noHp: noHp,
      alamat: alamat,
    );
    await refreshAll();
  }

  Future<void> deleteCustomer(int idPelanggan) async {
    await api.deleteCustomer(idPelanggan);
    await refreshAll();
  }

  Future<void> saveLaundry({
    int? idLaundry,
    required String namaLaundry,
    String? alamat,
    String? noHp,
  }) async {
    await api.saveLaundry(
      idLaundry: idLaundry,
      namaLaundry: namaLaundry,
      alamat: alamat,
      noHp: noHp,
    );
    await refreshAll();
  }

  Future<void> deleteLaundry(int idLaundry) async {
    await api.deleteLaundry(idLaundry);
    await refreshAll();
  }

  Future<void> clearLocalCache() async {
    await storage.clearReadCacheKeepDrafts();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    _cacheBytes = await storage.estimateCacheBytes();
    notifyListeners();
  }

  void _replaceTransactionInMemory(TransaksiCucian updated) {
    final idx =
        _transactions.indexWhere((t) => t.idTransaksi == updated.idTransaksi);
    if (idx >= 0) {
      final copy = List<TransaksiCucian>.from(_transactions);
      copy[idx] = updated;
      _transactions = copy;
    } else {
      _transactions = [updated, ..._transactions];
    }
    _summary = DashboardSummary.fromList(_transactions);
  }
}
