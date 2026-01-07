import 'package:flutter/material.dart';

class DeviceProvider extends ChangeNotifier {
  int? _outletId;

  int? get outletId => _outletId;

  // Hàm để cập nhật ID từ API
  void setOutletId(int? id) {
    _outletId = id;
    notifyListeners(); // Thông báo cho các màn hình đang nghe
  }
}