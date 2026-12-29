import 'package:flutter/material.dart';

import '../models/laundry_partner.dart';
import '../models/pelanggan.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';

class MitraLaundryScreen extends StatelessWidget {
  final AppController controller;
  final bool embedded;

  const MitraLaundryScreen({
    super.key,
    required this.controller,
    this.embedded = false,
  });

  Future<void> _showLaundryDialog(
    BuildContext context, {
    LaundryPartner? existing,
  }) async {
    final namaCtrl = TextEditingController(text: existing?.namaLaundry ?? '');
    final alamatCtrl = TextEditingController(text: existing?.alamat ?? '');
    final hpCtrl = TextEditingController(text: existing?.noHp ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Mitra Laundry' : 'Edit Mitra'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: namaCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama Laundry *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: alamatCtrl,
                decoration:
                    const InputDecoration(labelText: 'Alamat (Opsional)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: hpCtrl,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(labelText: 'No. HP (Opsional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true && namaCtrl.text.trim().isNotEmpty) {
      try {
        await controller.saveLaundry(
          idLaundry: existing?.idLaundry,
          namaLaundry: namaCtrl.text.trim(),
          alamat: alamatCtrl.text.trim(),
          noHp: hpCtrl.text.trim(),
        );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mitra laundry tersimpan.')),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan mitra: $e')),
        );
      }
    }

    namaCtrl.dispose();
    alamatCtrl.dispose();
    hpCtrl.dispose();
  }

  Future<void> _confirmDeleteLaundry(
      BuildContext context, LaundryPartner laundry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus ${laundry.namaLaundry}?'),
        content: const Text(
          'Mitra laundry hanya bisa dihapus jika belum memiliki riwayat transaksi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await controller.deleteLaundry(laundry.idLaundry);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mitra laundry dihapus.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  Future<void> _showCustomerDialog(
    BuildContext context, {
    Pelanggan? existing,
  }) async {
    final namaCtrl = TextEditingController(text: existing?.namaPelanggan ?? '');
    final hpCtrl = TextEditingController(text: existing?.noHp ?? '');
    final alamatCtrl = TextEditingController(text: existing?.alamat ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text(existing == null ? 'Tambah Pelanggan' : 'Edit Pelanggan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: namaCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration:
                    const InputDecoration(labelText: 'Nama Pelanggan *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: hpCtrl,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(labelText: 'No. HP (Opsional)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: alamatCtrl,
                maxLines: 2,
                decoration:
                    const InputDecoration(labelText: 'Alamat (Opsional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true && namaCtrl.text.trim().isNotEmpty) {
      try {
        await controller.saveCustomer(
          idPelanggan: existing?.idPelanggan,
          namaPelanggan: namaCtrl.text.trim(),
          noHp: hpCtrl.text.trim(),
          alamat: alamatCtrl.text.trim(),
        );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data pelanggan tersimpan.')),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan pelanggan: $e')),
        );
      }
    }

    namaCtrl.dispose();
    hpCtrl.dispose();
    alamatCtrl.dispose();
  }

  Future<void> _confirmDeleteCustomer(
      BuildContext context, Pelanggan customer) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus ${customer.namaPelanggan}?'),
        content: const Text(
          'Pelanggan hanya bisa dihapus jika belum memiliki transaksi di tb_transaksi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await controller.deleteCustomer(customer.idPelanggan);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data pelanggan dihapus.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (tabContext) => Scaffold(
          backgroundColor: AppColors.surfaceBg,
          appBar: AppBar(
            automaticallyImplyLeading: !embedded,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Master Data (Mitra & Pelanggan)',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    final idx = DefaultTabController.of(tabContext).index;
                    if (idx == 0) {
                      _showLaundryDialog(context);
                    } else {
                      _showCustomerDialog(context);
                    }
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ),
            ],
            bottom: const TabBar(
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textMuted,
              indicatorColor: AppColors.primary,
              tabs: [
                Tab(text: 'Mitra Laundry'),
                Tab(text: 'Pelanggan'),
              ],
            ),
          ),
          body: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: TabBarView(
                    children: [
                      _buildLaundryList(context, controller.laundries),
                      _buildCustomerList(context, controller.customers),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLaundryList(
      BuildContext context, List<LaundryPartner> laundries) {
    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (laundries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Belum ada mitra laundry.')),
            )
          else
            ...laundries.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.namaLaundry,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (item.kodeLaundry != null)
                        Text(
                          item.kodeLaundry!,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item.alamat != null) Text(item.alamat!),
                      if (item.noHp != null) Text('HP: ${item.noHp}'),
                      const SizedBox(height: 4),
                      Text(
                        'Order aktif: ${item.orderAktif} • Total: ${item.totalOrder}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showLaundryDialog(context, existing: item);
                      } else if (value == 'delete') {
                        _confirmDeleteLaundry(context, item);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCustomerList(
      BuildContext context, List<Pelanggan> customers) {
    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (customers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('Belum ada data pelanggan terdaftar.'),
              ),
            )
          else
            ...customers.map(
              (c) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      color: Color(0xFF0369A1),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.namaPelanggan,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        c.kodePelanggan,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (c.noHp != null) Text('HP: ${c.noHp}'),
                      if (c.alamat != null) Text(c.alamat!),
                      const SizedBox(height: 4),
                      Text(
                        'Order aktif: ${c.orderAktif} • Total order: ${c.totalOrder}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showCustomerDialog(context, existing: c);
                      } else if (value == 'delete') {
                        _confirmDeleteCustomer(context, c);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
