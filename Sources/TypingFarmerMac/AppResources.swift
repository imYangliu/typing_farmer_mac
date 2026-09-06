import Foundation

enum AppResources {
    private static let resourceBundleName = "TypingFarmerMac_TypingFarmerMac"

    static let bundle: Bundle = {
        // A packaged macOS app keeps SwiftPM resources in Contents/Resources.
        // Fall back to Bundle.module for `swift run` and snapshot development.
        if let resourcesURL = Bundle.main.resourceURL,
           let packagedBundle = Bundle(
               url: resourcesURL
                   .appendingPathComponent(resourceBundleName)
                   .appendingPathExtension("bundle")
           )
        {
            return packagedBundle
        }

        return Bundle.module
    }()
}
