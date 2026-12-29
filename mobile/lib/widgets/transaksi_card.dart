import 'package:flutter/material.dart';

import '../models/transaksi_cucian.dart';
import '../utils/formatters.dart';
import 'platform_image.dart';

class TransaksiCard extends StatelessWidget {
  final TransaksiCucian transaksi;
  final String serverBaseUrl;
  final VoidCallback onTap;
  final bool isSelected;
  final Widget? trailingAction;

  const TransaksiCard({
    super.key,
    required this.transaksi,
    required this.serverBaseUrl,
    required this.onTap,
    this.isSelected = false,
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    final statusBg = transaksi.isOfflineDraft
        ? const Color(0xFFFFEDD5)
        : Formatters.statusBackground(transaksi.status);
    final statusFg = transaksi.isOfflineDraft
        ? const Color(0xFFC2410C)
        : Formatters.statusForeground(transaksi.status);

    final borderColor = isSelected
        ? AppColors.primary
        : (transaksi.isOfflineDraft
            ? const Color(0xFFFDBA74)
            : AppColors.border);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: isSelected ? const Color(0xFFF0FDFA) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: borderColor,
          width: isSelected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            transaksi.displayKode,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        if (transaksi.kodePelanggan != null)
                          Text(
                            transaksi.kodePelanggan!,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          transaksi.isOfflineDraft
                              ? Icons.cloud_off_outlined
                              : Formatters.statusIcon(transaksi.status),
                          size: 13,
                          color: statusFg,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          transaksi.isOfflineDraft
                              ? 'Antrean Offline'
                              : transaksi.status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                transaksi.namaPelanggan,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  const Icon(
                    Icons.local_laundry_service_outlined,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      transaksi.namaLaundry,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (transaksi.catatanPakaian != null &&
                  transaksi.catatanPakaian!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  transaksi.catatanPakaian!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _MiniChip(
                    icon: Icons.schedule,
                    label: Formatters.dateTimeShort(
                      transaksi.isSelesai && transaksi.waktuAmbil != null
                          ? transaksi.waktuAmbil
                          : transaksi.waktuKirim,
                    ),
                  ),
                  _MiniChip(
                    icon: Icons.photo_camera_back_outlined,
                    label: 'Kotor ${transaksi.jumlahFotoKotor}',
                    color: const Color(0xFFB45309),
                    bg: const Color(0xFFFEF3C7),
                  ),
                  _MiniChip(
                    icon: Icons.checkroom_outlined,
                    label: 'Bersih ${transaksi.jumlahFotoBersih}',
                    color: const Color(0xFF15803D),
                    bg: const Color(0xFFDCFCE7),
                  ),
                  if (transaksi.totalBiaya > 0)
                    _MiniChip(
                      icon: Icons.payments_outlined,
                      label:
                          '${Formatters.rupiah(transaksi.totalBiaya)} • ${transaksi.statusBayar}',
                      color: transaksi.isLunas
                          ? const Color(0xFF0F766E)
                          : const Color(0xFFBE123C),
                      bg: transaksi.isLunas
                          ? const Color(0xFFCCFBF1)
                          : const Color(0xFFFFE4E6),
                    ),
                ],
              ),
              if (_hasThumbnailPreview) ...[
                const SizedBox(height: 8),
                _buildThumbnailStrip(),
              ],
              if (trailingAction != null) ...[
                const SizedBox(height: 10),
                trailingAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool get _hasThumbnailPreview =>
      transaksi.localPhotoPaths.isNotEmpty ||
      transaksi.fotoKotor.isNotEmpty ||
      transaksi.fotoBersih.isNotEmpty;

  Widget _buildThumbnailStrip() {
    if (transaksi.isOfflineDraft && transaksi.localPhotoPaths.isNotEmpty) {
      return SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: transaksi.localPhotoPaths.take(4).length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, idx) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: buildLocalPhotoImage(
                transaksi.localPhotoPaths[idx],
                width: 46,
                height: 46,
                fit: BoxFit.cover,
                fallback: _placeholderThumb(),
              ),
            );
          },
        ),
      );
    }

    final previewPhotos = [
      ...transaksi.fotoKotor.take(2),
      ...transaksi.fotoBersih.take(2),
    ];

    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: previewPhotos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, idx) {
          final photo = previewPhotos[idx];
          final url = Formatters.photoUrl(
            serverBaseUrl,
            photo.namaFileFoto,
            fallback: photo.url,
          );
          return Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  url,
                  width: 46,
                  height: 46,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _placeholderThumb(),
                ),
              ),
              Positioned(
                bottom: 2,
                right: 2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: photo.isKotor
                        ? const Color(0xCC92400E)
                        : const Color(0xCC166534),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    photo.isKotor ? 'K' : 'B',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _placeholderThumb() {
    return Container(
      width: 46,
      height: 46,
      color: const Color(0xFFF1F5F9),
      child: const Icon(
        Icons.image_not_supported_outlined,
        size: 18,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;

  const _MiniChip({
    required this.icon,
    required this.label,
    this.color = AppColors.textMuted,
    this.bg = const Color(0xFFF1F5F9),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
