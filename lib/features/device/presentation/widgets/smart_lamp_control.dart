import 'package:flutter/material.dart';
import 'package:doaniot/core/theme/app_colors.dart';
import 'dart:math';

class SmartLampControl extends StatefulWidget {
  const SmartLampControl({super.key});

  @override
  State<SmartLampControl> createState() => _SmartLampControlState();
}

class _SmartLampControlState extends State<SmartLampControl> {
  // State variables
  String _selectedMode = 'White'; // White, Color, Scene

  // Values
  double _brightness = 85;
  double _contrast = 64;
  double _temperature = 0.5; // 0.0 (Warm) -> 1.0 (Cool)
  double _hue = 0.0; // 0 -> 360

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Mode Tabs
        Container(
          height: 48,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              _buildTab('White'),
              _buildTab('Color'),
              _buildTab('Scene'),
            ],
          ),
        ),

        const SizedBox(height: 32),

        // Main Control Area (Wheel)
        Expanded(
          child: Center(
            child: _selectedMode == 'White'
                ? _buildWhiteModeWheel()
                : _selectedMode == 'Color'
                ? _buildColorModeWheel()
                : const Center(child: Text("Scene Selection Placeholder")),
          ),
        ),

        const SizedBox(height: 32),

        // Sliders Area
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              _buildCustomSlider(
                icon: Icons.wb_sunny_outlined,
                value: _brightness,
                onChanged: (val) => setState(() => _brightness = val),
                // label: '${_brightness.toInt()}%', // User removed label param? No, in buildCustomSlider user added logic.
              ),
              if (_selectedMode == 'Color') ...[
                const SizedBox(height: 16),
                _buildCustomSlider(
                  icon: Icons.contrast,
                  value: _contrast,
                  onChanged: (val) => setState(() => _contrast = val),
                  isContrast: true,
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Schedule Button
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary.withOpacity(0.1),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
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
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomSlider({
    required IconData icon,
    required double value,
    required ValueChanged<double> onChanged,
    bool isContrast = false,
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey[600], size: 28),
        const SizedBox(width: 16),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: Colors.grey[200],
              trackHeight: 6.0,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
              // overlayShape: const RoundSliderOverlayShape(overlayRadius: 24.0),
              thumbColor: Colors.white,
              // Tạo viền xanh cho nút kéo bằng cách dùng overlay hoặc custom shape (ở đây dùng đơn giản)
              // Để giống hệt design (nút trắng viền xanh), ta cần CustomThumbShape,
              // nhưng để đơn giản ta dùng thumb trắng + active track xanh.
            ),
            child: Slider(value: value, min: 0, max: 100, onChanged: onChanged),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 40,
          child: Text(
            "${value.toInt()}%",
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  // --- WHITE MODE WHEEL ---
  Widget _buildWhiteModeWheel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        double size = min(constraints.maxWidth, constraints.maxHeight) * 0.85;
        return SizedBox(
          width: size,
          height: size,
          child: CircularControl(
            mode: ControlMode.temperature,
            value: _temperature,
            onChanged: (val) => setState(() => _temperature = val),
            size: size,
          ),
        );
      },
    );
  }

  // --- COLOR MODE WHEEL ---
  Widget _buildColorModeWheel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        double size = min(constraints.maxWidth, constraints.maxHeight) * 0.85;
        return SizedBox(
          width: size,
          height: size,
          child: CircularControl(
            mode: ControlMode.color,
            value: _hue / 360.0,
            onChanged: (val) => setState(() => _hue = val * 360.0),
            size: size,
          ),
        );
      },
    );
  }
}

enum ControlMode { temperature, color }

class CircularControl extends StatefulWidget {
  final ControlMode mode;
  final double value;
  final ValueChanged<double> onChanged;
  final double size;

  const CircularControl({
    super.key,
    required this.mode,
    required this.value,
    required this.onChanged,
    required this.size,
  });

  @override
  State<CircularControl> createState() => _CircularControlState();
}

class _CircularControlState extends State<CircularControl> {
  void _onPanUpdate(Offset localPosition, Size size) {
    Offset center = Offset(size.width / 2, size.height / 2);
    Offset vector = localPosition - center;
    double angle = atan2(vector.dy, vector.dx); // -pi to pi

    double progress = 0.0;

    if (widget.mode == ControlMode.temperature) {
      // Geometry matches WhiteModePainter
      // Start: 2.356 rad (135 deg - Bottom Left)
      // Sweep: 4.712 rad (270 deg - Clockwise to Bottom Right)
      const startAngle = 2.356;
      const sweepAngle = 4.712;

      // 1. Normalize angle to 0..2pi
      double normalized = angle;
      if (normalized < 0) normalized += 2 * pi;

      // 2. Rotate to be relative to startAngle
      double relative = normalized - startAngle;
      if (relative < 0) relative += 2 * pi;

      // 3. Map to progress
      if (relative <= sweepAngle) {
        // In active arc
        progress = relative / sweepAngle;
      } else {
        // In dead zone (Bottom gap)
        // Map to nearest end (0.0 or 1.0)
        double deadZoneStart = sweepAngle;
        double deadZoneEnd = 2 * pi;
        double midPoint = deadZoneStart + (deadZoneEnd - deadZoneStart) / 2;

        if (relative < midPoint) {
          progress = 1.0;
        } else {
          progress = 0.0;
        }
      }
    } else {
      // Full Circle (Color)
      // 0 is usually Right (Red).
      double normalized = angle;
      if (normalized < 0) normalized += 2 * pi;
      progress = normalized / (2 * pi);
    }

    widget.onChanged(progress.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (d) =>
          _onPanUpdate(d.localPosition, Size(widget.size, widget.size)),
      onPanUpdate: (d) =>
          _onPanUpdate(d.localPosition, Size(widget.size, widget.size)),
      child: CustomPaint(
        size: Size(widget.size, widget.size),
        painter: widget.mode == ControlMode.temperature
            ? WhiteModePainter(value: widget.value)
            : ColorModePainter(value: widget.value),
        child: Center(
          child: Container(
            width: widget.size * 0.45,
            height: widget.size * 0.45,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey[100]!, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 15,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Icon(
              Icons.lightbulb, // Or use a prettier asset if available
              size: widget.size * 0.2, // Slightly larger icon
              color: widget.mode == ControlMode.temperature
                  ? Color.lerp(
                      const Color(0xFFFFD54F), // Match warm start
                      const Color(0xFF90CAF9), // Match cool end
                      widget.value,
                    )
                  : HSVColor.fromAHSV(1, widget.value * 360, 1, 1).toColor(),
            ),
          ),
        ),
      ),
    );
  }
}

// --- PAINTERS ---

class WhiteModePainter extends CustomPainter {
  final double value;
  WhiteModePainter({required this.value});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final strokeWidth = 40.0; // Slightly thinner

    // Geometry: Start roughly at 135 deg -> End at 45 deg via Top
    const startAngle = 2.356; // ~135 degrees
    const sweepAngle = 4.712; // ~270 degrees

    final rect = Rect.fromCircle(
      center: center,
      radius: radius - strokeWidth / 2,
    );

    // 1. Draw Track Gradient
    // Use GradientRotation to align start.
    // Define colors for full 360 to handle the gap and caps correctly.
    // Arc is approx 75% of circle (0..0.75).
    // Gap is 0.75..1.0.
    // We split gap at 0.875: 0.75->0.875 is Blue (End Cap), 0.875->1.0 is Orange (Start Cap).
    final gradient = SweepGradient(
      colors: const [
        Color(0xFFFFD54F), // 0.0: Orange (Start)
        Color(0xFFFFF9C4), // 0.25: Yellow
        Color(0xFFE3F2FD), // 0.50: Pale Blue
        Color(0xFF90CAF9), // 0.75: Blue (End)
        Color(0xFF90CAF9), // 0.875: Blue (Keep End Color for Cap)
        Color(0xFFFFD54F), // 0.875: Orange (Switch to Start Color for Cap)
        Color(0xFFFFD54F), // 1.0: Orange (Wrap to Start)
      ],
      stops: const [0.0, 0.25, 0.50, 0.75, 0.875, 0.875, 1.0],
      transform: GradientRotation(startAngle),
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect); // Use rect to map standard sweep?
    // Standard SweepGradient (without start/end) goes 0..2pi.
    // If we use startAngle/endAngle in SweepGradient class (Flutter >? recent), it maps 0..1 to that sector.

    // IMPORTANT: SweepGradient properties startAngle/endAngle crop the gradient,
    // but the stops 0..1 still map to that cropped sector? No.
    // Actually, usually SweepGradient maps 0..1 to 0..2pi unless transform is used.
    // Let's use `transform` for reliable rotation if startAngle/endAngle logic is tricky.
    // OR: Just use simple color stops for 0..1 over full circle but draw only arc?
    // The visual mismatch was because existing gradient didn't align with the arc start.

    // Better Approach for Horseshoe Gradient:
    // Use `createShader` with accurate mapping.

    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);

    // 2. Draw Thumb
    final currentAngle = startAngle + (sweepAngle * value);
    final thumbRadius = radius - strokeWidth / 2;
    final thumbPos = Offset(
      center.dx + thumbRadius * cos(currentAngle),
      center.dy + thumbRadius * sin(currentAngle),
    );

    // Thumb Visual (White circle with custom Border/Shadow)
    // Shadow
    canvas.drawCircle(
      thumbPos,
      20,
      Paint()
        ..color = Colors.black.withOpacity(0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // White Fill
    canvas.drawCircle(thumbPos, 14, Paint()..color = Colors.white);

    // Blue Border Ring (Simulating the design's "Color" mode thumb, or just clean border)
    // Design for White mode thumb seems to be white circle with faint border or shadow.
    // Let's stick to a clean look: White fill, no heavy stroke, maybe subtle grey stroke?
    // Actually typically these apps use the same thumb style.
    // Let's add a small blue stroke to indicate interactivity.
    canvas.drawCircle(
      thumbPos,
      14,
      Paint()
        ..color = AppColors.primary.withOpacity(0.1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant WhiteModePainter oldDelegate) =>
      oldDelegate.value != value;
}

class ColorModePainter extends CustomPainter {
  final double value;
  ColorModePainter({required this.value});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 20; // Inset for tick marks
    final strokeWidth = 40.0;

    // 1. Draw Tick Marks (Outer Ring)
    final tickPaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final int tickCount = 40;
    final double tickRadius = size.width / 2;

    for (int i = 0; i < tickCount; i++) {
      double angle = (i * 2 * pi) / tickCount;
      // Skip ticks near the selected color? No, design has them everywhere.
      Offset p1 = Offset(
        center.dx + (radius + 25) * cos(angle),
        center.dy + (radius + 25) * sin(angle),
      );
      Offset p2 = Offset(
        center.dx + (radius + 35) * cos(angle),
        center.dy + (radius + 35) * sin(angle),
      );
      canvas.drawLine(p1, p2, tickPaint);
    }

    // 2. Draw Color Wheel
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = const SweepGradient(
        colors: [
          Colors.red,
          Colors.yellow,
          Colors.green,
          Colors.cyan,
          Colors.blue,
          Colors.purple,
          Colors.red,
        ],
      ).createShader(rect);

    canvas.drawCircle(center, radius, paint);

    // 3. Draw Thumb
    double angle = value * 2 * pi;
    // Standard SweepGradient starts at 0 (Right) -> Red.
    final thumbPos = Offset(
      center.dx + radius * cos(angle),
      center.dy + radius * sin(angle),
    );

    // Thumb Body
    canvas.drawCircle(thumbPos, 18, Paint()..color = Colors.white);
    // Thumb Border (Ring) - Color of the selected hue or Blue? Design shows Blue ring.
    canvas.drawCircle(
      thumbPos,
      18,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(covariant ColorModePainter oldDelegate) =>
      oldDelegate.value != value;
}
