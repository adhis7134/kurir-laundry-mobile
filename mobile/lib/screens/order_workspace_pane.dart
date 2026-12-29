import 'package:flutter/material.dart';

import '../models/transaksi_cucian.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';
import '../widgets/transaksi_card.dart';

class OrderWorkspacePane extends StatefulWidget {
  final AppController controller;
  final bool isArchiveMode;
  final int? selectedId;
  final ValueChanged<TransaksiCucian> onSelectOrder;
  final VoidCallback onAddNew;

  const OrderWorkspacePane({
    super.key,
    required this.controller,
    required this.isArchiveMode,
    required this.selectedId,
    required this.onSelectOrder,
    required this.onAddNew,
  });

  @override
  State<OrderWorkspacePane> createState() => _OrderWorkspacePaneState();
}

class _OrderWorkspacePaneState extends State<OrderWorkspacePane> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _subFilter = 'all';
  int _selectedLaundryId = 0;

  @override
  void didUpdateWidget(covariant OrderWorkspacePane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isArchiveMode != oldWidget.isArchiveMode) {
      _subFilter = 'all';
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<TransaksiCucian> get _baseOrders {
    return widget.controller.transactions
        .where((t) => widget.isArchiveMode ? t.isSelesai : !t.isSelesai)
        .toList();
  }

  List<TransaksiCucian> _applyFilters(List<TransaksiCucian> source) {
    final q = _searchCtrl.text.trim().toLowerCase();
    return source.where((t) {
      if (!widget.isArchiveMode) {
        if (_subFilter == 'dikirim' && t.status != 'Dikirim ke Laundry') {
          return false;
        }
        if (_subFilter == 'siap' && t.status != 'Siap Diambil') {
          return false;
        }
        if (_subFilter == 'unpaid' && t.isLunas) {
          return false;
        }
      } else {
        if (_subFilter == 'lunas' && !t.isLunas) return false;
        if (_subFilter == 'unpaid' && t.isLunas) return false;
      }

      if (_selectedLaundryId > 0 && t.idLaundry != _selectedLaundryId) {
        return false;
      }

      if (q.isNotEmpty) {
        final hay =
            '${t.displayKode} ${t.kodePelanggan ?? ''} ${t.namaPelanggan} ${t.namaLaundry} ${t.catatanPakaian ?? ''} ${t.noHpPelanggan ?? ''}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _markSiapDiambil(TransaksiCucian item) async {
    try {
      await widget.controller.updateTransaction(
        idTransaksi: item.idTransaksi,
        status: 'Siap Diambil',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.namaPelanggan} ditandai Siap Diambil.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal update status: $e')),
      );
    }
  }

  Future<void> _syncDrafts() async {
    try {
      final count = await widget.controller.syncOfflineDrafts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count antrean offline berhasil dikirim ke XAMPP.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal sinkron: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = _baseOrders;
    final filtered = _applyFilters(base);
    final drafts =
        widget.isArchiveMode ? const <TransaksiCucian>[] : widget.controller.offlineDrafts;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: widget.isArchiveMode
                            ? 'Cari arsip pelanggan atau laundry...'
                            : 'Cari order aktif, pelanggan, laundry...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _searchCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.clear, size: 18),
                              ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  if (widget.controller.laundries.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    PopupMenuButton<int>(
                      tooltip: 'Filter Mitra Laundry',
                      initialValue: _selectedLaundryId,
                      onSelected: (val) =>
                          setState(() => _selectedLaundryId = val),
                      itemBuilder: (_) => [
                        const PopupMenuItem<int>(
                          value: 0,
                          child: Text('Semua Mitra'),
                        ),
                        ...widget.controller.laundries.map(
                          (l) => PopupMenuItem<int>(
                            value: l.idLaundry,
                            child: Text(l.namaLaundry),
                          ),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedLaundryId > 0
                              ? AppColors.primaryLight
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _selectedLaundryId > 0
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Icon(
                          Icons.filter_list,
                          size: 20,
                          color: _selectedLaundryId > 0
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: widget.isArchiveMode
                      ? [
                          _pill('all', 'Semua Arsip (${base.length})'),
                          _pill(
                            'lunas',
                            'Lunas (${base.where((t) => t.isLunas).length})',
                          ),
                          _pill(
                            'unpaid',
                            'Belum Lunas (${base.where((t) => !t.isLunas).length})',
                          ),
                        ]
                      : [
                          _pill('all', 'Aktif (${base.length})'),
                          _pill(
                            'dikirim',
                            'Dikirim (${base.where((t) => t.status == 'Dikirim ke Laundry').length})',
                          ),
                          _pill(
                            'siap',
                            'Siap Ambil (${base.where((t) => t.status == 'Siap Diambil').length})',
                          ),
                          _pill(
                            'unpaid',
                            'Belum Lunas (${base.where((t) => !t.isLunas).length})',
                          ),
                        ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.controller.refreshAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
              children: [
                if (!widget.controller.isOnline &&
                    widget.controller.statusMessage != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline,
                            size: 18, color: Color(0xFFB45309)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Mode Offline: ${widget.controller.statusMessage}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (drafts.isNotEmpty) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEDD5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFDBA74)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.sync_problem_outlined,
                            size: 19, color: Color(0xFFC2410C)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${drafts.length} antrean offline menunggu dikirim.',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF9A3412),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed:
                              widget.controller.isSyncing ? null : _syncDrafts,
                          child: const Text('Kirim'),
                        ),
                      ],
                    ),
                  ),
                  ...drafts.map(
                    (draft) => TransaksiCard(
                      transaksi: draft,
                      serverBaseUrl: widget.controller.serverUrl,
                      isSelected: widget.selectedId == draft.idTransaksi,
                      onTap: () => widget.onSelectOrder(draft),
                    ),
                  ),
                ],
                if (filtered.isEmpty && drafts.isEmpty)
                  _EmptyOrderBox(
                    isArchiveMode: widget.isArchiveMode,
                    hasSearch: _searchCtrl.text.isNotEmpty ||
                        _subFilter != 'all' ||
                        _selectedLaundryId > 0,
                    onAddNew: widget.onAddNew,
                  )
                else
                  ...filtered.map(
                    (item) => TransaksiCard(
                      transaksi: item,
                      serverBaseUrl: widget.controller.serverUrl,
                      isSelected: widget.selectedId == item.idTransaksi,
                      onTap: () => widget.onSelectOrder(item),
                      trailingAction: widget.isArchiveMode
                          ? null
                          : _buildQuickActionRow(item),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionRow(TransaksiCucian item) {
    return Row(
      children: [
        if (item.status == 'Dikirim ke Laundry') ...[
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
              onPressed: () => _markSiapDiambil(item),
              icon: const Icon(Icons.inventory_2_outlined, size: 15),
              label: const Text('Siap Ambil', style: TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
            onPressed: () => widget.onSelectOrder(item),
            icon: const Icon(Icons.add_a_photo_outlined, size: 15),
            label: Text(
              item.status == 'Siap Diambil'
                  ? 'Ambil + Foto Bersih'
                  : 'Detail & Foto',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pill(String value, String label) {
    final selected = _subFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        visualDensity: VisualDensity.compact,
        onSelected: (_) => setState(() => _subFilter = value),
        selectedColor: AppColors.primaryLight,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? AppColors.primary : AppColors.textMuted,
        ),
      ),
    );
  }
}

class _EmptyOrderBox extends StatelessWidget {
  final bool isArchiveMode;
  final bool hasSearch;
  final VoidCallback onAddNew;

  const _EmptyOrderBox({
    required this.isArchiveMode,
    required this.hasSearch,
    required this.onAddNew,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(
            isArchiveMode
                ? Icons.inventory_outlined
                : Icons.local_laundry_service_outlined,
            size: 40,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            hasSearch
                ? 'Tidak ada order yang cocok'
                : (isArchiveMode
                    ? 'Belum ada arsip selesai'
                    : 'Belum ada tugas cucian aktif'),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasSearch
                ? 'Ubah filter status atau kata kunci pencarian.'
                : (isArchiveMode
                    ? 'Order yang sudah diambil & difoto bersih akan otomatis tersimpan di sini.'
                    : 'Tekan tombol + Jemput untuk mencatat cucian baru beserta foto baju kotor.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          if (!isArchiveMode && !hasSearch) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onAddNew,
              icon: const Icon(Icons.add_a_photo_outlined, size: 18),
              label: const Text('Jemput Cucian Baru'),
            ),
          ],
        ],
      ),
    );
  }
}
