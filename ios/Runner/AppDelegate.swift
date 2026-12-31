import UIKit
import Flutter
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        print("🔥 INIATO APP DELEGATE STARTED")

        guard let apiKey = Bundle.main.object(
            forInfoDictionaryKey: "GMSApiKey"
        ) as? String,
        !apiKey.isEmpty,
        !apiKey.hasPrefix("$(") else {
            fatalError("❌ GOOGLE MAPS API KEY MISSING")
        }

        let success = GMSServices.provideAPIKey(apiKey)

        print("🗺️ GOOGLE MAPS API KEY ACCEPTED: \(success)")

        guard success else {
            fatalError("❌ GOOGLE MAPS INITIALIZATION FAILED")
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
