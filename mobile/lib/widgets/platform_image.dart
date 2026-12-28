import 'dart:convert';

import 'package:flutter/material.dart';

import 'platform_image_io.dart'
    if (dart.library.js_interop) 'platform_image_web.dart';

Widget buildLocalPhotoImage(
  String pathOrDataUrl, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Widget? fallback,
}) {
  if (pathOrDataUrl.startsWith('data:') && pathOrDataUrl.contains(';base64,')) {
    try {
      final b64 = pathOrDataUrl.split(';base64,').last;
      return Image.memory(
        base64Decode(b64),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
      );
    } catch (_) {
      return fallback ?? const SizedBox.shrink();
    }
  }

  return buildPlatformFileImage(
    pathOrDataUrl,
    width: width,
    height: height,
    fit: fit,
    fallback: fallback,
  );
}
