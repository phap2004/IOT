import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class OutletControlApi {
  // Base URL mới theo đúng yêu cầu của bạn
  static const String _baseUrl = 'https://smartplug-5zqr.onrender.com/api/devices';

  static Future<void> setPower({
    required int deviceId,
    required bool isOn,
  }) async {
    // URL đúng: https://smartplug-5zqr.onrender.com/api/devices/12/control
    final uri = Uri.parse('$_baseUrl/$deviceId/control');
    
    // Gửi giá trị 1 cho ON, 0 cho OFF dưới dạng JSON
    final int statusValue = isOn ? 1 : 0;

    debugPrint('🚀 setPower → URL: $uri | Value: $statusValue');

    try {
      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        // Gửi số 1 hoặc 0 trực tiếp dưới dạng JSON
        body: jsonEncode(statusValue), 
      );

      debugPrint('📡 HTTP status: ${res.statusCode}');

      if (res.statusCode == 200 || res.statusCode == 201) {
        debugPrint('✅ Điều khiển thiết bị $deviceId thành công!');
      } else {
        debugPrint('❌ Thất bại: ${res.statusCode}');
        debugPrint('Phản hồi server: ${res.body}');
      }
    } catch (e) {
      debugPrint('🔥 Lỗi kết nối API: $e');
    }
  }
}