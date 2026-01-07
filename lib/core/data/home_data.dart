import 'package:flutter/foundation.dart';

class HomeData extends ChangeNotifier {
  static final HomeData _instance = HomeData._internal();

  factory HomeData() {
    return _instance;
  }

  HomeData._internal();

  // Rooms selected by the user
  final List<String> rooms = ["All Rooms"];

  // Connected devices
  final List<Map<String, dynamic>> devices = [];

  void addRoom(String room) {
    if (!rooms.contains(room)) {
      rooms.add(room);
      notifyListeners();
    }
  }

  void addDevice(Map<String, dynamic> device) {
    // Check for duplicates based on name or unique ID logic if needed
    // For now, allow multiples or check name
    bool exists = devices.any((d) => d['name'] == device['name']);
    if (!exists) {
      devices.add(device);
      notifyListeners();
    }
  }

  int getDeviceCountByCategory(String category) {
    return devices.where((d) => d['category'] == category).length;
  }
}
