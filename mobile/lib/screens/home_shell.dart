import 'package:flutter/material.dart';

import '../models/transaksi_cucian.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';
import 'dashboard_screen.dart';
import 'detail_transaksi_screen.dart';
import 'mitra_laundry_screen.dart';
import 'pengaturan_screen.dart';
import 'tambah_transaksi_screen.dart';
import 'transaksi_list_screen.dart';

class HomeShell extends StatefulWidget {
  final AppController controller;

  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  String _txFilter = 'aktif';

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

  Future<void> _openDetail(TransaksiCucian item) async {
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final pages = [
          DashboardScreen(
            controller: widget.controller,
            onOpenTransactionsWithFilter: (status) {
              setState(() {
                _txFilter = status;
                _tabIndex = 1;
              });
            },
            onOpenSettings: () => setState(() => _tabIndex = 3),
            onOpenAddTransaction: _openAddTransaction,
            onOpenDetail: _openDetail,
          ),
          TransaksiListScreen(
            controller: widget.controller,
            initialStatusFilter: _txFilter,
            onOpenDetail: _openDetail,
          ),
          MitraLaundryScreen(controller: widget.controller),
          PengaturanScreen(controller: widget.controller),
        ];

        return Scaffold(
          body: IndexedStack(
            index: _tabIndex,
            children: pages,
          ),
          floatingActionButton: (_tabIndex == 0 || _tabIndex == 1)
              ? FloatingActionButton.extended(
                  onPressed: _openAddTransaction,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Input Cucian'),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: Colors.white,
            indicatorColor: AppColors.primaryLight,
            onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard, color: AppColors.primary),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: widget.controller.offlineDrafts.isNotEmpty,
                  label: Text('${widget.controller.offlineDrafts.length}'),
                  child: const Icon(Icons.receipt_long_outlined),
                ),
                selectedIcon: const Icon(Icons.receipt_long,
                    color: AppColors.primary),
                label: 'Transaksi',
              ),
              const NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon:
                    Icon(Icons.storefront, color: AppColors.primary),
                label: 'Mitra',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings, color: AppColors.primary),
                label: 'Pengaturan',
              ),
            ],
          ),
        );
      },
    );
  }
}
