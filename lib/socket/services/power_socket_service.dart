import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';

class PowerSocketService {
  StompClient? _client;

  void connect({
    required int deviceId,
    required Function(double power) onData,
  }) {
    _client = StompClient(
      config: StompConfig(
        // Thêm /websocket vào cuối URL để khớp với cấu hình SockJS của Spring Boot
        url: 'wss://smartplug-5zqr.onrender.com/ws/websocket', 
        onConnect: (frame) {
          debugPrint('✅ WS connected to Render');

          _client!.subscribe(
            destination: '/topic/telemetry/$deviceId',
            callback: (frame) {
              if (frame.body == null) return;

              try {
                // 1. Giải mã lớp vỏ bên ngoài
                final Map<String, dynamic> outerJson = jsonDecode(frame.body!);
                
                // 2. Giải mã lớp chuỗi payload lồng bên trong
                final String payloadString = outerJson['payload'];
                final Map<String, dynamic> payloadJson = jsonDecode(payloadString);
                
                // 3. Lấy giá trị P (Power) từ payload
                final double power = (payloadJson['P'] as num).toDouble();
                
                onData(power);
              } catch (e) {
                debugPrint('❌ Error parsing WS data: $e');
              }
            },
          );
        },
        onWebSocketError: (error) {
          debugPrint('❌ WS error: $error');
        },
        // Thêm heart-beat để duy trì kết nối trên Render
        stompConnectHeaders: {'heart-beat': '10000,10000'},
        webSocketConnectHeaders: {'heart-beat': '10000,10000'},
      ),
    );

    _client!.activate();
  }

  void disconnect() {
    _client?.deactivate();
  }
}