import Foundation
import Flutter
import ESPProvision

class EspBleProvision: NSObject {

    static let shared = EspBleProvision()
    private var device: ESPDevice?

    // Helper để trả kết quả về Flutter trên Main Thread
    private func sendResult(_ result: @escaping FlutterResult, _ value: Any) {
        DispatchQueue.main.async {
            result(value)
        }
    }

    // ==================================
    // SCAN WIFI (ESP SCAN QUA BLE)
    // ==================================
    func scanWifi(
        deviceName: String,
        result: @escaping FlutterResult
    ) {
        print("🔵 START BLE SEARCH")

        ESPProvisionManager.shared.searchESPDevices(
            devicePrefix: "PROV_",
            transport: .ble
        ) { [weak self] devices, error in
            guard let self = self else { return }

            if let error = error {
                self.sendResult(result, FlutterError(
                    code: "BLE_SCAN_FAIL",
                    message: error.localizedDescription,
                    details: nil
                ))
                return
            }

            guard let esp = devices?.first(where: { $0.name == deviceName }) else {
                self.sendResult(result, FlutterError(
                    code: "ESP_NOT_FOUND",
                    message: "ESP device not found",
                    details: nil
                ))
                return
            }

            self.device?.disconnect()

            self.device = ESPDevice(
                name: esp.name,
                security: .secure,
                transport: .ble,
                proofOfPossession: ""
            )

            guard let device = self.device else {
                self.sendResult(result, FlutterError(code: "INIT_FAIL", message: "ESPDevice init failed", details: nil))
                return
            }

            // 3️⃣ Kết nối BLE
            device.connect { [weak self] status in
                guard let self = self else { return }
                
                switch status {
                case .connected:
                    print("🟢 BLE CONNECTED")
                    
                    // 4️⃣ Scan Wi-Fi - Lưu ý: scanError là kiểu ESPWiFiScanError?
                    device.scanWifiList { [weak self] wifiList, scanError in
                        guard let self = self else { return }
                        
                        // Nếu scanError là nil, nghĩa là thành công
                        if scanError == nil {
                            let ssids = wifiList?.compactMap { $0.ssid } ?? []
                            print("📡 Found \(ssids.count) SSIDs")
                            self.sendResult(result, ssids)
                        } else {
                            // Nếu có lỗi, trả về mã lỗi
                            let errorMessage = String(describing: scanError!)
                            self.sendResult(result, FlutterError(
                                code: "WIFI_SCAN_FAIL",
                                message: "Scan failed: \(errorMessage)",
                                details: nil
                            ))
                        }
                    }
                    
                default:
                    self.sendResult(result, FlutterError(
                        code: "BLE_CONNECT_FAIL",
                        message: "Connection failed with status: \(status)",
                        details: nil
                    ))
                }
            }
        }
    }

    // ===============================
    // PROVISION WIFI
    // ===============================
    func provision(
        ssid: String,
        password: String,
        result: @escaping FlutterResult
    ) {
        guard let device = self.device else {
            sendResult(result, FlutterError(code: "NO_DEVICE", message: "Device not connected", details: nil))
            return
        }

        device.provision(
            ssid: ssid,
            passPhrase: password
        ) { [weak self] status in
            guard let self = self else { return }
            
            switch status {
            case .success:
                self.sendResult(result, true)
            case .failure(let error):
                self.sendResult(result, FlutterError(
                    code: "PROVISION_FAIL",
                    message: error.localizedDescription,
                    details: nil
                ))
            default:
                self.sendResult(result, FlutterError(
                    code: "PROVISION_UNKNOWN",
                    message: "Status: \(status)",
                    details: nil
                ))
            }
        }
    }
}
