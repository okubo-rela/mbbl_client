import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class BubbleMarkerPainter {
  static Future<Uint8List> createBubbleMarker({
    required String breathType,
    String? userInitial,
    String? bubbleText,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Get color based on breath type
    final Color color = _getBreathTypeColor(breathType);

    // Calculate sizes
    const circleRadius = 20.0;
    const circlePadding = 8.0;

    // If we have bubble text, calculate speech bubble size
    double bubbleWidth = 0;
    double bubbleHeight = 0;
    TextPainter? textPainter;

    if (bubbleText != null && bubbleText.isNotEmpty) {
      textPainter = TextPainter(
        text: TextSpan(
          text: bubbleText.length > 20
              ? '${bubbleText.substring(0, 20)}...'
              : bubbleText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      );
      textPainter.layout(maxWidth: 120);
      bubbleWidth = textPainter.width + 20;
      bubbleHeight = textPainter.height + 12;
    }

    // Calculate total size
    final totalWidth = bubbleWidth > 0 ? bubbleWidth.max(80.0) : 80.0;
    final totalHeight =
        bubbleHeight > 0 ? bubbleHeight + circleRadius * 2 + 10 : 80.0;

    // Draw speech bubble if text exists
    if (bubbleText != null && bubbleText.isNotEmpty && textPainter != null) {
      final bubbleRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          (totalWidth - bubbleWidth) / 2,
          5,
          bubbleWidth,
          bubbleHeight,
        ),
        const Radius.circular(12),
      );

      // Speech bubble background
      final bubblePaint = Paint()
        ..color = const Color(0xFF2D2D2D)
        ..style = PaintingStyle.fill;

      canvas.drawRRect(bubbleRect, bubblePaint);

      // Draw small triangle pointer
      final path = Path();
      final pointerX = totalWidth / 2;
      final pointerTop = 5 + bubbleHeight;
      path.moveTo(pointerX - 6, pointerTop);
      path.lineTo(pointerX, pointerTop + 6);
      path.lineTo(pointerX + 6, pointerTop);
      path.close();
      canvas.drawPath(path, bubblePaint);

      // Draw text
      textPainter.paint(
        canvas,
        Offset(
          (totalWidth - textPainter.width) / 2,
          5 + (bubbleHeight - textPainter.height) / 2,
        ),
      );
    }

    // Draw the circular icon at the bottom
    final circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final circleStrokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final circleCenter = Offset(
      totalWidth / 2,
      totalHeight - circleRadius - circlePadding,
    );

    // Draw circle
    canvas.drawCircle(circleCenter, circleRadius, circlePaint);
    canvas.drawCircle(circleCenter, circleRadius, circleStrokePaint);

    // Draw user initial or icon
    if (userInitial != null && userInitial.isNotEmpty) {
      final initialPainter = TextPainter(
        text: TextSpan(
          text: userInitial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      initialPainter.layout();
      initialPainter.paint(
        canvas,
        Offset(
          circleCenter.dx - initialPainter.width / 2,
          circleCenter.dy - initialPainter.height / 2,
        ),
      );
    } else {
      // Draw default icon based on breath type
      final iconPainter = TextPainter(
        text: TextSpan(
          text: _getBreathTypeIcon(breathType),
          style: const TextStyle(fontSize: 18),
        ),
        textDirection: TextDirection.ltr,
      );
      iconPainter.layout();
      iconPainter.paint(
        canvas,
        Offset(
          circleCenter.dx - iconPainter.width / 2,
          circleCenter.dy - iconPainter.height / 2,
        ),
      );
    }

    final picture = recorder.endRecording();
    final img =
        await picture.toImage(totalWidth.toInt(), totalHeight.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);

    return byteData!.buffer.asUint8List();
  }

  static Color _getBreathTypeColor(String breathType) {
    switch (breathType) {
      case 'Piccolo':
        return const Color(0xFF3B82F6); // Blue
      case 'Terra':
        return const Color(0xFF10B981); // Green
      case 'Venti':
        return const Color(0xFFF59E0B); // Orange
      default:
        return Colors.grey;
    }
  }

  static String _getBreathTypeIcon(String breathType) {
    switch (breathType) {
      case 'Piccolo':
        return '☁️';
      case 'Terra':
        return '🌍';
      case 'Venti':
        return '💨';
      default:
        return '•';
    }
  }
}

extension on double {
  double max(double other) => this > other ? this : other;
}
