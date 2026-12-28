import 'package:flutter/material.dart';

import '../models/laundry_partner.dart';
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

  Future<void> _showFormDialog(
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

  Future<void> _confirmDelete(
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        automaticallyImplyLeading: !embedded,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Mitra Laundry',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.tonalIcon(
              onPressed: () => _showFormDialog(context),
              icon: const Icon(Icons.add_business_outlined, size: 18),
              label: const Text('Tambah'),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final laundries = controller.laundries;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: RefreshIndicator(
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
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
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
                            title: Text(
                              item.namaLaundry,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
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
                                  _showFormDialog(context, existing: item);
                                } else if (value == 'delete') {
                                  _confirmDelete(context, item);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'edit', child: Text('Edit')),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    'Hapus',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
