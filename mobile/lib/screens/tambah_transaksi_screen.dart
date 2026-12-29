import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/laundry_partner.dart';
import '../models/pelanggan.dart';
import '../models/picked_photo.dart';
import '../state/app_controller.dart';
import '../utils/formatters.dart';

class TambahTransaksiScreen extends StatefulWidget {
  final AppController controller;

  const TambahTransaksiScreen({
    super.key,
    required this.controller,
  });

  @override
  State<TambahTransaksiScreen> createState() => _TambahTransaksiScreenState();
}

class _TambahTransaksiScreenState extends State<TambahTransaksiScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();
  final _beratCtrl = TextEditingController();
  final _biayaCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  LaundryPartner? _selectedLaundry;
  Pelanggan? _selectedCustomer;
  String _statusBayar = 'Belum Lunas';
  final List<PickedPhoto> _photos = [];
  bool _isSaving = false;

  static const List<String> _quickNotes = [
    'Kemeja & Celana',
    'Pakaian Harian Campur',
    'Seprai & Bedcover',
    'Jaket / Pakaian Tebal',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.controller.laundries.isNotEmpty) {
      _selectedLaundry = widget.controller.laundries.first;
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hpCtrl.dispose();
    _alamatCtrl.dispose();
    _catatanCtrl.dispose();
    _beratCtrl.dispose();
    _biayaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      if (source == ImageSource.gallery) {
        final files = await _picker.pickMultiImage(
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 70,
        );
        if (files.isNotEmpty) {
          final loaded = await Future.wait(files.map(PickedPhoto.fromXFile));
          if (mounted) {
            setState(() => _photos.addAll(loaded));
          }
        }
        return;
      }

      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 70,
      );
      if (file != null) {
        final loaded = await PickedPhoto.fromXFile(file);
        if (mounted) {
          setState(() => _photos.add(loaded));
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  Future<void> _showQuickAddLaundry() async {
    final nameCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Mitra Laundry'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama Laundry',
            hintText: 'Contoh: Berkah Laundry',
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

    final nama = nameCtrl.text.trim();
    nameCtrl.dispose();

    if (created == true && nama.isNotEmpty) {
      try {
        await widget.controller.saveLaundry(namaLaundry: nama);
        if (!mounted) return;
        final found = widget.controller.laundries.where(
          (l) => l.namaLaundry.toLowerCase() == nama.toLowerCase(),
        );
        setState(() {
          if (found.isNotEmpty) _selectedLaundry = found.first;
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menambah laundry: $e')),
        );
      }
    }
  }

  Future<void> _submit({bool forceOffline = false}) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedLaundry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tujuan laundry terlebih dahulu.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final berat = double.tryParse(_beratCtrl.text.trim().replaceAll(',', '.'));
      final biaya =
          int.tryParse(_biayaCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

      final outcome = await widget.controller.createTransaction(
        idPelanggan: _selectedCustomer?.idPelanggan,
        namaPelanggan: _namaCtrl.text.trim(),
        noHpPelanggan: _hpCtrl.text.trim(),
        alamatJemput: _alamatCtrl.text.trim(),
        laundry: _selectedLaundry!,
        catatanPakaian: _catatanCtrl.text.trim(),
        beratKg: berat,
        totalBiaya: biaya,
        statusBayar: _statusBayar,
        photos: List<PickedPhoto>.from(_photos),
        forceOffline: forceOffline,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(outcome.message)),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final laundries = widget.controller.laundries;
    if (_selectedLaundry == null && laundries.isNotEmpty) {
      _selectedLaundry = laundries.first;
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Input Cucian Baru',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
            _SectionCard(
              title: 'Data Pelanggan & Tujuan',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.controller.customers.isNotEmpty) ...[
                    const Text(
                      'Pelanggan Terdaftar (opsional)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: const Text('Pelanggan Baru'),
                              selected: _selectedCustomer == null,
                              onSelected: (_) {
                                setState(() {
                                  _selectedCustomer = null;
                                  _namaCtrl.clear();
                                  _hpCtrl.clear();
                                  _alamatCtrl.clear();
                                });
                              },
                            ),
                          ),
                          ...widget.controller.customers.map(
                            (c) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                    '${c.namaPelanggan} (${c.kodePelanggan})'),
                                selected: _selectedCustomer?.idPelanggan ==
                                    c.idPelanggan,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedCustomer = c;
                                    _namaCtrl.text = c.namaPelanggan;
                                    _hpCtrl.text = c.noHp ?? '';
                                    _alamatCtrl.text = c.alamat ?? '';
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _namaCtrl,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (value) {
                      if (_selectedCustomer != null &&
                          value.trim().toLowerCase() !=
                              _selectedCustomer!.namaPelanggan.toLowerCase()) {
                        setState(() => _selectedCustomer = null);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Nama Pelanggan *',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: _selectedLaundry?.idLaundry,
                          decoration: const InputDecoration(
                            labelText: 'Tujuan Laundry *',
                            prefixIcon:
                                Icon(Icons.local_laundry_service_outlined),
                          ),
                          items: laundries
                              .map(
                                (l) => DropdownMenuItem<int>(
                                  value: l.idLaundry,
                                  child: Text(l.namaLaundry),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedLaundry = laundries.firstWhere(
                                (l) => l.idLaundry == val,
                                orElse: () => laundries.first,
                              );
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Tambah Mitra Laundry',
                        onPressed: _showQuickAddLaundry,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _hpCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'No. HP / WhatsApp (Opsional)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _alamatCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Alamat Jemput / Antar (Opsional)',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Detail Pakaian & Biaya',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _quickNotes
                        .map(
                          (note) => ActionChip(
                            label: Text(note, style: const TextStyle(fontSize: 12)),
                            onPressed: () {
                              final current = _catatanCtrl.text.trim();
                              _catatanCtrl.text =
                                  current.isEmpty ? note : '$current, $note';
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _catatanCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Pakaian',
                      hintText: 'Contoh: 3 kemeja putih, 2 jeans, total 8 potong',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _beratCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Berat (Kg)',
                            hintText: 'Opsional',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _biayaCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Biaya (Rp)',
                            hintText: '0',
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
                        icon: Icon(Icons.hourglass_bottom_outlined),
                      ),
                      ButtonSegment(
                        value: 'Lunas',
                        label: Text('Lunas'),
                        icon: Icon(Icons.check_circle_outline),
                      ),
                    ],
                    selected: {_statusBayar},
                    onSelectionChanged: (set) {
                      setState(() => _statusBayar = set.first);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Foto Baju Kotor (${_photos.length})',
              subtitle:
                  'Disimpan sebagai bukti kondisi awal sebelum dikirim ke laundry.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Buka Kamera'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Pilih Galeri'),
                        ),
                      ),
                    ],
                  ),
                  if (_photos.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 104,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _photos.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, idx) {
                          return Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  _photos[idx].bytes,
                                  width: 104,
                                  height: 104,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: InkWell(
                                  onTap: () => setState(
                                    () => _photos.removeAt(idx),
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              onPressed: _isSaving ? null : () => _submit(),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _isSaving
                    ? 'Menyimpan...'
                    : 'Simpan & Kirim ke Laundry',
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _isSaving ? null : () => _submit(forceOffline: true),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Simpan ke Antrean Offline HP Dulu'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _SectionCard({
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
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
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
