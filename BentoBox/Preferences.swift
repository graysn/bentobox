import Foundation

class Preferences {

    static let shared = Preferences()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let gapSize = "BentoBox_GapSize"
        static let launchAtLogin = "BentoBox_LaunchAtLogin"
        static let hasCompletedOnboarding = "BentoBox_HasCompletedOnboarding"
    }

    private init() {
        // Register defaults
        defaults.register(defaults: [
            Keys.gapSize: 16,
            Keys.launchAtLogin: false,
            Keys.hasCompletedOnboarding: false,
        ])
    }

    /// Gap size in pixels between windows. Default: 16.
    var gapSize: Int {
        get { defaults.integer(forKey: Keys.gapSize) }
        set { defaults.set(newValue, forKey: Keys.gapSize) }
    }

    /// Whether the app should launch at login. Default: false.
    var launchAtLogin: Bool {
        get { defaults.bool(forKey: Keys.launchAtLogin) }
        set { defaults.set(newValue, forKey: Keys.launchAtLogin) }
    }

    /// Whether the user has completed the welcome/onboarding flow. Default: false.
    var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Keys.hasCompletedOnboarding) }
        set { defaults.set(newValue, forKey: Keys.hasCompletedOnboarding) }
    }

    // MARK: - Selected Layout per Window Count

    /// Get the user's preferred layout template name for a given window count.
    func selectedLayoutName(forWindowCount count: Int) -> String? {
        return defaults.string(forKey: "BentoBox_Layout_\(count)")
    }

    /// Save the user's preferred layout template name for a given window count.
    func setSelectedLayout(_ name: String, forWindowCount count: Int) {
        defaults.set(name, forKey: "BentoBox_Layout_\(count)")
    }
}
