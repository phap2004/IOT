import 'package:flutter/material.dart';
import 'package:doaniot/core/theme/app_colors.dart';
import 'dart:math';

class ACControl extends StatefulWidget {
  const ACControl({super.key});

  @override
  State<ACControl> createState() => _ACControlState();
}

class _ACControlState extends State<ACControl> {
  int _temp = 20;
  String _selectedMode = 'Cooling';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Mode Tabs
        Container(
          height: 50,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            children: [
              _buildTab('Cooling'),
              _buildTab('Heating'),
              _buildTab('Purifying'),
            ],
          ),
        ),
        const SizedBox(height: 40),

        // Circular Temp Slider
        Expanded(
          child: Center(
            child: SizedBox(
              width: 300,
              height: 300,
              child: CustomPaint(
                painter: ACPainter(),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "$_temp°c",
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Text(
                        "Temperature",
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 32),

        // Function Grid
        Expanded(
          child: GridView.count(
            crossAxisCount: 4,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.9,
            children: [
              _buildBtn(Icons.dashboard_customize, "Mode"),
              _buildBtn(Icons.air, "Wind Speed"),
              _buildBtn(Icons.swap_vert, "Direction"),
              _buildBtn(Icons.gps_fixed, "Precision"),
              _buildBtn(Icons.eco, "Eco"),
              _buildBtn(Icons.nights_stay, "Sleep"),
              _buildBtn(Icons.timer, "Timer"),
              _buildBtn(Icons.grid_view, "More"),
            ],
          ),
        ),

        // Schedule Button
        Container(
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary.withOpacity(0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: const Text(
              'Schedule Automatic ON/OFF',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTab(String title) {
    final isSelected = _selectedMode == title;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedMode = title;
          });
        },
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBtn(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.textPrimary),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
          maxLines: 2,
        ),
      ],
    );
  }
}

class ACPainter extends CustomPainter {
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

    // Draw active arc (approx 50% for 20 degrees)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 20),
      pi * 0.75,
      pi * 0.8,
      false,
      activePaint,
    );

    // Draw Thumb
    final thumbAngle = pi * 0.75 + pi * 0.8;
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

    // Ticks
    /*
    final tickPaint = Paint()
      ..color = Colors.grey
      ..strokeWidth = 2;

    for (int i = 0; i < 30; i++) {
      // Draw ticks inside
    }
    */
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
