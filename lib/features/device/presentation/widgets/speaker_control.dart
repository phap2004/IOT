import 'package:flutter/material.dart';
import 'package:doaniot/core/theme/app_colors.dart';
import 'dart:math';

class SpeakerControl extends StatefulWidget {
  const SpeakerControl({super.key});

  @override
  State<SpeakerControl> createState() => _SpeakerControlState();
}

class _SpeakerControlState extends State<SpeakerControl> {
  double _volume = 65;
  bool _isPlaying = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        // Song Info
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.music_note, color: Colors.white),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Shape of You",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    "Ed Sheeran",
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 40),

        // Circular Volume
        Expanded(
          child: Center(
            child: SizedBox(
              width: 300,
              height: 300,
              child: CustomPaint(
                painter: VolumePainter(),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "${_volume.toInt()}%",
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Text(
                        "Volume",
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 40),

        // Controls
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.skip_previous,
                size: 32,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 32),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isPlaying = !_isPlaying;
                });
              },
              child: Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blueAccent,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  _isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
            const SizedBox(width: 32),
            IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.skip_next,
                size: 32,
                color: AppColors.primary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),
        // Progress Bar (Fake)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "02:48",
                style: TextStyle(color: AppColors.textSecondary),
              ),
              Expanded(
                child: Container(
                  height: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  color: Colors.grey[300],
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.6,
                    child: Container(color: AppColors.primary),
                  ),
                ),
              ),
              const Text(
                "03:53",
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}

class VolumePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // final rect = Rect.fromLTWH(0, 0, size.width, size.height); // Unused
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final bgPaint = Paint()
      ..color = Colors.grey[200]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round;

    // Draw background arc (270 degrees)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 20),
      pi * 0.75,
      pi * 1.5,
      false,
      bgPaint,
    );

    final activePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round;

    // Draw active arc (approx 65%)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 20),
      pi * 0.75,
      pi * 1.0,
      false,
      activePaint,
    );

    // Draw Thumb
    final thumbAngle = pi * 0.75 + pi * 1.0;
    final thumbX = center.dx + (radius - 20) * cos(thumbAngle);
    final thumbY = center.dy + (radius - 20) * sin(thumbAngle);

    final thumbBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(thumbX, thumbY), 12, thumbBorderPaint);

    final thumbOutter = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    canvas.drawCircle(Offset(thumbX, thumbY), 12, thumbOutter);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
