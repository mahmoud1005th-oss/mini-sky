import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class AvatarSpriteRenderer {
  static final Paint _highQualityPaint = Paint()
    ..filterQuality = FilterQuality.high
    ..isAntiAlias = true;

  static const Rect _srcRect = Rect.fromLTWH(0, 0, 256, 256);

  /// ترسم الـ 11 طبقة بالترتيب (0 إلى 10) في مكان اللاعب بدقة عالية
  static void drawAvatar({
    required Canvas canvas,
    required Rect dstRect,
    required List<ui.Image?> orderedLayerImages, // قائمة طولها 11 (من 0 لـ 10)
    bool facingLeft = false,
  }) {
    canvas.save();
    if (facingLeft) {
      final cx = dstRect.center.dx;
      canvas.translate(cx, 0);
      canvas.scale(-1, 1);
      canvas.translate(-cx, 0);
    }

    for (final img in orderedLayerImages) {
      if (img != null) {
        canvas.drawImageRect(img, _srcRect, dstRect, _highQualityPaint);
      }
    }
    canvas.restore();
  }
}
