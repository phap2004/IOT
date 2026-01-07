import 'dart:async';
import 'package:doaniot/api/add_outlet_api.dart';
import 'package:doaniot/provider/device_provider.dart';
import 'package:flutter/material.dart';
import 'package:doaniot/core/theme/app_colors.dart';
import 'package:doaniot/features/device/presentation/pages/add_device_screen.dart';
import 'package:doaniot/core/data/home_data.dart';
import 'package:doaniot/features/device/presentation/pages/device_control_screen.dart';
import 'package:provider/provider.dart';

class ConnectDeviceScreen extends StatefulWidget {
  final DeviceItem device;

  const ConnectDeviceScreen({super.key, required this.device});

  @override
  State<ConnectDeviceScreen> createState() => _ConnectDeviceScreenState();
}

class _ConnectDeviceScreenState extends State<ConnectDeviceScreen> {
  int _connectionStep = 0; // 0: Initial, 1: Connecting, 2: Connected
  int _progress = 0;
  Timer? _timer;
  int? outletId;

  bool _apiCalled = false; // 🔒 chặn gọi API nhiều lần

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// 🔥 Hàm async xử lý sau khi connect xong
  // Tại ConnectDeviceScreen.dart
  Future<void> _handleConnected() async {
    if (widget.device.name == 'Power Outlet') {
      final id = await OutletApi.addOutlet(macAddress: '3C:DC:75:62:E9:B4');

      if (mounted && id != null) {
        // ✅ PHẢI GỌI DÒNG NÀY TRƯỚC
        context.read<DeviceProvider>().setOutletId(id);
        debugPrint('Đã lưu vào Provider: $id');
      }
    }
  }

  void _startConnection() {
    if (_connectionStep != 0) return;

    setState(() {
      _connectionStep = 1;
      _progress = 0;
    });

    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_progress < 100) {
        setState(() {
          _progress++;
        });
      } else {
        timer.cancel();

        if (!_apiCalled) {
          _apiCalled = true;

          setState(() {
            _connectionStep = 2;
          });

          // ✅ GỌI API QUA HÀM ASYNC RIÊNG
          _handleConnected();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _connectionStep == 2
          ? null
          : AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                ),
                onPressed: () => Navigator.pop(context),
              ),
              title: Text(
                'Add Device',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  fontSize: 20,
                ),
              ),
              centerTitle: true,
              actions: [
                IconButton(
                  icon: const Icon(
                    Icons.more_vert,
                    color: AppColors.textPrimary,
                  ),
                  onPressed: () {},
                ),
              ],
            ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          children: [
            const SizedBox(height: 20),

            /// ================= CONNECTED =================
            if (_connectionStep == 2) ...[
              const Spacer(flex: 10),
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 24),
              const Text(
                'Connected!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You have connected to ${widget.device.name}.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(flex: 1),
            ]
            /// ================= CONNECTING =================
            else ...[
              const Text(
                'Connect to device',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildInstructionChip(
                    Icons.wifi,
                    "Turn on your Wifi & Bluetooth to connect",
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                    ),
                    padding: const EdgeInsets.all(4),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.device.name,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],

            const Spacer(flex: 3),

            /// ================= IMAGE + PROGRESS =================
            Stack(
              alignment: Alignment.center,
              children: [
                if (_connectionStep == 1)
                  SizedBox(
                    width: 250,
                    height: 250,
                    child: CircularProgressIndicator(
                      value: _progress / 100,
                      strokeWidth: 8,
                      color: AppColors.primary,
                      backgroundColor: AppColors.lightGrey,
                    ),
                  ),
                SizedBox(width: 250, height: 250, child: widget.device.img),
              ],
            ),

            const Spacer(flex: 3),

            if (_connectionStep == 1) ...[
              const Text(
                'Connecting...',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              Text(
                '$_progress%',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],

            const Spacer(flex: 8),

            /// ================= BUTTONS =================
            if (_connectionStep == 0)
              SizedBox(
                width: 200,
                child: ElevatedButton(
                  onPressed: _startConnection,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text('Connect', style: TextStyle(fontSize: 16)),
                ),
              ),

            if (_connectionStep == 2)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final deviceMap = {
                          'name': widget.device.name,
                          'icon': widget.device.iconPath,
                          'category': widget.device.category,
                          'type': widget.device.type,
                          'isOn': true,
                        };

                        HomeData().addDevice(deviceMap);
                        Navigator.popUntil(context, (r) => r.isFirst);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: AppColors.primary,
                        elevation: 0,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        'Go to Homepage',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final deviceMap = {
                          'name': widget.device.name,
                          'icon': widget.device.iconPath,
                          'category': widget.device.category,
                          'type': widget.device.type,
                          'isOn': true,
                        };

                        HomeData().addDevice(deviceMap);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                DeviceControlScreen(device: deviceMap),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        'Control Device',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 12),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.bluetooth, color: Colors.white, size: 12),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
