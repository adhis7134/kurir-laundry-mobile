import 'package:flutter/material.dart';

import '../models/transaksi_cucian.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';
import 'detail_transaksi_screen.dart';
import 'mitra_laundry_screen.dart';
import 'order_workspace_pane.dart';
import 'pengaturan_screen.dart';
import 'tambah_transaksi_screen.dart';

class HomeShell extends StatefulWidget {
  final AppController controller;

  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _navIndex = 0; // 0: Aktif, 1: Arsip, 2: Mitra (desktop), 3: Pengaturan (desktop)
  int? _selectedOrderId;

  @override
  void initState() {
    super.initState();
    widget.controller.initialize();
  }

  Future<void> _openAddTransaction() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahTransaksiScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _openMobileDetail(TransaksiCucian item) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => DetailTransaksiScreen(
          controller: widget.controller,
          initialTransaksi: item,
        ),
      ),
    );
  }

  Future<void> _openMitraPage() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => MitraLaundryScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _openPengaturanPage() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => PengaturanScreen(controller: widget.controller),
      ),
    );
  }

  TransaksiCucian? _resolveSelectedOrder(bool isArchiveMode) {
    final pool = <TransaksiCucian>[
      if (!isArchiveMode) ...widget.controller.offlineDrafts,
      ...widget.controller.transactions
          .where((t) => isArchiveMode ? t.isSelesai : !t.isSelesai),
    ];
    if (pool.isEmpty) return null;
    if (_selectedOrderId != null) {
      for (final item in pool) {
        if (item.idTransaksi == _selectedOrderId) return item;
      }
    }
    return pool.first;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        if (width >= 900) {
          return _buildDesktopShell(width);
        }
        return _buildMobileShell();
      },
    );
  }

  Widget _buildMobileShell() {
    final mobileTab = _navIndex > 1 ? 0 : _navIndex;
    final isArchive = mobileTab == 1;

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            const Text(
              'Kurir Laundry',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _openPengaturanPage,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: widget.controller.isOnline
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.controller.isOnline
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_off_outlined,
                      size: 13,
                      color: widget.controller.isOnline
                          ? const Color(0xFF15803D)
                          : const Color(0xFFB45309),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.controller.isOnline ? 'XAMPP Online' : 'Offline',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: widget.controller.isOnline
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mitra Laundry',
            onPressed: _openMitraPage,
            icon: const Icon(Icons.storefront_outlined),
          ),
          IconButton(
            tooltip: 'Pengaturan & Sinkron',
            onPressed: _openPengaturanPage,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: OrderWorkspacePane(
            controller: widget.controller,
            isArchiveMode: isArchive,
            selectedId: null,
            onSelectOrder: _openMobileDetail,
            onAddNew: _openAddTransaction,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddTransaction,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Jemput'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: mobileTab,
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primaryLight,
        onDestinationSelected: (idx) => setState(() {
          _navIndex = idx;
          _selectedOrderId = null;
        }),
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: widget.controller.offlineDrafts.isNotEmpty,
              label: Text('${widget.controller.offlineDrafts.length}'),
              child: const Icon(Icons.local_shipping_outlined),
            ),
            selectedIcon: const Icon(
              Icons.local_shipping,
              color: AppColors.primary,
            ),
            label: 'Tugas Aktif',
          ),
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2, color: AppColors.primary),
            label: 'Arsip Lampau',
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopShell(double width) {
    final isWideRail = width >= 1140;
    final isArchive = _navIndex == 1;
    final selectedOrder =
        (_navIndex == 0 || _navIndex == 1) ? _resolveSelectedOrder(isArchive) : null;

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: Row(
        children: [
          NavigationRail(
            extended: isWideRail,
            selectedIndex: _navIndex,
            backgroundColor: Colors.white,
            indicatorColor: AppColors.primaryLight,
            onDestinationSelected: (idx) => setState(() {
              _navIndex = idx;
              _selectedOrderId = null;
            }),
            leading: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: isWideRail
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  if (isWideRail)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_laundry_service,
                              color: AppColors.primary),
                          SizedBox(width: 8),
                          Text(
                            'Kurir Laundry',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  isWideRail
                      ? FilledButton.icon(
                          onPressed: _openAddTransaction,
                          icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                          label: const Text('Jemput Cucian'),
                        )
                      : IconButton.filled(
                          tooltip: 'Jemput Cucian Baru',
                          onPressed: _openAddTransaction,
                          icon: const Icon(Icons.add_a_photo_outlined),
                        ),
                ],
              ),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: ActionChip(
                    avatar: Icon(
                      widget.controller.isOnline
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_off_outlined,
                      size: 15,
                      color: widget.controller.isOnline
                          ? const Color(0xFF15803D)
                          : const Color(0xFFB45309),
                    ),
                    label: Text(
                      isWideRail
                          ? (widget.controller.isOnline
                              ? 'XAMPP Online'
                              : 'Offline')
                          : (widget.controller.isOnline ? 'ON' : 'OFF'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: widget.controller.isOnline
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB45309),
                      ),
                    ),
                    backgroundColor: widget.controller.isOnline
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEF3C7),
                    side: BorderSide.none,
                    onPressed: () => setState(() => _navIndex = 3),
                  ),
                ),
              ),
            ),
            destinations: [
              NavigationRailDestination(
                icon: Badge(
                  isLabelVisible: widget.controller.offlineDrafts.isNotEmpty,
                  label: Text('${widget.controller.offlineDrafts.length}'),
                  child: const Icon(Icons.local_shipping_outlined),
                ),
                selectedIcon: const Icon(
                  Icons.local_shipping,
                  color: AppColors.primary,
                ),
                label: const Text('Tugas Aktif'),
              ),
              const NavigationRailDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon:
                    Icon(Icons.inventory_2, color: AppColors.primary),
                label: Text('Arsip Lampau'),
              ),
              const NavigationRailDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon:
                    Icon(Icons.storefront, color: AppColors.primary),
                label: Text('Mitra Laundry'),
              ),
              const NavigationRailDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings, color: AppColors.primary),
                label: Text('Pengaturan'),
              ),
            ],
          ),
          const VerticalDivider(width: 1, color: AppColors.border),
          Expanded(
            child: _buildDesktopContent(isArchive, selectedOrder),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopContent(
    bool isArchive,
    TransaksiCucian? selectedOrder,
  ) {
    if (_navIndex == 2) {
      return MitraLaundryScreen(
        controller: widget.controller,
        embedded: true,
      );
    }
    if (_navIndex == 3) {
      return PengaturanScreen(
        controller: widget.controller,
        embedded: true,
      );
    }

    return Row(
      children: [
        SizedBox(
          width: 400,
          child: OrderWorkspacePane(
            controller: widget.controller,
            isArchiveMode: isArchive,
            selectedId: selectedOrder?.idTransaksi,
            onSelectOrder: (item) =>
                setState(() => _selectedOrderId = item.idTransaksi),
            onAddNew: _openAddTransaction,
          ),
        ),
        const VerticalDivider(width: 1, color: AppColors.border),
        Expanded(
          child: selectedOrder == null
              ? _DesktopEmptyDetail(
                  isArchive: isArchive,
                  onAddNew: _openAddTransaction,
                )
              : DetailTransaksiPane(
                  controller: widget.controller,
                  transaksi: selectedOrder,
                  onDeleted: () => setState(() => _selectedOrderId = null),
                ),
        ),
      ],
    );
  }
}

class _DesktopEmptyDetail extends StatelessWidget {
  final bool isArchive;
  final VoidCallback onAddNew;

  const _DesktopEmptyDetail({
    required this.isArchive,
    required this.onAddNew,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isArchive
                    ? Icons.compare_outlined
                    : Icons.add_a_photo_outlined,
                size: 44,
                color: AppColors.primary,
              ),
              const SizedBox(height: 12),
              Text(
                isArchive
                    ? 'Pilih Order di Arsip'
                    : 'Siap Mencatat Cucian Baru',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isArchive
                    ? 'Detail dan perbandingan foto baju kotor vs. bersih akan tampil di panel ini.'
                    : 'Klik salah satu order di kiri untuk lihat detail, atau catat jemputan baru.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              if (!isArchive) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onAddNew,
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: const Text('Jemput Cucian Baru'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
