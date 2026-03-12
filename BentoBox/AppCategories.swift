import Foundation

/// App size category for smart layout sizing.
enum AppCategory: Int {
    case large = 2   // Browsers, editors, document apps — get more space
    case small = 1   // Chat, music, utilities — get less space
}

struct AppCategories {

    /// Bundle ID prefixes for apps that should get larger cells.
    private static let largeBundlePrefixes: [String] = [
        // Browsers
        "com.apple.Safari",
        "com.google.Chrome",
        "org.mozilla.firefox",
        "company.thebrowser.Browser",  // Arc
        "com.brave.Browser",
        "com.microsoft.edgemac",
        "com.operasoftware.Opera",

        // IDEs and editors
        "com.apple.dt.Xcode",
        "com.microsoft.VSCode",
        "com.sublimetext",
        "com.jetbrains",               // All JetBrains IDEs
        "com.googlecode.iterm2",
        "com.github.atom",
        "abnerworks.Typora",

        // Email clients
        "com.apple.mail",
        "com.microsoft.Outlook",
        "com.readdle.smartemail",       // Spark
        "com.superhuman.electron",

        // Document / productivity apps
        "com.apple.iWork.Pages",
        "com.apple.iWork.Numbers",
        "com.apple.iWork.Keynote",
        "com.microsoft.Word",
        "com.microsoft.Excel",
        "com.microsoft.Powerpoint",
        "com.google.drivefs",
        "com.notion.id",
        "md.obsidian",
        "com.figma.Desktop",
        "com.adobe.Photoshop",
        "com.adobe.illustrator",

        // Terminal (often used for development)
        "com.apple.Terminal",
        "com.googlecode.iterm2",

        // Apps with large minimum window sizes
        "com.apple.systempreferences",  // System Settings
        "com.apple.SystemPreferences",
        "com.apple.finder",
    ]

    /// Bundle ID prefixes for apps that should get smaller cells.
    private static let smallBundlePrefixes: [String] = [
        // Chat & messaging
        "com.apple.MobileSMS",          // Messages
        "com.tinyspeck.slackmacgap",    // Slack
        "com.hnc.Discord",
        "com.microsoft.teams",
        "com.facebook.archon",          // Messenger
        "ru.keepcoder.Telegram",
        "net.whatsapp.WhatsApp",
        "com.skype.skype",

        // Music & media
        "com.spotify.client",
        "com.apple.Music",
        "com.apple.podcasts",

        // Utilities
        "com.apple.calculator",
        "com.apple.Notes",
        "com.apple.reminders",
        "com.apple.ActivityMonitor",
        "com.apple.Preview",
    ]

    /// Classify an app by its bundle identifier.
    static func classify(bundleIdentifier: String?, appName: String) -> AppCategory {
        guard let bundleID = bundleIdentifier else {
            return .small // Unknown apps default to small
        }

        // Check large prefixes
        for prefix in largeBundlePrefixes {
            if bundleID.hasPrefix(prefix) {
                return .large
            }
        }

        // Check small prefixes
        for prefix in smallBundlePrefixes {
            if bundleID.hasPrefix(prefix) {
                return .small
            }
        }

        // Default: unknown apps get small
        return .small
    }
}
