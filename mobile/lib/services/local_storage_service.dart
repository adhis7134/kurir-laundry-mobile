import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/laundry_partner.dart';
import '../models/transaksi_cucian.dart';

class LocalStorageService {
  static const String defaultServerUrl = 'http://10.176.206.42/kurir-laundry-api';
  static const String _keyServerUrl = 'server_url';
  static const String _keyLastSync = 'last_sync_at';

  Database? _db;

  Future<Database> _getDb() async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'kurir_laundry_cache.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE app_settings (
            key_name TEXT PRIMARY KEY,
            val TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE cached_laundries (
            id_laundry INTEGER PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE cached_transactions (
            id_transaksi INTEGER PRIMARY KEY,
            status TEXT NOT NULL,
            waktu_kirim TEXT NOT NULL,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE offline_drafts (
            client_uid TEXT PRIMARY KEY,
            created_at TEXT NOT NULL,
            payload TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<String?> _getSetting(String key) async {
    final db = await _getDb();
    final rows = await db.query(
      'app_settings',
      where: 'key_name = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['val'] as String?;
  }

  Future<void> _setSetting(String key, String value) async {
    final db = await _getDb();
    await db.insert(
      'app_settings',
      {'key_name': key, 'val': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String> getServerUrl() async {
    return await _getSetting(_keyServerUrl) ?? defaultServerUrl;
  }

  Future<void> setServerUrl(String url) async {
    await _setSetting(_keyServerUrl, url);
  }

  Future<String?> getLastSyncAt() async {
    return _getSetting(_keyLastSync);
  }

  Future<void> setLastSyncAt(String isoTime) async {
    await _setSetting(_keyLastSync, isoTime);
  }

  Future<Directory> _offlinePhotosRoot() async {
    final dbPath = await getDatabasesPath();
    final root = Directory(p.join(p.dirname(dbPath), 'offline_photos'));
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    return root;
  }

  Future<void> saveLaundriesCache(List<LaundryPartner> items) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('cached_laundries');
      for (final item in items) {
        await txn.insert(
          'cached_laundries',
          {
            'id_laundry': item.idLaundry,
            'payload': jsonEncode(item.toJson()),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<LaundryPartner>> loadLaundriesCache() async {
    final db = await _getDb();
    final rows = await db.query('cached_laundries', orderBy: 'id_laundry ASC');
    if (rows.isEmpty) {
      return const [
        LaundryPartner(idLaundry: 1, namaLaundry: 'Indomaret'),
        LaundryPartner(idLaundry: 2, namaLaundry: 'Pink Laundry'),
      ];
    }
    return rows
        .map((r) => LaundryPartner.fromJson(
            jsonDecode(r['payload'] as String) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTransactionsCache(List<TransaksiCucian> items) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('cached_transactions');
      for (final item in items) {
        await txn.insert(
          'cached_transactions',
          {
            'id_transaksi': item.idTransaksi,
            'status': item.status,
            'waktu_kirim': item.waktuKirim,
            'payload': jsonEncode(item.toJson()),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> upsertTransactionCache(TransaksiCucian item) async {
    final db = await _getDb();
    await db.insert(
      'cached_transactions',
      {
        'id_transaksi': item.idTransaksi,
        'status': item.status,
        'waktu_kirim': item.waktuKirim,
        'payload': jsonEncode(item.toJson()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<TransaksiCucian>> loadTransactionsCache() async {
    final db = await _getDb();
    final rows = await db.query(
      'cached_transactions',
      orderBy: 'waktu_kirim DESC, id_transaksi DESC',
    );
    return rows
        .map((r) => TransaksiCucian.fromJson(
            jsonDecode(r['payload'] as String) as Map<String, dynamic>))
        .toList();
  }

  Future<List<String>> persistDraftPhotos(
      String clientUid, List<String> sourcePaths) async {
    if (sourcePaths.isEmpty) return [];
    final root = await _offlinePhotosRoot();
    final draftDir = Directory(p.join(root.path, clientUid));
    if (!await draftDir.exists()) {
      await draftDir.create(recursive: true);
    }

    final savedPaths = <String>[];
    for (var i = 0; i < sourcePaths.length; i++) {
      final src = File(sourcePaths[i]);
      if (!await src.exists()) continue;
      final ext = p.extension(src.path).isEmpty ? '.jpg' : p.extension(src.path);
      final destPath = p.join(draftDir.path, 'kotor_${i + 1}$ext');
      await src.copy(destPath);
      savedPaths.add(destPath);
    }
    return savedPaths;
  }

  Future<void> saveOfflineDraft(TransaksiCucian draft) async {
    final db = await _getDb();
    final uid = draft.clientUid ?? '';
    await db.insert(
      'offline_drafts',
      {
        'client_uid': uid,
        'created_at': draft.waktuKirim,
        'payload': jsonEncode(draft.toJson()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<TransaksiCucian>> loadOfflineDrafts() async {
    final db = await _getDb();
    final rows =
        await db.query('offline_drafts', orderBy: 'created_at DESC');
    return rows
        .map((r) => TransaksiCucian.fromJson(
            jsonDecode(r['payload'] as String) as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteOfflineDraft(String clientUid) async {
    final db = await _getDb();
    await db.delete(
      'offline_drafts',
      where: 'client_uid = ?',
      whereArgs: [clientUid],
    );
    final root = await _offlinePhotosRoot();
    final draftDir = Directory(p.join(root.path, clientUid));
    if (await draftDir.exists()) {
      await draftDir.delete(recursive: true);
    }
  }

  Future<int> estimateCacheBytes() async {
    var total = 0;
    try {
      final dbPath = await getDatabasesPath();
      final dbFile = File(p.join(dbPath, 'kurir_laundry_cache.db'));
      if (await dbFile.exists()) {
        total += await dbFile.length();
      }
      final root = await _offlinePhotosRoot();
      if (await root.exists()) {
        await for (final entity in root.list(recursive: true)) {
          if (entity is File) {
            total += await entity.length();
          }
        }
      }
    } catch (_) {}
    return total;
  }

  Future<void> clearReadCacheKeepDrafts() async {
    final db = await _getDb();
    await db.delete('cached_transactions');
  }
}
