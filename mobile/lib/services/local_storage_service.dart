import '../models/laundry_partner.dart';
import '../models/pelanggan.dart';
import '../models/picked_photo.dart';
import '../models/transaksi_cucian.dart';
import 'local_storage_io.dart'
    if (dart.library.js_interop) 'local_storage_web.dart';

abstract class LocalStorageService {
  static const String androidDefaultServerUrl =
      'http://10.176.206.42/kurir-laundry-api';
  static const String webDefaultServerUrl =
      'http://localhost/kurir-laundry-api';

  static String get defaultServerUrl => defaultPlatformServerUrl();

  factory LocalStorageService() => createPlatformStorage();

  const LocalStorageService.base();

  Future<String> getServerUrl();
  Future<void> setServerUrl(String url);
  Future<String?> getLastSyncAt();
  Future<void> setLastSyncAt(String isoTime);

  Future<void> saveCustomersCache(List<Pelanggan> items);
  Future<List<Pelanggan>> loadCustomersCache();

  Future<void> saveLaundriesCache(List<LaundryPartner> items);
  Future<List<LaundryPartner>> loadLaundriesCache();

  Future<void> saveTransactionsCache(List<TransaksiCucian> items);
  Future<void> upsertTransactionCache(TransaksiCucian item);
  Future<List<TransaksiCucian>> loadTransactionsCache();

  Future<List<String>> persistDraftPhotos(
    String clientUid,
    List<PickedPhoto> photos,
  );
  Future<List<PickedPhoto>> loadDraftPhotosForUpload(TransaksiCucian draft);

  Future<void> saveOfflineDraft(TransaksiCucian draft);
  Future<List<TransaksiCucian>> loadOfflineDrafts();
  Future<void> deleteOfflineDraft(String clientUid);

  Future<int> estimateCacheBytes();
  Future<void> clearReadCacheKeepDrafts();
}
