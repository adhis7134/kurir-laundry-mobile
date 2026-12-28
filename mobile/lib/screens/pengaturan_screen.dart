import 'package:flutter/material.dart';

import '../services/local_storage_service.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';

class PengaturanScreen extends StatefulWidget {
  final AppController controller;
  final bool embedded;

  const PengaturanScreen({
    super.key,
    required this.controller,
    this.embedded = false,
  });

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  late final TextEditingController _urlCtrl;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.controller.serverUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _testAndSave() async {
    setState(() => _testing = true);
    try {
      final msg = await widget.controller.testAndSaveServerUrl(_urlCtrl.text);
      if (!mounted) return;
      _urlCtrl.text = widget.controller.serverUrl;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sukses: $msg')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Koneksi gagal: $e')),
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _syncDrafts() async {
    try {
      final count = await widget.controller.syncOfflineDrafts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? '$count transaksi offline berhasil disinkronkan.'
                : 'Tidak ada antrean offline untuk disinkronkan.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal sinkron: $e')),
      );
    }
  }

  Future<void> _clearCache() async {
    await widget.controller.clearLocalCache();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Cache baca & thumbnail dibersihkan. Antrean offline tetap aman.',
        ),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Pengaturan & Sinkronisasi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final c = widget.controller;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _card(
                    title: 'Koneksi Server XAMPP',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _urlCtrl,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Alamat API XAMPP',
                            hintText: 'http://192.168.1.10/kurir-laundry-api',
                            prefixIcon: Icon(Icons.dns_outlined),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ActionChip(
                              label: const Text('Localhost (Chrome)'),
                              onPressed: () {
                                _urlCtrl.text =
                                    LocalStorageService.webDefaultServerUrl;
                              },
                            ),
                            ActionChip(
                              label: const Text('IP Laptop (HP Android)'),
                              onPressed: () {
                                _urlCtrl.text =
                                    LocalStorageService.androidDefaultServerUrl;
                              },
                            ),
                            ActionChip(
                              label: const Text('Emulator Android'),
                              onPressed: () {
                                _urlCtrl.text =
                                    'http://10.0.2.2/kurir-laundry-api';
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _testing ? null : _testAndSave,
                            icon: _testing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.wifi_find_outlined),
                            label: Text(_testing
                                ? 'Menguji Koneksi...'
                                : 'Simpan & Tes Koneksi'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Status: ${c.isOnline ? "Terhubung ke MySQL XAMPP" : "Mode Offline"}\n'
                          'Sinkron terakhir: ${Formatters.dateTimeShort(c.lastSyncAt)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _card(
                    title: 'Antrean Offline & Penyimpanan',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Antrean offline tertunda: ${c.offlineDrafts.length} transaksi\n'
                          'Estimasi ukuran cache lokal: ${_formatBytes(c.cacheBytes)}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: c.isSyncing ? null : _syncDrafts,
                                icon: const Icon(Icons.cloud_upload_outlined),
                                label: const Text('Sinkron Antrean'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _clearCache,
                                icon:
                                    const Icon(Icons.cleaning_services_outlined),
                                label: const Text('Bersihkan Cache'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _card(
                    title: 'Panduan Koneksi HP ke Laptop',
                    child: const Text(
                      '1. Pastikan Apache & MySQL di XAMPP Control Panel sedang Running.\n'
                      '2. Untuk Chrome di laptop, gunakan chip "Localhost (Chrome)".\n'
                      '3. Untuk HP Android, hubungkan ke Wi-Fi/Hotspot yang sama dengan laptop, lalu gunakan IPv4 Address laptop (cek via "ipconfig" di CMD).\n'
                      '4. Bila Windows Firewall memblokir port 80, izinkan Apache HTTP Server untuk jaringan Private.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
