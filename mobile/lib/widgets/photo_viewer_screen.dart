import 'package:flutter/material.dart';

import '../models/cucian_photo.dart';
import '../utils/formatters.dart';
import 'platform_image.dart';

class PhotoViewerScreen extends StatefulWidget {
  final List<CucianPhoto> photos;
  final int initialIndex;
  final String serverBaseUrl;
  final String title;

  const PhotoViewerScreen({
    super.key,
    required this.photos,
    required this.initialIndex,
    required this.serverBaseUrl,
    required this.title,
  });

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.photos.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.photos[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.title} (${_currentIndex + 1}/${widget.photos.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              current.waktuFoto.isNotEmpty
                  ? 'Diambil: ${Formatters.dateTimeShort(current.waktuFoto)}'
                  : 'Pinch untuk zoom',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.photos.length,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        itemBuilder: (context, index) {
          final photo = widget.photos[index];
          return InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.5,
            child: Center(
              child: _buildImage(photo),
            ),
          );
        },
      ),
    );
  }

  Widget _buildImage(CucianPhoto photo) {
    if (photo.localPath != null && photo.localPath!.isNotEmpty) {
      return buildLocalPhotoImage(
        photo.localPath!,
        fit: BoxFit.contain,
        fallback: _brokenImage(),
      );
    }

    final url = Formatters.photoUrl(
      widget.serverBaseUrl,
      photo.namaFileFoto,
      fallback: photo.url,
    );

    return Image.network(
      url,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      },
      errorBuilder: (_, _, _) => _brokenImage(),
    );
  }

  Widget _brokenImage() {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.broken_image_outlined, color: Colors.white54, size: 56),
        SizedBox(height: 12),
        Text(
          'Foto tidak dapat dimuat.\nPastikan tersambung ke server XAMPP.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70),
        ),
      ],
    );
  }
}
