import Cocoa

public enum AppResources {
    static var menuBarIcon: NSImage? {
        // アプリ本体に入れた画像を先に使う。Bundle.module はビルドした場所を参照し、そこが消えると落ちることがある。
        guard let url = Bundle.main.url(forResource: "MenuBarIcon", withExtension: "svg")
            ?? Bundle.module.url(forResource: "MenuBarIcon", withExtension: "svg"),
              let icon = NSImage(contentsOf: url) else { return nil }
        icon.isTemplate = true
        return icon
    }

    public static var appIcon: NSImage? {
        // AppKitのSVG描画ではぼかしが消えるため、アプリではFinderと同じ画像を使う。
        guard let url = Bundle.main.url(forResource: "YubiGo", withExtension: "icns")
            ?? Bundle.module.url(forResource: "AppIcon", withExtension: "svg") else { return nil }
        return NSImage(contentsOf: url)
    }
}
