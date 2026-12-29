import SwiftUI

struct DisplayModePreview: View {
    let showInDock: Bool
    let selected: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false

    private static let finder = NSWorkspace.shared.icon(forFile: "/System/Library/CoreServices/Finder.app")
    private static let safari = NSWorkspace.shared.icon(
        forFile: URL(fileURLWithPath: "/Applications/Safari.app").resolvingSymlinksInPath().path
    )
    private static let glove = AppResources.menuBarIcon

    private func gloveIcon(_ image: NSImage, size: CGFloat) -> some View {
        Image(nsImage: image).resizable().frame(width: size, height: size)
            .keyframeAnimator(initialValue: CGFloat.zero, trigger: selected && !reduceMotion) { icon, lift in
                icon.scaleEffect(1 + lift * 0.1).offset(y: -2 * lift)
            } keyframes: { _ in
                CubicKeyframe(selected && !reduceMotion ? 1 : 0, duration: 0.14)
                CubicKeyframe(0, duration: 0.2)
            }
    }

    var body: some View {
        Group {
            if showInDock {
                HStack(spacing: 2) {
                    Image(nsImage: Self.finder).resizable().frame(width: 26, height: 26)
                    if let app = NSApp.applicationIconImage { gloveIcon(app, size: 29) }
                    Image(nsImage: Self.safari).resizable().frame(width: 26, height: 26)
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 4)
                .overlay(alignment: .bottom) { Circle().frame(width: 2.5).padding(.bottom, 1.5) }
            } else {
                HStack(spacing: 7) {
                    if let glove = Self.glove { gloveIcon(glove, size: 14) }
                    Image(systemName: "wifi")
                    Image(systemName: "switch.2")
                    Text(verbatim: "9:41").font(.system(size: 8, weight: .semibold))
                }
                .font(.system(size: 9, weight: .bold))
                .padding(.horizontal, 7)
                .frame(height: 23)
            }
        }
        .foregroundStyle(Color(red: 0.18, green: 0.1, blue: 0.13))
        .background(.white.opacity(0.63), in: RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
        .offset(y: hovering && !reduceMotion ? 1 : 2)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: hovering)
        .frame(width: 121, height: 46)
        .background {
            LinearGradient(colors: [Color(red: 1, green: 0.81, blue: 0.6),
                                    Color(red: 1, green: 0.58, blue: 0.39),
                                    Color(red: 0.85, green: 0.42, blue: 0.52)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .overlay {
                    Ellipse().fill(.white.opacity(0.28)).frame(width: 104, height: 54)
                        .rotationEffect(.degrees(-28)).offset(x: 42, y: -13)
                    Ellipse().fill(Color(red: 0.71, green: 0.29, blue: 0.49).opacity(0.65))
                        .frame(width: 170, height: 63).rotationEffect(.degrees(-11)).offset(x: 10, y: 36)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .onHover { hovering = $0 }
        .accessibilityHidden(true)
    }
}
