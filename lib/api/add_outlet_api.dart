import 'dart:convert';
import 'package:http/http.dart' as http;

class OutletApi {
  static const String _baseUrl =
      'https://smartplug-5zqr.onrender.com/api/devices';

  /// Add outlet device
  /// Returns deviceId from backend
  static Future<int?> addOutlet({
    required String macAddress,
  }) async {
    final uri = Uri.parse(_baseUrl);

    final body = {
      "macAddress": macAddress,
      "name": "Smart Power Outlet",
      "topic": "devices/$macAddress/control",
      "online": true,
    };

    try {
      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final Map<String, dynamic> data =
            jsonDecode(res.body) as Map<String, dynamic>;

        final int? deviceId = data['id'];

        if (deviceId != null) {
          print('✅ Outlet added with id = $deviceId');
          return deviceId;
        } else {
          print('❌ Response has no id field');
          print(res.body);
        }
      } else {
        print('❌ Add outlet failed: ${res.statusCode}');
        print(res.body);
      }
    } catch (e) {
      print('🔥 API error: $e');
    }

    return null;
  }
}
