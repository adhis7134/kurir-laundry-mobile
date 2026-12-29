import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/cucian_photo.dart';
import '../models/picked_photo.dart';
import '../models/transaksi_cucian.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';
import '../widgets/photo_viewer_screen.dart';
import '../widgets/platform_image.dart';

class DetailTransaksiScreen extends StatelessWidget {
  final AppController controller;
  final TransaksiCucian initialTransaksi;

  const DetailTransaksiScreen({
    super.key,
    required this.controller,
    required this.initialTransaksi,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          initialTransaksi.isOfflineDraft
              ? 'Antrean Offline'
              : initialTransaksi.displayKode,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: DetailTransaksiPane(
            controller: controller,
            transaksi: initialTransaksi,
            onDeleted: () => Navigator.pop(context, true),
          ),
        ),
      ),
    );
  }
}

class DetailTransaksiPane extends StatefulWidget {
  final AppController controller;
  final TransaksiCucian transaksi;
  final VoidCallback? onDeleted;

  const DetailTransaksiPane({
    super.key,
    required this.controller,
    required this.transaksi,
    this.onDeleted,
  });

  @override
  State<DetailTransaksiPane> createState() => _DetailTransaksiPaneState();
}

class _DetailTransaksiPaneState extends State<DetailTransaksiPane> {
  final ImagePicker _picker = ImagePicker();
  late TransaksiCucian _tx;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _tx = widget.transaksi;
    if (!_tx.isOfflineDraft && _tx.idTransaksi > 0) {
      _reloadFromServer();
    }
  }

  @override
  void didUpdateWidget(covariant DetailTransaksiPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.transaksi.idTransaksi != oldWidget.transaksi.idTransaksi ||
        widget.transaksi.clientUid != oldWidget.transaksi.clientUid ||
        widget.transaksi.status != oldWidget.transaksi.status ||
        widget.transaksi.jumlahFotoKotor !=
            oldWidget.transaksi.jumlahFotoKotor ||
        widget.transaksi.jumlahFotoBersih !=
            oldWidget.transaksi.jumlahFotoBersih) {
      _tx = widget.transaksi;
      if (!_tx.isOfflineDraft &&
          _tx.idTransaksi > 0 &&
          widget.transaksi.idTransaksi != oldWidget.transaksi.idTransaksi) {
        _reloadFromServer();
      }
    }
  }

  Future<void> _reloadFromServer() async {
    final targetId = _tx.idTransaksi;
    try {
      final fresh = await widget.controller.fetchTransactionDetail(targetId);
      if (mounted && _tx.idTransaksi == targetId) {
        setState(() => _tx = fresh);
      }
    } catch (_) {
      // Tetap tampilkan cache yang sudah ada saat offline.
    }
  }

  Future<void> _changeStatus(String newStatus) async {
    setState(() => _isBusy = true);
    try {
      final updated = await widget.controller.updateTransaction(
        idTransaksi: _tx.idTransaksi,
        status: newStatus,
      );
      if (mounted) {
        setState(() => _tx = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status diubah menjadi $newStatus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah status: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _quickAddPhoto(String kategori) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih Foto dari Galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final photos = <PickedPhoto>[];
    if (source == ImageSource.gallery) {
      final picked = await _picker.pickMultiImage(
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 70,
      );
      photos.addAll(await Future.wait(picked.map(PickedPhoto.fromXFile)));
    } else {
      final picked = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 70,
      );
      if (picked != null) photos.add(await PickedPhoto.fromXFile(picked));
    }
    if (photos.isEmpty) return;

    setState(() => _isBusy = true);
    try {
      final updated = await widget.controller.uploadPhotos(
        idTransaksi: _tx.idTransaksi,
        kategoriFoto: kategori,
        photos: photos,
      );
      if (mounted) {
        setState(() => _tx = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${photos.length} foto berhasil diupload.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal upload foto: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openPickupCompleteSheet() async {
    final beratCtrl = TextEditingController(
      text: _tx.beratKg != null ? _tx.beratKg.toString() : '',
    );
    final biayaCtrl = TextEditingController(
      text: _tx.totalBiaya > 0 ? _tx.totalBiaya.toString() : '',
    );
    var statusBayar = _tx.statusBayar;
    final selectedPhotos = <PickedPhoto>[];

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> pick(ImageSource source) async {
            if (source == ImageSource.gallery) {
              final files = await _picker.pickMultiImage(
                maxWidth: 1280,
                maxHeight: 1280,
                imageQuality: 70,
              );
              if (files.isNotEmpty) {
                final loaded =
                    await Future.wait(files.map(PickedPhoto.fromXFile));
                setModalState(() => selectedPhotos.addAll(loaded));
              }
            } else {
              final file = await _picker.pickImage(
                source: ImageSource.camera,
                maxWidth: 1280,
                maxHeight: 1280,
                imageQuality: 70,
              );
              if (file != null) {
                final loaded = await PickedPhoto.fromXFile(file);
                setModalState(() => selectedPhotos.add(loaded));
              }
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ambil Baju Bersih & Selesaikan',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Upload foto baju bersih / struk laundry. Foto baju kotor tetap tersimpan untuk perbandingan.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => pick(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Kamera'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => pick(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Galeri'),
                        ),
                      ),
                    ],
                  ),
                  if (selectedPhotos.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 86,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: selectedPhotos.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                selectedPhotos[idx].bytes,
                                width: 86,
                                height: 86,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: InkWell(
                                onTap: () => setModalState(
                                  () => selectedPhotos.removeAt(idx),
                                ),
                                child: const CircleAvatar(
                                  radius: 11,
                                  backgroundColor: Colors.black54,
                                  child: Icon(
                                    Icons.close,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: beratCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Berat (Kg)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: biayaCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Total Biaya (Rp)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'Belum Lunas',
                        label: Text('Belum Lunas'),
                      ),
                      ButtonSegment(
                        value: 'Lunas',
                        label: Text('Lunas'),
                      ),
                    ],
                    selected: {statusBayar},
                    onSelectionChanged: (s) =>
                        setModalState(() => statusBayar = s.first),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      if (selectedPhotos.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Tambahkan minimal 1 foto baju bersih / struk.',
                            ),
                          ),
                        );
                        return;
                      }
                      Navigator.pop(ctx, true);
                    },
                    icon: const Icon(Icons.verified_outlined),
                    label: const Text('Upload & Tandai Selesai Diambil'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (confirmed == true && selectedPhotos.isNotEmpty) {
      setState(() => _isBusy = true);
      try {
        final berat =
            double.tryParse(beratCtrl.text.trim().replaceAll(',', '.'));
        final biaya =
            int.tryParse(biayaCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
                0;
        final updated = await widget.controller.uploadPhotos(
          idTransaksi: _tx.idTransaksi,
          kategoriFoto: 'Bersih_Struk',
          photos: selectedPhotos,
          nextStatus: 'Selesai Diambil',
          statusBayar: statusBayar,
          beratKg: berat,
          totalBiaya: biaya,
        );
        if (mounted) {
          setState(() => _tx = updated);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cucian selesai diambil & foto bersih tersimpan!'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal upload: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isBusy = false);
      }
    }

    beratCtrl.dispose();
    biayaCtrl.dispose();
  }

  Future<void> _openEditInfoDialog() async {
    final catatanCtrl = TextEditingController(text: _tx.catatanPakaian ?? '');
    final hpCtrl = TextEditingController(text: _tx.noHpPelanggan ?? '');
    final alamatCtrl = TextEditingController(text: _tx.alamatJemput ?? '');
    final beratCtrl = TextEditingController(
      text: _tx.beratKg != null ? _tx.beratKg.toString() : '',
    );
    final biayaCtrl = TextEditingController(
      text: _tx.totalBiaya > 0 ? _tx.totalBiaya.toString() : '',
    );
    var statusBayar = _tx.statusBayar;

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Perbarui Info & Biaya'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: hpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'No. HP'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: alamatCtrl,
                  decoration: const InputDecoration(labelText: 'Alamat Jemput'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: catatanCtrl,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'Catatan Pakaian'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: beratCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Berat (Kg)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: biayaCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Total Biaya (Rp)'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: statusBayar,
                  decoration: const InputDecoration(labelText: 'Status Bayar'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Belum Lunas', child: Text('Belum Lunas')),
                    DropdownMenuItem(value: 'Lunas', child: Text('Lunas')),
                  ],
                  onChanged: (v) =>
                      setDlgState(() => statusBayar = v ?? 'Belum Lunas'),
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
      ),
    );

    if (save == true) {
      setState(() => _isBusy = true);
      try {
        final updated = await widget.controller.updateTransaction(
          idTransaksi: _tx.idTransaksi,
          noHpPelanggan: hpCtrl.text.trim(),
          alamatJemput: alamatCtrl.text.trim(),
          catatanPakaian: catatanCtrl.text.trim(),
          beratKg: double.tryParse(beratCtrl.text.trim().replaceAll(',', '.')),
          totalBiaya: int.tryParse(
                biayaCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              ) ??
              0,
          statusBayar: statusBayar,
        );
        if (mounted) setState(() => _tx = updated);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal update: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isBusy = false);
      }
    }

    catatanCtrl.dispose();
    hpCtrl.dispose();
    alamatCtrl.dispose();
    beratCtrl.dispose();
    biayaCtrl.dispose();
  }

  Future<void> _confirmDeleteTransaction() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: const Text(
          'Semua data transaksi beserta foto baju kotor & bersih akan dihapus permanen.',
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

    setState(() => _isBusy = true);
    try {
      if (_tx.isOfflineDraft) {
        await widget.controller.deleteOfflineDraft(_tx.clientUid ?? '');
      } else {
        await widget.controller.deleteTransaction(_tx.idTransaksi);
      }
      widget.onDeleted?.call();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _confirmDeletePhoto(CucianPhoto photo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Foto Ini?'),
        content: const Text('Foto akan dihapus dari database dan folder XAMPP.'),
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

    setState(() => _isBusy = true);
    try {
      final updated = await widget.controller.deletePhoto(photo.idFoto);
      if (mounted) setState(() => _tx = updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus foto: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  List<CucianPhoto> get _dirtyPhotosForDisplay {
    if (_tx.isOfflineDraft) {
      return _tx.localPhotoPaths
          .asMap()
          .entries
          .map(
            (e) => CucianPhoto(
              idFoto: e.key,
              idTransaksi: _tx.idTransaksi,
              namaFileFoto: 'offline_${e.key}.jpg',
              kategoriFoto: 'Kotor',
              waktuFoto: _tx.waktuKirim,
              url: '',
              localPath: e.value,
            ),
          )
          .toList();
    }
    return _tx.fotoKotor;
  }

  @override
  Widget build(BuildContext context) {
    final dirtyPhotos = _dirtyPhotosForDisplay;
    final cleanPhotos = _tx.fotoBersih;

    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh:
                    _tx.isOfflineDraft ? () async {} : _reloadFromServer,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildHeaderCard(),
                    const SizedBox(height: 12),
                    _buildSideBySidePhotoComparison(dirtyPhotos, cleanPhotos),
                    const SizedBox(height: 12),
                    _buildInfoCard(),
                    if (_tx.riwayatStatus.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _buildStatusHistoryCard(),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            if (!_tx.isOfflineDraft) _buildActionBar(),
          ],
        ),
        if (_isBusy)
          Container(
            color: Colors.black26,
            child: const Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Widget _buildHeaderCard() {
    final statusFg = _tx.isOfflineDraft
        ? const Color(0xFFC2410C)
        : Formatters.statusForeground(_tx.status);
    final statusBg = _tx.isOfflineDraft
        ? const Color(0xFFFFEDD5)
        : Formatters.statusBackground(_tx.status);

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _tx.displayKode,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _tx.namaPelanggan,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.local_laundry_service_outlined,
                            size: 15, color: AppColors.primary),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _tx.kodeLaundry != null
                                ? '${_tx.namaLaundry} (${_tx.kodeLaundry})'
                                : _tx.namaLaundry,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _tx.isOfflineDraft ? 'Antrean Offline' : _tx.status,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: statusFg,
                  ),
                ),
              ),
              if (!_tx.isOfflineDraft)
                IconButton(
                  tooltip: 'Edit Info & Biaya',
                  onPressed: _isBusy ? null : _openEditInfoDialog,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              IconButton(
                tooltip: 'Hapus Transaksi',
                onPressed: _isBusy ? null : _confirmDeleteTransaction,
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                  size: 20,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: _TimelineTile(
                  label: 'Dikirim ke Laundry',
                  time: Formatters.dateTimeShort(_tx.waktuKirim),
                  active: true,
                ),
              ),
              Expanded(
                child: _TimelineTile(
                  label: 'Selesai Diambil',
                  time: _tx.waktuAmbil != null
                      ? Formatters.dateTimeShort(_tx.waktuAmbil)
                      : 'Belum diambil',
                  active: _tx.isSelesai,
                ),
              ),
            ],
          ),
          if (!_tx.isOfflineDraft) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_tx.status != 'Dikirim ke Laundry')
                  OutlinedButton.icon(
                    onPressed: _isBusy
                        ? null
                        : () => _changeStatus('Dikirim ke Laundry'),
                    icon: const Icon(Icons.local_shipping_outlined, size: 16),
                    label: const Text('Set Dikirim'),
                  ),
                if (_tx.status != 'Siap Diambil')
                  OutlinedButton.icon(
                    onPressed:
                        _isBusy ? null : () => _changeStatus('Siap Diambil'),
                    icon: const Icon(Icons.inventory_2_outlined, size: 16),
                    label: const Text('Set Siap Diambil'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSideBySidePhotoComparison(
    List<CucianPhoto> dirtyPhotos,
    List<CucianPhoto> cleanPhotos,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.compare_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Komparasi Foto (Before / After)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Tap foto mana saja untuk zoom dan cek kecocokan pakaian.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PhotoColumnBox(
                  title: 'Sebelum (Kotor)',
                  count: dirtyPhotos.length,
                  accentFg: const Color(0xFFB45309),
                  accentBg: const Color(0xFFFFFBEB),
                  accentBorder: const Color(0xFFFDE68A),
                  emptyText: 'Belum ada foto kotor',
                  photos: dirtyPhotos,
                  viewerTitle: 'Foto Baju Kotor',
                  serverBaseUrl: widget.controller.serverUrl,
                  allowMutate: !_tx.isOfflineDraft,
                  onAddPressed: () => _quickAddPhoto('Kotor'),
                  onDeletePhoto: _confirmDeletePhoto,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PhotoColumnBox(
                  title: 'Sesudah (Bersih)',
                  count: cleanPhotos.length,
                  accentFg: const Color(0xFF15803D),
                  accentBg: const Color(0xFFF0FDF4),
                  accentBorder: const Color(0xFFBBF7D0),
                  emptyText: 'Upload saat ambil cucian',
                  photos: cleanPhotos,
                  viewerTitle: 'Foto Bersih & Struk',
                  serverBaseUrl: widget.controller.serverUrl,
                  allowMutate: !_tx.isOfflineDraft,
                  onAddPressed: () => _quickAddPhoto('Bersih_Struk'),
                  onDeletePhoto: _confirmDeletePhoto,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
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
          const Text(
            'Rincian Cucian',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _InfoRow(label: 'Kode Transaksi', value: _tx.displayKode),
          if (_tx.kodePelanggan != null)
            _InfoRow(label: 'ID Pelanggan', value: _tx.kodePelanggan!),
          _InfoRow(label: 'Catatan Pakaian', value: _tx.catatanPakaian ?? '-'),
          _InfoRow(label: 'No. HP Pelanggan', value: _tx.noHpPelanggan ?? '-'),
          _InfoRow(label: 'Alamat Jemput', value: _tx.alamatJemput ?? '-'),
          _InfoRow(
            label: 'Berat',
            value: _tx.beratKg != null ? '${_tx.beratKg} kg' : '-',
          ),
          _InfoRow(
            label: 'Biaya & Bayar',
            value: '${Formatters.rupiah(_tx.totalBiaya)} • ${_tx.statusBayar}',
          ),
        ],
      ),
    );
  }

  Widget _buildStatusHistoryCard() {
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
          const Row(
            children: [
              Icon(Icons.history_outlined, size: 17, color: AppColors.primary),
              SizedBox(width: 6),
              Text(
                'Riwayat Status (Audit Log)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ..._tx.riwayatStatus.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(
                      Icons.circle,
                      size: 8,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.statusSebelumnya == null
                              ? item.statusBaru
                              : '${item.statusSebelumnya} -> ${item.statusBaru}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (item.keterangan != null)
                          Text(
                            item.keterangan!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        Text(
                          Formatters.dateTimeShort(item.waktuUbah),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar() {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: _isBusy ? null : _openPickupCompleteSheet,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: Text(
            _tx.isSelesai
                ? 'Tambah Foto Bersih / Struk'
                : 'Ambil: Upload Foto Bersih & Selesai',
          ),
        ),
      ),
    );
  }
}

class _PhotoColumnBox extends StatelessWidget {
  final String title;
  final int count;
  final Color accentFg;
  final Color accentBg;
  final Color accentBorder;
  final String emptyText;
  final List<CucianPhoto> photos;
  final String viewerTitle;
  final String serverBaseUrl;
  final bool allowMutate;
  final VoidCallback onAddPressed;
  final void Function(CucianPhoto photo) onDeletePhoto;

  const _PhotoColumnBox({
    required this.title,
    required this.count,
    required this.accentFg,
    required this.accentBg,
    required this.accentBorder,
    required this.emptyText,
    required this.photos,
    required this.viewerTitle,
    required this.serverBaseUrl,
    required this.allowMutate,
    required this.onAddPressed,
    required this.onDeletePhoto,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accentBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$title ($count)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: accentFg,
                  ),
                ),
              ),
              if (allowMutate)
                IconButton(
                  tooltip: 'Tambah $viewerTitle',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: onAddPressed,
                  icon: Icon(Icons.add_circle_outline, size: 19, color: accentFg),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (photos.isEmpty)
            Container(
              height: 112,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                emptyText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: photos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemBuilder: (context, index) {
                final photo = photos[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PhotoViewerScreen(
                          photos: photos,
                          initialIndex: index,
                          serverBaseUrl: serverBaseUrl,
                          title: viewerTitle,
                        ),
                      ),
                    );
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _buildThumb(photo),
                      ),
                      if (allowMutate && photo.idFoto > 0)
                        Positioned(
                          top: 3,
                          right: 3,
                          child: InkWell(
                            onTap: () => onDeletePhoto(photo),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildThumb(CucianPhoto photo) {
    if (photo.localPath != null && photo.localPath!.isNotEmpty) {
      return buildLocalPhotoImage(
        photo.localPath!,
        fit: BoxFit.cover,
        fallback: Container(
          color: const Color(0xFFF1F5F9),
          child: const Icon(
            Icons.broken_image_outlined,
            color: AppColors.textMuted,
          ),
        ),
      );
    }

    final url = Formatters.photoUrl(
      serverBaseUrl,
      photo.namaFileFoto,
      fallback: photo.url,
    );

    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: const Color(0xFFF1F5F9),
        child: const Icon(
          Icons.broken_image_outlined,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  final String label;
  final String time;
  final bool active;

  const _TimelineTile({
    required this.label,
    required this.time,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              active ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 16,
              color: active ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? AppColors.textDark : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 22, top: 2),
          child: Text(
            time,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 122,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
