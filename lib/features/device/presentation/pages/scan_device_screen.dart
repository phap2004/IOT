import 'dart:convert'; // Import để dùng jsonDecode
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

// Đảm bảo import đúng đường dẫn file của bạn
import 'enter_setup_code_screen.dart';
import 'wifi_selection_screen.dart';

class ScanDeviceScreen extends StatefulWidget {
  const ScanDeviceScreen({super.key});

  @override
  State<ScanDeviceScreen> createState() => _ScanDeviceScreenState();
}

class _ScanDeviceScreenState extends State<ScanDeviceScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  // Biến cờ để tránh việc scan liên tục 1 mã nhiều lần gây mở nhiều màn hình
  bool _isHandled = false;

  @override
  void initState() {
    super.initState();
    // Animation cho thanh quét chạy lên xuống
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // --- HÀM XỬ LÝ QR CODE ---
  void _handleQr(String raw) {
    if (_isHandled) return;
    if (raw.isEmpty) return;

    _isHandled = true; // Khóa lại ngay lập tức

    String? deviceName;

    try {
      // 1. Thử parse dạng JSON (Format chuẩn từ ESP-IDF)
      // Format: {"ver":"v1","name":"PROV_XXXXXX","transport":"ble"}
      // Lưu ý: Security 0 không có trường "pop"
      if (raw.startsWith("{")) {
        final Map<String, dynamic> data = jsonDecode(raw);
        if (data.containsKey('name')) {
          deviceName = data['name'];
        }
      }
      // 2. Thử parse dạng Raw Text (nếu bạn tự generate QR chỉ có tên)
      else if (raw.startsWith("PROV_")) {
        deviceName = raw;
      }
    } catch (e) {
      debugPrint("QR Parse Error: $e");
    }

    // 3. Kiểm tra tính hợp lệ (Phải bắt đầu bằng PROV_)
    if (deviceName != null && deviceName.startsWith("PROV_")) {
      debugPrint("Found ESP Device: $deviceName");

      // Dừng camera và chuyển màn hình
      // Sử dụng pushReplacement để user không back lại màn hình scan đang lỗi
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => WifiSelectionScreen(deviceName: deviceName!),
        ),
      );
    } else {
      // Nếu QR không đúng định dạng mong muốn
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Mã QR không hợp lệ: $raw"),
          backgroundColor: Colors.red,
        ),
      );

      // Mở khóa để user quét lại mã khác sau 2 giây
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _isHandled = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          /// 1. CAMERA LAYER
          MobileScanner(
            controller: MobileScannerController(
              detectionSpeed: DetectionSpeed.noDuplicates,
              returnImage: false,
            ),
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                if (barcode.rawValue != null) {
                  _handleQr(barcode.rawValue!);
                  break; // Chỉ lấy mã đầu tiên tìm thấy
                }
              }
            },
          ),

          /// 2. OVERLAY LAYER (Khung quét + Thanh chạy)
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(painter: ScannerOverlayPainter(_animation)),
              ),
            ),
          ),

          /// 3. TOP BAR (Nút đóng & Tiêu đề)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 28,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    'Quét thiết bị',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 48), // Spacer để cân giữa text
                ],
              ),
            ),
          ),

          /// 4. BOTTOM BAR (Nhập thủ công & Các nút giả lập)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Không thể quét mã QR?",
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),

                  // Nút nhập code thủ công
                  GestureDetector(
                    onTap: () {
                      // Đảm bảo bạn đã import màn hình này
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EnterSetupCodeScreen(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: const Text(
                        'Nhập mã thủ công',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Các nút chức năng dưới cùng (Trang trí hoặc mở thư viện ảnh)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Nút mở thư viện (Giả lập hoặc implement image_picker nếu cần)
                      _circleBtn(Icons.image_outlined, () {
                        // TODO: Implement pick image from gallery
                      }),

                      // Nút Shutter (Chụp ảnh - Thường chỉ để trang trí trong App Scan)
                      _shutter(),

                      // Nút Bật đèn Flash
                      _circleBtn(Icons.flash_on, () {
                        // Có thể thêm logic bật đèn flash với controller
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: Colors.white, size: 28),
    ),
  );

  Widget _shutter() => Container(
    width: 70,
    height: 70,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 4),
    ),
    padding: const EdgeInsets.all(4),
    child: const DecoratedBox(
      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
    ),
  );
}

/// ================= OVERLAY PAINTER (Vẽ khung góc & line) =================

class ScannerOverlayPainter extends CustomPainter {
  final Animation<double> animation;

  ScannerOverlayPainter(this.animation) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const double len = 40;

    // Vẽ 4 góc
    final path = Path();
    // Góc trái trên
    path.moveTo(0, len);
    path.lineTo(0, 0);
    path.lineTo(len, 0);

    // Góc phải trên
    path.moveTo(size.width - len, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, len);

    // Góc phải dưới
    path.moveTo(size.width, size.height - len);
    path.lineTo(size.width, size.height);
    path.lineTo(size.width - len, size.height);

    // Góc trái dưới
    path.moveTo(len, size.height);
    path.lineTo(0, size.height);
    path.lineTo(0, size.height - len);

    canvas.drawPath(path, paint);

    // Vẽ đường line chạy lên xuống
    final y = size.height * animation.value;
    final linePaint = Paint()
      ..color = Colors
          .greenAccent // Đổi màu xanh cho nổi bật
      ..strokeWidth = 2
      ..shader = LinearGradient(
        colors: [
          Colors.greenAccent.withOpacity(0),
          Colors.greenAccent,
          Colors.greenAccent.withOpacity(0),
        ],
      ).createShader(Rect.fromLTWH(0, y, size.width, 2));

    canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
