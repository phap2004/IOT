import 'package:doaniot/api/outlet_control_api.dart';
import 'package:doaniot/features/device/presentation/widgets/outlet_control.dart';
import 'package:doaniot/provider/device_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // 1. Import Provider
import 'package:doaniot/core/theme/app_colors.dart';
import 'package:doaniot/features/device/presentation/widgets/smart_lamp_control.dart';
import 'package:doaniot/features/device/presentation/widgets/smart_camera_control.dart';
import 'package:doaniot/features/device/presentation/widgets/speaker_control.dart';
import 'package:doaniot/features/device/presentation/widgets/ac_control.dart';

class DeviceControlScreen extends StatefulWidget {
  final Map<String, dynamic> device;

  const DeviceControlScreen({super.key, required this.device});

  @override
  State<DeviceControlScreen> createState() => _DeviceControlScreenState();
}

class _DeviceControlScreenState extends State<DeviceControlScreen> {
  bool _isOn = true;

  @override
  void initState() {
    super.initState();
    _isOn = widget.device['isOn'] ?? true;
  }

  @override
  Widget build(BuildContext context) {
    // Lấy outletId từ Provider để sử dụng trong UI nếu cần
    final globalOutletId = context.watch<DeviceProvider>().outletId;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Control Device',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Device Header
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(widget.device['icon'] ?? 'assets/den.png'),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.device['name'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        // Hiển thị Room và ID để debug dễ dàng hơn
                        "${widget.device['room'] ?? "Living Room"} ${globalOutletId != null ? '(ID: $globalOutletId)' : ''}",
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.8,
                  child: Switch(
                    value: _isOn,
                    activeColor: AppColors.primary,
                    onChanged: (val) async {
                      setState(() {
                        _isOn = val;
                      });

                      // Lấy ID từ Provider (ưu tiên ID mới nhất vừa thêm)
                      final providerId = context.read<DeviceProvider>().outletId;
                      
                      // Nếu Provider không có, dùng ID từ widget.device truyền vào
                      final deviceId = providerId ?? widget.device['id'];
                      
                      final name = widget.device['name']?.toString().toLowerCase() ?? '';
                      final category = widget.device['category']?.toString().toLowerCase() ?? '';

                      debugPrint('🔘 UI Switch → ${val ? "ON" : "OFF"}');
                      debugPrint('🆔 deviceId sử dụng để gọi API = $deviceId');

                      // Logic kiểm tra xem có phải thiết bị điện/ổ cắm không
                      if (deviceId != null &&
                          (category.contains('electrical') ||
                              name.contains('outlet') ||
                              name.contains('power') ||
                              name.contains('socket'))) {
                        
                        try {
                          // GỌI API ĐIỀU KHIỂN
                          await OutletControlApi.setPower(
                            deviceId: deviceId, // Truyền ID từ Provider/Device Map
                            isOn: val,
                          );
                          debugPrint('✅ Đã gửi lệnh API thành công cho thiết bị $deviceId');
                        } catch (e) {
                          debugPrint('❌ Lỗi khi gọi API điều khiển: $e');
                        }
                      } else if (deviceId == null) {
                        debugPrint('⚠️ Không tìm thấy Device ID để điều khiển.');
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),
          const SizedBox(height: 16),

          // Dynamic Body
          Expanded(child: _buildControlBody()),
        ],
      ),
    );
  }

  Widget _buildControlBody() {
    final category = widget.device['category'] ?? '';
    final name = widget.device['name']?.toString().toLowerCase() ?? '';

    /// 1️⃣ Electrical / Outlet — ƯU TIÊN CAO NHẤT
    if (category == 'Electrical' ||
        name.contains('outlet') ||
        name.contains('socket') ||
        name.contains('power')) {
      return const OutletControl();
    }

    /// 2️⃣ Camera
    if (category == 'Camera' ||
        name.contains('camera') ||
        name.contains('cctv')) {
      return const SmartCameraControl();
    }

    /// 3️⃣ Speaker
    if (name.contains('speaker')) {
      return const SpeakerControl();
    }

    /// 4️⃣ AC
    if (name.contains('ac') || name.contains('conditioner')) {
      return const ACControl();
    }

    /// 5️⃣ Lighting — ĐỂ CUỐI
    if (category == 'Lighting' ||
        name.contains('lamp') ||
        name.contains('light')) {
      return const SmartLampControl();
    }

    /// 6️⃣ Fallback
    return Center(child: Text('No control UI for ${widget.device['name']}'));
  }
}