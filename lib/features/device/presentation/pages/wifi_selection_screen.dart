import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class WifiSelectionScreen extends StatefulWidget {
  final String deviceName;
  const WifiSelectionScreen({super.key, required this.deviceName});

  @override
  State<WifiSelectionScreen> createState() => _WifiSelectionScreenState();
}

class _WifiSelectionScreenState extends State<WifiSelectionScreen> {
  static const _channel = MethodChannel('esp_ble_prov');

  bool loading = true;
  List<String> wifiList = [];
  String? error;

  @override
  void initState() {
    super.initState();
    _scanWifi();
  }

  /// 🔥 GỌI SWIFT LẤY LIST WIFI TỪ ESP
  Future<void> _scanWifi() async {
    try {
      final List<dynamic> result = await _channel.invokeMethod(
        "scanWifi",
        {"deviceName": widget.deviceName},
      );

      setState(() {
        wifiList = result.cast<String>();
        loading = false;
      });
    } catch (e) {
      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  /// 🔥 GỬI WIFI SAU KHI USER CHỌN
  Future<void> _provision(String ssid, String password) async {
    setState(() => loading = true);

    try {
      await _channel.invokeMethod("provisionWifi", {
        "deviceName": widget.deviceName,
        "ssid": ssid,
        "password": password,
      });

      setState(() {
        loading = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Provisioning thành công")),
        );
      });
    } catch (e) {
      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Chọn Wi-Fi")),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text("❌ $error"))
              : ListView.builder(
                  itemCount: wifiList.length,
                  itemBuilder: (_, i) {
                    final ssid = wifiList[i];
                    return ListTile(
                      leading: const Icon(Icons.wifi),
                      title: Text(ssid),
                      onTap: () => _showPasswordDialog(ssid),
                    );
                  },
                ),
    );
  }

  void _showPasswordDialog(String ssid) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Wi-Fi: $ssid"),
        content: TextField(
          controller: controller,
          obscureText: true,
          decoration: const InputDecoration(labelText: "Mật khẩu"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("HỦY"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _provision(ssid, controller.text);
            },
            child: const Text("KẾT NỐI"),
          ),
        ],
      ),
    );
  }
}
