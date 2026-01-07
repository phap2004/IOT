import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    let controller = window?.rootViewController as! FlutterViewController

    let channel = FlutterMethodChannel(
        name: "esp_ble_prov",
        binaryMessenger: controller.binaryMessenger
    )

    channel.setMethodCallHandler { call, result in
        if call.method == "scanWifi" {
            let args = call.arguments as! [String: String]
            EspBleProvision.shared.scanWifi(
                deviceName: args["deviceName"]!,
                result: result
            )
        } else {
            result(FlutterMethodNotImplemented)
        }
    }

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
