import UIKit
import Flutter
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        print("🔥 APP DELEGATE STARTED")

        if let apiKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
           !apiKey.isEmpty,
           !apiKey.hasPrefix("$(") {
            GMSServices.provideAPIKey(apiKey)
        }

        print("✅ GOOGLE MAPS INITIALIZED")

        GeneratedPluginRegistrant.register(with: self)

        print("✅ FLUTTER PLUGINS REGISTERED")

        return super.application(
            application,
            didFinishLaunchingWithOptions: launchOptions
        )
    }
}
