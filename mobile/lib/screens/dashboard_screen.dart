import 'package:flutter/material.dart';

import '../models/transaksi_cucian.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';
import '../widgets/transaksi_card.dart';

class DashboardScreen extends StatelessWidget {
  final AppController controller;
  final void Function(String statusFilter) onOpenTransactionsWithFilter;
  final VoidCallback onOpenSettings;
  final Future<void> Function() onOpenAddTransaction;
  final Future<void> Function(TransaksiCucian item) onOpenDetail;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenTransactionsWithFilter,
    required this.onOpenSettings,
    required this.onOpenAddTransaction,
    required this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    final activeTasks = controller.transactions
        .where((t) => !t.isSelesai)
        .take(8)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kurir Laundry',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            Text(
              'Pantau jemput, cuci & serah terima foto',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: Icon(
                controller.isOnline
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
                size: 16,
                color: controller.isOnline
                    ? const Color(0xFF15803D)
                    : const Color(0xFFB45309),
              ),
              label: Text(
                controller.isOnline ? 'XAMPP Online' : 'Offline',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: controller.isOnline
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB45309),
                ),
              ),
              backgroundColor: controller.isOnline
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFFEF3C7),
              side: BorderSide.none,
              onPressed: onOpenSettings,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (controller.offlineDrafts.isNotEmpty) ...[
              _OfflineDraftBanner(
                count: controller.offlineDrafts.length,
                isSyncing: controller.isSyncing,
                onSync: () => _handleSync(context),
              ),
              const SizedBox(height: 14),
            ],
            if (!controller.isOnline && controller.statusMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Color(0xFFB45309), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Menampilkan cache lokal. ${controller.statusMessage}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.48,
              children: [
                _SummaryStatCard(
                  title: 'Dikirim ke Laundry',
                  count: summary.dikirim,
                  icon: Icons.local_shipping_outlined,
                  fg: const Color(0xFFB45309),
                  bg: const Color(0xFFFEF3C7),
                  onTap: () =>
                      onOpenTransactionsWithFilter('Dikirim ke Laundry'),
                ),
                _SummaryStatCard(
                  title: 'Siap Diambil',
                  count: summary.siapDiambil,
                  icon: Icons.inventory_2_outlined,
                  fg: const Color(0xFF0369A1),
                  bg: const Color(0xFFE0F2FE),
                  onTap: () => onOpenTransactionsWithFilter('Siap Diambil'),
                ),
                _SummaryStatCard(
                  title: 'Selesai & Arsip',
                  count: summary.selesai,
                  icon: Icons.verified_outlined,
                  fg: const Color(0xFF15803D),
                  bg: const Color(0xFFDCFCE7),
                  onTap: () => onOpenTransactionsWithFilter('Selesai Diambil'),
                ),
                _SummaryStatCard(
                  title: 'Aktif Belum Lunas',
                  count: summary.aktifBelumLunas,
                  icon: Icons.payments_outlined,
                  fg: const Color(0xFFBE123C),
                  bg: const Color(0xFFFFE4E6),
                  onTap: () => onOpenTransactionsWithFilter('aktif'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F766E), Color(0xFF0284C7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mulai Antar Cucian',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Foto baju kotor terkompresi otomatis agar hemat ruang.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    onPressed: onOpenAddTransaction,
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: const Text('Input Baru'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cucian Aktif Prioritas',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                TextButton(
                  onPressed: () => onOpenTransactionsWithFilter('aktif'),
                  child: const Text('Lihat Semua'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (activeTasks.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.local_laundry_service_outlined,
                      size: 40,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada cucian aktif saat ini',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tekan tombol Input Baru untuk mencatat jemputan baju kotor.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...activeTasks.map(
                (item) => TransaksiCard(
                  transaksi: item,
                  serverBaseUrl: controller.serverUrl,
                  onTap: () => onOpenDetail(item),
                ),
              ),
            const SizedBox(height: 76),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSync(BuildContext context) async {
    try {
      final synced = await controller.syncOfflineDrafts();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$synced antrean offline berhasil dikirim ke XAMPP.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal sinkron: $e')),
      );
    }
  }
}

class _SummaryStatCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color fg;
  final Color bg;
  final VoidCallback onTap;

  const _SummaryStatCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.fg,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: fg),
                  ),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineDraftBanner extends StatelessWidget {
  final int count;
  final bool isSyncing;
  final VoidCallback onSync;

  const _OfflineDraftBanner({
    required this.count,
    required this.isSyncing,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEDD5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDBA74)),
      ),
      child: Row(
        children: [
          const Icon(Icons.sync_problem_outlined, color: Color(0xFFC2410C)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count transaksi antrean offline menunggu dikirim ke XAMPP.',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF9A3412),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC2410C),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: isSyncing ? null : onSync,
            child: isSyncing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Sinkronkan', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
