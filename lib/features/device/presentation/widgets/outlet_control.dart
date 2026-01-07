import 'package:doaniot/provider/device_provider.dart';
import 'package:doaniot/socket/services/power_socket_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class OutletControl extends StatefulWidget {
  const OutletControl({super.key});

  @override
  State<OutletControl> createState() => _OutletControlState();
}

class _OutletControlState extends State<OutletControl> {
  // ================= SOCKET STATE =================
  final List<Map<String, dynamic>> sockets = [
    {"name": "Socket 1", "desc": "350W", "on": false},
    {"name": "Socket 2", "desc": "OFF", "on": false},
    {"name": "Socket 3", "desc": "800W", "on": false},
    {"name": "Socket 4", "desc": "OFF", "on": false},
  ];

  // ================= REALTIME POWER =================
  final PowerSocketService _socketService = PowerSocketService();
  double currentPower = 0.0;
  bool _isServiceInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // Lấy ID từ Provider
    final outletId = context.watch<DeviceProvider>().outletId;

    // Khởi tạo kết nối nếu có ID và chưa connect trước đó
    if (outletId != null && !_isServiceInitialized) {
      debugPrint('🔌 Connecting WebSocket for Device ID: $outletId');
      
      _socketService.connect(
        deviceId: outletId,
        onData: (power) {
          if (!mounted) return;
          setState(() {
            currentPower = power;
          });
        },
      );
      _isServiceInitialized = true;
    }
  }

  @override
  void dispose() {
    _socketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outletId = context.watch<DeviceProvider>().outletId;

    if (outletId == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.blueAccent),
            SizedBox(height: 16),
            Text("Fetching device ID..."),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          _buildPowerDisplay(outletId),
          const SizedBox(height: 40),
          _buildSocketGrid(),
        ],
      ),
    );
  }

  Widget _buildPowerDisplay(int id) {
    return Column(
      children: [
        Text(
          currentPower.toStringAsFixed(1), // Hiển thị 1 chữ số thập phân cho chính xác
          style: const TextStyle(
            fontSize: 64,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Text(
          "WATT",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blueAccent,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Real-time Usage (ID: $id)",
          style: const TextStyle(color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildSocketGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sockets.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.1,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
      ),
      itemBuilder: (_, index) {
        final socket = sockets[index];
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.power, size: 18, color: Colors.blueAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      socket['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    Text(
                      socket['on'] ? socket['desc'] : 'OFF',
                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.7,
                child: Switch(
                  value: socket['on'],
                  activeColor: Colors.blueAccent,
                  onChanged: (v) {
                    setState(() {
                      socket['on'] = v;
                    });
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}