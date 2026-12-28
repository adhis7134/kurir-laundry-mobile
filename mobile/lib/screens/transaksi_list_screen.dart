import 'package:flutter/material.dart';

import '../models/transaksi_cucian.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';
import '../widgets/transaksi_card.dart';

class TransaksiListScreen extends StatefulWidget {
  final AppController controller;
  final String initialStatusFilter;
  final Future<void> Function(TransaksiCucian item) onOpenDetail;

  const TransaksiListScreen({
    super.key,
    required this.controller,
    required this.initialStatusFilter,
    required this.onOpenDetail,
  });

  @override
  State<TransaksiListScreen> createState() => _TransaksiListScreenState();
}

class _TransaksiListScreenState extends State<TransaksiListScreen> {
  final TextEditingController _searchController = TextEditingController();
  late String _statusFilter;
  int _selectedLaundryId = 0;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatusFilter;
  }

  @override
  void didUpdateWidget(covariant TransaksiListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStatusFilter != oldWidget.initialStatusFilter) {
      _statusFilter = widget.initialStatusFilter;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.controller.transactions.where((item) {
      if (_statusFilter == 'aktif' && item.isSelesai) return false;
      if (_statusFilter != 'semua' &&
          _statusFilter != 'aktif' &&
          item.status != _statusFilter) {
        return false;
      }
      if (_selectedLaundryId > 0 && item.idLaundry != _selectedLaundryId) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay =
            '${item.namaPelanggan} ${item.namaLaundry} ${item.catatanPakaian ?? ''} ${item.noHpPelanggan ?? ''}'
                .toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    final drafts = widget.controller.offlineDrafts;

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Daftar & Arsip Cucian',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari nama pelanggan, catatan, atau laundry...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear),
                          ),
                    filled: true,
                    fillColor: AppColors.surfaceBg,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _filterChip('semua', 'Semua'),
                      _filterChip('aktif', 'Aktif'),
                      _filterChip('Dikirim ke Laundry', 'Dikirim'),
                      _filterChip('Siap Diambil', 'Siap Diambil'),
                      _filterChip('Selesai Diambil', 'Selesai / Lampau'),
                    ],
                  ),
                ),
                if (widget.controller.laundries.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedLaundryId,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'Filter Mitra Laundry',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: 0,
                        child: Text('Semua Mitra Laundry'),
                      ),
                      ...widget.controller.laundries.map(
                        (l) => DropdownMenuItem<int>(
                          value: l.idLaundry,
                          child: Text(l.namaLaundry),
                        ),
                      ),
                    ],
                    onChanged: (val) =>
                        setState(() => _selectedLaundryId = val ?? 0),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: widget.controller.refreshAll,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (drafts.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Antrean Offline',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFC2410C),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: widget.controller.isSyncing
                              ? null
                              : () => _syncDrafts(context),
                          icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                          label: const Text('Kirim Semua'),
                        ),
                      ],
                    ),
                    ...drafts.map(
                      (draft) => TransaksiCard(
                        transaksi: draft,
                        serverBaseUrl: widget.controller.serverUrl,
                        onTap: () => widget.onOpenDetail(draft),
                        trailingAction: Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => widget.controller
                                .deleteOfflineDraft(draft.clientUid ?? ''),
                            icon: const Icon(Icons.delete_outline,
                                size: 16, color: Colors.red),
                            label: const Text('Hapus Antrean',
                                style: TextStyle(color: Colors.red)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.search_off_outlined,
                              size: 40, color: AppColors.textMuted),
                          SizedBox(height: 8),
                          Text(
                            'Tidak ada data yang cocok',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Coba ubah filter status atau kata kunci pencarian.',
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
                    ...filtered.map(
                      (item) => TransaksiCard(
                        transaksi: item,
                        serverBaseUrl: widget.controller.serverUrl,
                        onTap: () => widget.onOpenDetail(item),
                      ),
                    ),
                  const SizedBox(height: 76),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    final selected = _statusFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _statusFilter = value),
        selectedColor: AppColors.primaryLight,
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: selected ? AppColors.primary : AppColors.textMuted,
        ),
      ),
    );
  }

  Future<void> _syncDrafts(BuildContext context) async {
    try {
      final count = await widget.controller.syncOfflineDrafts();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$count transaksi offline berhasil dikirim.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal sinkron: $e')),
      );
    }
  }
}
