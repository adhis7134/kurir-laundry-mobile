import 'dart:convert';

import 'package:web/web.dart' as web;

import '../models/laundry_partner.dart';
import '../models/pelanggan.dart';
import '../models/picked_photo.dart';
import '../models/transaksi_cucian.dart';
import 'local_storage_service.dart';

String defaultPlatformServerUrl() => LocalStorageService.webDefaultServerUrl;

LocalStorageService createPlatformStorage() => WebLocalStorageService();

class WebLocalStorageService extends LocalStorageService {
  static const String _keyServerUrl = 'kurir_laundry_server_url';
  static const String _keyLastSync = 'kurir_laundry_last_sync';
  static const String _keyCustomers = 'kurir_laundry_cached_pelanggan';
  static const String _keyLaundries = 'kurir_laundry_cached_laundries';
  static const String _keyTransactions = 'kurir_laundry_cached_transactions';
  static const String _keyDrafts = 'kurir_laundry_offline_drafts';

  const WebLocalStorageService() : super.base();

  web.Storage get _storage => web.window.localStorage;

  @override
  Future<String> getServerUrl() async {
    return _storage.getItem(_keyServerUrl) ??
        LocalStorageService.webDefaultServerUrl;
  }

  @override
  Future<void> setServerUrl(String url) async {
    _storage.setItem(_keyServerUrl, url);
  }

  @override
  Future<String?> getLastSyncAt() async {
    return _storage.getItem(_keyLastSync);
  }

  @override
  Future<void> setLastSyncAt(String isoTime) async {
    _storage.setItem(_keyLastSync, isoTime);
  }

  @override
  Future<void> saveCustomersCache(List<Pelanggan> items) async {
    _storage.setItem(
      _keyCustomers,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<List<Pelanggan>> loadCustomersCache() async {
    final raw = _storage.getItem(_keyCustomers);
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Pelanggan.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> saveLaundriesCache(List<LaundryPartner> items) async {
    _storage.setItem(
      _keyLaundries,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<List<LaundryPartner>> loadLaundriesCache() async {
    final raw = _storage.getItem(_keyLaundries);
    if (raw == null || raw.isEmpty) {
      return const [
        LaundryPartner(idLaundry: 1, namaLaundry: 'Indomaret'),
        LaundryPartner(idLaundry: 2, namaLaundry: 'Pink Laundry'),
      ];
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map(
            (e) => LaundryPartner.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> saveTransactionsCache(List<TransaksiCucian> items) async {
    _storage.setItem(
      _keyTransactions,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<void> upsertTransactionCache(TransaksiCucian item) async {
    final existing = await loadTransactionsCache();
    final idx = existing.indexWhere((t) => t.idTransaksi == item.idTransaksi);
    if (idx >= 0) {
      existing[idx] = item;
    } else {
      existing.insert(0, item);
    }
    await saveTransactionsCache(existing);
  }

  @override
  Future<List<TransaksiCucian>> loadTransactionsCache() async {
    final raw = _storage.getItem(_keyTransactions);
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) =>
            TransaksiCucian.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<List<String>> persistDraftPhotos(
    String clientUid,
    List<PickedPhoto> photos,
  ) async {
    return photos
        .map((p) => 'data:image/jpeg;base64,${base64Encode(p.bytes)}')
        .toList();
  }

  @override
  Future<List<PickedPhoto>> loadDraftPhotosForUpload(
      TransaksiCucian draft) async {
    final result = <PickedPhoto>[];
    for (var i = 0; i < draft.localPhotoPaths.length; i++) {
      final entry = draft.localPhotoPaths[i];
      if (!entry.contains(';base64,')) continue;
      final b64 = entry.split(';base64,').last;
      result.add(
        PickedPhoto(
          name: 'kotor_${i + 1}.jpg',
          path: entry,
          bytes: base64Decode(b64),
        ),
      );
    }
    return result;
  }

  @override
  Future<void> saveOfflineDraft(TransaksiCucian draft) async {
    final drafts = await loadOfflineDrafts();
    drafts.removeWhere((d) => d.clientUid == draft.clientUid);
    drafts.insert(0, draft);
    _storage.setItem(
      _keyDrafts,
      jsonEncode(drafts.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<List<TransaksiCucian>> loadOfflineDrafts() async {
    final raw = _storage.getItem(_keyDrafts);
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) =>
            TransaksiCucian.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> deleteOfflineDraft(String clientUid) async {
    final drafts = await loadOfflineDrafts();
    drafts.removeWhere((d) => d.clientUid == clientUid);
    _storage.setItem(
      _keyDrafts,
      jsonEncode(drafts.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<int> estimateCacheBytes() async {
    var total = 0;
    for (final key in [
      _keyServerUrl,
      _keyLastSync,
      _keyLaundries,
      _keyTransactions,
      _keyDrafts,
    ]) {
      total += (_storage.getItem(key) ?? '').length;
    }
    return total;
  }

  @override
  Future<void> clearReadCacheKeepDrafts() async {
    _storage.removeItem(_keyTransactions);
  }
}
