import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct GestureAppChoice: Equatable {
    let name: String
    let bundle: String
    let count: Int
}

enum GestureRuleEditor {
    static func action(
        _ current: GestureAction,
        shortcut: [ShortcutKey]
    ) -> GestureAction {
        guard !shortcut.isEmpty else { return current }
        if case .targetedShortcut(_, let target, let activate) = current {
            return .targetedShortcut(shortcut, target: target, activate: activate)
        }
        return .keyboardShortcut(shortcut)
    }

    static func updated(
        _ rule: GestureRule,
        appName: String,
        bundleID: String,
        gesture: GestureKind,
        shortcut: [ShortcutKey],
        requiredModifiers: Set<ModifierKey>
    ) -> GestureRule {
        let touchDevice = touchDevice(for: gesture) ?? (rule.gesture == gesture ? rule.touchDevice : nil)
        return GestureRule(
            id: rule.id,
            appName: appName,
            appBundleID: bundleID,
            gesture: gesture,
            action: action(rule.action, shortcut: shortcut),
            configuration: rule.gesture == gesture ? rule.configuration : nil,
            requiredModifiers: requiredModifiers,
            touchDevice: touchDevice,
            isEnabled: rule.isEnabled)
    }

    static func touchDevice(for gesture: GestureKind) -> TouchDeviceKind? {
        switch gesture {
        case .trackpadScrollUp, .trackpadScrollDown: .trackpad
        case .magicMouseScrollUp, .magicMouseScrollDown: .magicMouse
        default: nil
        }
    }

    static func requiresModifier(for gesture: GestureKind, modifiers: Set<ModifierKey>) -> Bool {
        touchDevice(for: gesture) != nil && modifiers.isEmpty
    }

    static func isDuplicate(
        in profile: GestureProfile,
        _ candidate: GestureRule,
        excluding id: UUID?
    ) -> Bool {
        profile.rules.contains {
            $0.id != id && $0.conflictsWithInput(of: candidate)
        }
    }

    static func withGlobalChoice(_ choices: [GestureAppChoice], title: String) -> [GestureAppChoice] {
        choices.contains { $0.bundle == "BT.G" }
            ? choices
            : choices + [GestureAppChoice(name: title, bundle: "BT.G", count: 0)]
    }
}

private let surface = Color(nsColor: .windowBackgroundColor)
private let textPrimary = Color.primary
private let textSecondary = textPrimary.opacity(0.82)
private let textTertiary = textPrimary.opacity(0.72)
private let dividerColor = textPrimary.opacity(0.16)
private let iconOrange = Color(red: 0xF0/255, green: 0x5D/255, blue: 0x32/255)
private let controlTint = Color(red: 0xB5/255, green: 0x41/255, blue: 0x13/255)

private let accentText = Color(nsColor: NSColor(name: nil) { appearance in
    appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .systemOrange : NSColor(controlTint)
})

private struct TabButtonStyle: ButtonStyle {
    let selected: Bool
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(hovering ? accentText : (selected ? textPrimary : textSecondary))
            .onHover { hovering = $0 }
    }
}

/// 高さをアニメーションの1コマごとに伝え、ポップオーバーの大きさを画面の動きにそろえる。
private struct AnimatedHeight: ViewModifier, @preconcurrency Animatable {
    var height: CGFloat
    let onChange: (CGFloat) -> Void

    var animatableData: CGFloat {
        get { height }
        set { height = newValue }
    }

    func body(content: Content) -> some View {
        content.onChange(of: height, initial: true) { onChange(height) }
    }
}

struct PopoverView: View {
    @Bindable var state: AppState
    var onSync: () -> Void
    var runPanel: (NSOpenPanel) -> NSApplication.ModalResponse = { $0.runModal() }
    var onResize: (CGSize) -> Void = { _ in }

    @State private var tab = PopoverTab.gestures
    @State private var selectedBundle = "com.google.Chrome"
    @State private var composing = false
    @State private var appsPopupOpen = false
    @State private var draftAppName = "Google Chrome"
    @State private var draftBundle = "com.google.Chrome"
    @State private var draftGesture = GestureKind.tipTapRight
    @State private var draftShortcut: [ShortcutKey] = [.command, .keyT]
    @State private var draftAction: GestureAction = .keyboardShortcut([.command, .keyT])
    @State private var draftRequiredModifiers: Set<ModifierKey> = []
    @State private var duplicateRule = false
    @State private var recording = false
    @State private var editingRuleID: UUID?
    @State private var menuRuleID: UUID?
    @State private var gestureMenuTrigger = false
    @State private var launchAtLogin = LoginItemService.isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var tabNamespace
    @Namespace private var languageNamespace

    private var slide: Animation? { reduceMotion ? nil : .timingCurve(0.32, 0, 0.16, 1, duration: 0.28) }
    private var fade: Animation? { reduceMotion ? nil : .easeOut(duration: 0.18) }
    private var strings: AppStrings { AppStrings(language: state.language) }
    private static let popoverSize = CGSize(width: 520, height: 260)
    private static let tabHeight: CGFloat = 42
    private static let horizontalPadding: CGFloat = 28
    private static let gestureTopPadding: CGFloat = 14
    private static let gestureToolbarHeight: CGFloat = 34
    private static let gestureContentWidth = popoverSize.width - horizontalPadding * 2
    private static let ruleRowHeight: CGFloat = 38
    private static let maxVisibleRules = 10
    private static let ruleListBottomMargin: CGFloat = 12

    /// ルールの一覧だけ行数に合わせて伸ばす。上限を超えたら次の行を半分見せ、続きがあることを示す。
    private var popoverHeight: CGFloat {
        guard tab == .gestures, !composing else { return Self.popoverSize.height }
        let count = currentRules.count
        let list = count > Self.maxVisibleRules
            ? (CGFloat(Self.maxVisibleRules) + 0.5) * Self.ruleRowHeight
            : CGFloat(count) * Self.ruleRowHeight + Self.ruleListBottomMargin
        return max(Self.popoverSize.height,
                   Self.tabHeight + Self.gestureTopPadding + Self.gestureToolbarHeight + list)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            tabs
            ZStack(alignment: .topLeading) {
                if tab == .settings {
                    settingsPage.transition(.move(edge: .trailing))
                } else {
                    ZStack(alignment: .topLeading) {
                        if tab == .gestures {
                            gesturesPage.transition(.move(edge: .leading))
                        } else {
                            speedPage.transition(.move(edge: .trailing))
                        }
                    }
                    .transition(.move(edge: .leading))
                }
            }
            .frame(width: Self.popoverSize.width, height: popoverHeight - Self.tabHeight, alignment: .topLeading)
            .clipped()
        }
        .frame(width: Self.popoverSize.width, height: popoverHeight, alignment: .topLeading)
        .onAppear {
            if !apps.contains(where: { $0.bundle == selectedBundle }), let first = apps.first {
                selectedBundle = first.bundle
            }
            syncDraftApp()
            launchAtLogin = LoginItemService.isEnabled
        }
        .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
        .animation(slide) {
            $0.modifier(AnimatedHeight(height: popoverHeight) { height in
                onResize(CGSize(width: Self.popoverSize.width, height: height.rounded()))
            })
        }
        .onDisappear {
            cancelRecording()
        }
        .onReceive(NotificationCenter.default.publisher(for: .metalPopoverDidClose)) { _ in
            cancelRecording()
        }
        .onReceive(NotificationCenter.default.publisher(for: .metalPopoverTabSwipe)) { event in
            guard !appsPopupOpen, !recording, let direction = event.object as? TabSwipe.Direction,
                  let next = tab.neighbor(direction) else { return }
            selectTab(next)
        }
    }

    private var tabs: some View {
        HStack(spacing: 2) {
            tabButton(strings.gesturesTab, .gestures)
            tabButton(strings.speedTab, .speed)
            Spacer()
            tabButton(strings.settings, .settings).help(strings.settings)
        }
        .padding(.horizontal, Self.horizontalPadding)
        .frame(width: Self.popoverSize.width, height: Self.tabHeight, alignment: .bottomLeading)
        .background(alignment: .bottom) { Rectangle().fill(dividerColor).frame(height: 1) }
    }

    private func selectTab(_ value: PopoverTab) {
        cancelRecording()
        if value == .settings {
            composing = false
            appsPopupOpen = false
            gestureMenuTrigger = false
            menuRuleID = nil
        }
        withAnimation(slide) {
            tab = value
        }
    }

    private func tabButton(_ title: String, _ value: PopoverTab) -> some View {
        Button {
            selectTab(value)
        } label: {
            Group {
                if value == .settings {
                    Image(systemName: "gearshape")
                        .font(.system(size: 12, weight: .semibold))
                        .offset(y: -2)
                } else {
                    Text(title).font(.system(size: 12, weight: .semibold, design: .rounded))
                }
            }
            .frame(width: value == .settings ? 30 : 96, height: 30)
            .overlay(alignment: .bottom) {
                if tab == value {
                    Rectangle().fill(iconOrange).frame(height: 2)
                        .matchedGeometryEffect(id: "selection", in: tabNamespace)
                        .transition(.identity)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(TabButtonStyle(selected: tab == value))
        .focusable(false)
        .accessibilityLabel(title)
        .accessibilityAddTraits(tab == value ? .isSelected : [])
    }

    private var speedPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            cursorSpeedSection
            scrollSpeedSection
        }
    }

    private var cursorSpeedSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel(strings.cursorSpeed).padding(.top, 18)
            HStack(spacing: 0) {
                speedValue(state.cursorSpeed)
                SpeedSlider(
                    value: $state.cursorSpeed,
                    range: AppState.minSpeed...AppState.maxCursorSpeed,
                    step: 0.01,
                    tint: iconOrange,
                    trackColor: dividerColor
                )
                .onChange(of: state.cursorSpeed) { onSync() }
            }
            HStack {
                Spacer().frame(width: 102)
                Text(String(format: "%.2f", AppState.minSpeed)).font(.system(size: 9, design: .rounded)).foregroundStyle(textTertiary)
                Spacer()
                Text(String(format: "%.2f", AppState.maxCursorSpeed)).font(.system(size: 9, design: .rounded)).foregroundStyle(textTertiary)
            }
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 12)
    }

    private var scrollSpeedSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel(strings.scrollSpeed).padding(.top, 12)
            scrollRow(icon: "arrow.up.arrow.down", value: $state.scrollSpeedV)
            scrollRow(icon: "arrow.left.arrow.right", value: $state.scrollSpeedH)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 16)
    }

    private func scrollRow(icon: String, value: Binding<Double>) -> some View {
        HStack(spacing: 0) {
            Image(systemName: icon).font(.system(size: 12)).foregroundStyle(textTertiary).frame(width: 20).padding(.trailing, 4)
            speedValue(value.wrappedValue, size: 16)
            SpeedSlider(
                value: value,
                range: AppState.minSpeed...AppState.maxScrollSpeed,
                tint: iconOrange,
                trackColor: dividerColor
            )
            .onChange(of: value.wrappedValue) { onSync() }
        }
    }

    var settingsPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            settingsRow(strings.language) { languageToggle }
            Rectangle().fill(dividerColor).frame(height: 1)
            settingsRow(strings.launchAtLogin) { settingsToggle(strings.launchAtLogin, isOn: launchAtLoginBinding) }
            Rectangle().fill(dividerColor).frame(height: 1)
            settingsRow(strings.showGestures) {
                settingsToggle(strings.showGestures, isOn: showGesturesBinding)
                glowColorPicker
            }
            Rectangle().fill(dividerColor).frame(height: 1)
            settingsRow(strings.displayMode, height: 84) {
                HStack(spacing: 10) {
                    displayOption(showInDock: true)
                    displayOption(showInDock: false)
                }
            }
            Rectangle().fill(dividerColor).frame(height: 1)
            settingsRow(strings.bttSettings) {
                HStack(spacing: 8) {
                    smallButton(strings.importFromBTT, primary: true) { reviewBTTImport() }
                    smallButton(strings.importFromFile) { importBTTPreset() }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.top, 1)
    }

    private func settingsToggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn)
            .toggleStyle(.switch)
            .tint(controlTint)
            .labelsHidden()
            .controlSize(.mini)
    }

    private var glowColorPicker: some View {
        HStack(spacing: 0) {
            ForEach(FingerGlowColor.allCases, id: \.self) { color in
                let selected = state.gestureColor == color
                Button {
                    state.gestureColor = color
                    FingerGlow.shared.preview()
                } label: {
                    Circle()
                        .fill(Color(red: color.rgb.x, green: color.rgb.y, blue: color.rgb.z))
                        .frame(width: 13, height: 13)
                        .overlay { Circle().strokeBorder(textPrimary, lineWidth: 1.5).padding(-3.5).opacity(selected ? 1 : 0) }
                        .frame(width: 25, height: 25)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focusable(false)
                .help(strings.colorName(color))
                .accessibilityLabel(strings.colorName(color))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .disabled(!state.showGestures)
        .opacity(state.showGestures ? 1 : 0.3)
        .animation(fade, value: state.showGestures)
    }

    private func displayOption(showInDock: Bool) -> some View {
        let selected = state.showInDock == showInDock
        let card = RoundedRectangle(cornerRadius: 12)
        let title = strings.displayOption(showInDock: showInDock)
        return Button {
            guard !selected else { return }
            withAnimation(fade) { state.showInDock = showInDock }
        } label: {
            VStack(spacing: 0) {
                DisplayModePreview(showInDock: showInDock, selected: selected)
                Text(title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(selected ? textPrimary : textSecondary)
                    .frame(height: 21)
            }
            .padding(EdgeInsets(top: 5, leading: 5, bottom: 1, trailing: 5))
            .background(selected ? iconOrange.opacity(0.06) : textPrimary.opacity(0.03), in: card)
            .overlay(card.strokeBorder(selected ? iconOrange : dividerColor, lineWidth: selected ? 1.6 : 1))
            .overlay(alignment: .topTrailing) {
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 16, height: 16)
                        .background(iconOrange, in: Circle())
                        .overlay(Circle().stroke(surface, lineWidth: 1.2))
                        .padding(3)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .contentShape(card)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityHint(strings.displayHint(showInDock: showInDock))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var languageToggle: some View {
        HStack(spacing: 0) {
            languageOption("日本語", active: strings.isJapanese, lang: .japanese)
            languageOption("English", active: !strings.isJapanese, lang: .english)
        }
        .padding(2)
        .background(Capsule().fill(dividerColor))
    }

    private func languageOption(_ title: String, active: Bool, lang: AppLanguage) -> some View {
        Button {
            guard state.language != lang else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) { state.language = lang }
        } label: {
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(active ? Color.white : textSecondary)
                .frame(width: 72, height: 22)
                .background {
                    if active {
                        Capsule()
                            .fill(controlTint)
                            .matchedGeometryEffect(id: "languagePill", in: languageNamespace)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin },
            set: {
                launchAtLogin = $0
                LoginItemService.setEnabled($0)
            }
        )
    }

    private var showGesturesBinding: Binding<Bool> {
        Binding(
            get: { state.showGestures },
            set: {
                state.showGestures = $0
                if $0 { FingerGlow.shared.preview() }
            }
        )
    }

    private func settingsRow<Content: View>(
        _ label: String, height: CGFloat = 31, @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 12) {
            sectionLabel(label).frame(width: 180, alignment: .leading)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: height)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(textSecondary)
            .kerning(0.5)
    }

    private func speedValue(_ value: Double, size: CGFloat = 30) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(String(format: "%.2f", value))
                .font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(textPrimary)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : .default, value: value)
            Text("x")
                .font(.system(size: size * 0.47, design: .rounded))
                .foregroundStyle(textSecondary)
        }
        .frame(width: size == 30 ? 102 : 62, alignment: .leading)
    }

    private var gesturesPage: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                gestureToolbar
                gestureMain
            }
            .padding(.horizontal, Self.horizontalPadding)
            .padding(.top, Self.gestureTopPadding)

            if appsPopupOpen {
                Color.black.opacity(0.001)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(fade) { appsPopupOpen = false }
                    }

                appsPopover
                    .padding(.leading, Self.horizontalPadding)
                    .padding(.top, Self.gestureTopPadding + Self.gestureToolbarHeight + 4)
                    .transition(.scale(scale: 0.96, anchor: .topLeading).combined(with: .opacity))
            }
        }
    }

    private var gestureMainHeight: CGFloat {
        popoverHeight - Self.tabHeight - Self.gestureTopPadding - Self.gestureToolbarHeight
    }

    @ViewBuilder private var gestureMain: some View {
        if composing {
            composer
                .frame(width: Self.gestureContentWidth, height: gestureMainHeight, alignment: .top)
        } else {
            ruleList
        }
    }

    private var appsPopover: some View {
        ScrollView(showsIndicators: false) {
            appChoices
                .padding(.vertical, Self.popupRowVerticalPadding)
        }
        .frame(width: appsPopoverWidth, height: appsPopoverHeight)
        .overlay(alignment: .bottom) {
            if appsPopoverIsScrollable {
                LinearGradient(
                    colors: [surface.opacity(0), surface],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 18)
                .allowsHitTesting(false)
            }
        }
        .popupChrome()
    }

    private var appsPopoverHeight: CGFloat {
        snapPopupHeight(itemCount: apps.count, maxHeight: appsPopoverMaxHeight)
    }

    private var appsPopoverMaxHeight: CGFloat {
        let popupTopOffset = Self.tabHeight + Self.gestureTopPadding + Self.gestureToolbarHeight + 4
        return popoverHeight - popupTopOffset - Self.popupBottomMargin
    }

    private var appsPopoverIsScrollable: Bool {
        rawPopupContentHeight(itemCount: apps.count) > appsPopoverHeight
    }

    private static let popupRowHeight: CGFloat = 32
    private static let popupRowVerticalPadding: CGFloat = 6
    private static let popupBottomMargin: CGFloat = 14
    private static let popupRowHorizontalPadding: CGFloat = 14
    private static let popupRowHStackSpacing: CGFloat = 10
    private static let popupRowMinSpacer: CGFloat = 12
    private static let popupMinWidth: CGFloat = 150
    private static let popupMaxWidth: CGFloat = 320
    private static let popupWidthFudge: CGFloat = 4

    private var appsPopoverWidth: CGFloat {
        let titleWidth = apps.map { Self.measureRoundedWidth($0.name, size: 12, weight: .medium) }.max() ?? 0
        let detailWidth = apps
            .filter { $0.bundle == "BT.G" }
            .map { _ in Self.measureRoundedWidth(strings.allApps, size: 11, weight: .medium) }
            .max() ?? 0
        let hasDetail = detailWidth > 0
        let chrome = Self.popupRowHorizontalPadding * 2
            + Self.popupRowHStackSpacing
            + Self.popupRowMinSpacer
            + (hasDetail ? Self.popupRowHStackSpacing : 0)
        let width = titleWidth + detailWidth + chrome + Self.popupWidthFudge
        return min(max(width, Self.popupMinWidth), Self.popupMaxWidth)
    }

    private static func measureRoundedWidth(_ text: String, size: CGFloat, weight: NSFont.Weight) -> CGFloat {
        let base = NSFont.systemFont(ofSize: size, weight: weight)
        let font: NSFont
        if let descriptor = base.fontDescriptor.withDesign(.rounded),
           let rounded = NSFont(descriptor: descriptor, size: size) {
            font = rounded
        } else {
            font = base
        }
        return (text as NSString).size(withAttributes: [.font: font]).width
    }

    private func rawPopupContentHeight(itemCount: Int) -> CGFloat {
        CGFloat(itemCount) * Self.popupRowHeight + Self.popupRowVerticalPadding * 2
    }

    private func snapPopupHeight(itemCount: Int, maxHeight: CGFloat) -> CGFloat {
        let padding = Self.popupRowVerticalPadding * 2
        let content = rawPopupContentHeight(itemCount: itemCount)
        let availableForRows = max(maxHeight - padding, Self.popupRowHeight)
        let maxRows = max(1, floor(availableForRows / Self.popupRowHeight))
        let snappedMax = maxRows * Self.popupRowHeight + padding
        return min(max(content, Self.popupRowHeight + padding), snappedMax)
    }

    private static let composerCardWidth: CGFloat = (gestureContentWidth - composerCardGap) / 2
    private static let composerCardGap: CGFloat = 40
    private static let composerCardHeight: CGFloat = 116

    private var gestureToolbar: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(fade) {
                    appsPopupOpen.toggle()
                    menuRuleID = nil
                }
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(composing ? draftAppName : currentAppName)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(textPrimary)
                        .lineLimit(1)
                    Text("⌄").foregroundStyle(textTertiary)
                }
            }
            .buttonStyle(.plain)
            .focusable(false)

            Spacer()
            smallButton(strings.addApp) { pickApp() }
            smallButton(strings.addRule, primary: true) {
                beginRule(appName: composing ? draftAppName : currentAppName, bundle: composing ? draftBundle : selectedBundle)
            }
        }
        .frame(height: 26)
        .padding(.bottom, 8)
    }

    private var composer: some View {
        VStack(spacing: 0) {
            composerStage
            if duplicateRule || requiresScrollModifier {
                Text(duplicateRule ? strings.duplicateRule : strings.scrollModifierHint)
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(accentText)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .frame(height: 12)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            composerActions
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var composerStage: some View {
        ZStack {
            HStack(spacing: Self.composerCardGap) {
                whenCard
                thenCard
            }
            composerConnector
        }
        .padding(.top, 8)
    }

    private var composerConnector: some View {
        Image(systemName: "arrow.right")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(accentText)
    }

    private var whenCard: some View {
        cardFrame {
            cardHeader(strings.gesture)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Spacer(minLength: 0)
                Text(strings.gestureName(draftGesture))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(textPrimary)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(textTertiary)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
        }
        .background(GestureMenuAnchor(trigger: $gestureMenuTrigger, selection: gestureBinding, strings: strings))
        .contentShape(Rectangle())
        .onTapGesture { gestureMenuTrigger = true }
    }

    private var thenCard: some View {
        cardFrame {
            cardHeader(strings.action)
            Spacer(minLength: 0)
            thenValueView
                .frame(maxWidth: .infinity, alignment: .center)
            Spacer(minLength: 0)
        }
        .background {
            if recording {
                ShortcutRecorderView(keys: shortcutBinding, onCancel: cancelRecording)
                    .frame(width: Self.composerCardWidth, height: Self.composerCardHeight)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { startRecording() }
    }

    @ViewBuilder private var thenValueView: some View {
        if recording {
            Text(draftShortcut.isEmpty ? strings.pressKeys : shortcutTitle)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(accentText)
                .lineLimit(1)
        } else {
            if case .targetedShortcut = draftAction {
                Text(GestureRuleEditor.action(draftAction, shortcut: draftShortcut).displayName)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            } else if draftShortcut.isEmpty {
                Text(draftAction.displayName)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(textPrimary)
                    .lineLimit(1)
            } else {
                HStack(spacing: 4) {
                    ForEach(Array(draftShortcut.enumerated()), id: \.offset) { _, key in
                        keycap(key.displayName)
                    }
                }
            }
        }
    }

    private func cardHeader(_ label: String) -> some View {
        Text(label)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(textSecondary)
            .kerning(0.5)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cardFrame<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(14)
        .frame(width: Self.composerCardWidth, height: Self.composerCardHeight, alignment: .topLeading)
        .background(accentText.opacity(0.04))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(iconOrange, lineWidth: 1))
    }

    private func keycap(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(textPrimary)
            .frame(minWidth: 32, minHeight: 32)
            .padding(.horizontal, 6)
            .background(surface)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(dividerColor, lineWidth: 1))
    }

    private var composerActions: some View {
        HStack(spacing: 8) {
            requiredModifierMenu
            Spacer()
            smallButton(strings.cancel) {
                withAnimation(fade) {
                    composing = false
                    recording = false
                }
            }
            smallButton(strings.save, primary: true) { saveRule() }
                .disabled(requiresScrollModifier)
        }
        .frame(height: 34)
    }

    private var requiresScrollModifier: Bool {
        GestureRuleEditor.requiresModifier(for: draftGesture, modifiers: draftRequiredModifiers)
    }

    private var requiredModifierMenu: some View {
        Menu {
            ForEach(ModifierKey.allCases, id: \.self) { modifier in
                Toggle(
                    isOn: Binding(
                        get: { draftRequiredModifiers.contains(modifier) },
                        set: {
                            duplicateRule = false
                            if $0 { draftRequiredModifiers.insert(modifier) } else { draftRequiredModifiers.remove(modifier) }
                        }
                    )
                ) {
                    Text(modifier.displayName)
                }
            }
        } label: {
            Text(
                draftRequiredModifiers.isEmpty
                    ? strings.requiredModifiers
                    : draftRequiredModifiers.map(\.displayName).sorted().joined()
            )
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundStyle(textSecondary)
        }
        .menuStyle(.borderlessButton)
    }

    private var appChoices: some View {
        VStack(spacing: 0) {
            ForEach(apps, id: \.bundle) { app in
                choiceRow(
                    app.name,
                    detail: app.bundle == "BT.G" ? strings.allApps : nil,
                    selected: app.bundle == selectedBundle
                ) {
                    selectedBundle = app.bundle
                    draftAppName = app.name
                    draftBundle = app.bundle
                    duplicateRule = false
                    withAnimation(fade) { appsPopupOpen = false }
                }
            }
        }
    }

    private var ruleList: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                ForEach(currentRules) { rule in
                    VStack(spacing: 0) {
                        HStack(spacing: 10) {
                            HStack(spacing: 5) {
                                if let device = rule.touchDevice {
                                    Image(systemName: deviceIcon(device))
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(textTertiary)
                                        .help(deviceName(device))
                                        .accessibilityLabel(deviceName(device))
                                }
                                Text(gestureTitle(rule))
                            }
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(textPrimary)
                            .lineLimit(1)
                            .frame(width: 214, alignment: .leading)
                        Text(rule.action.displayName).font(.system(size: 12, weight: .medium, design: .rounded)).foregroundStyle(textSecondary).lineLimit(1).frame(maxWidth: .infinity, alignment: .trailing)
                            Button("•••") {
                                appsPopupOpen = false
                                menuRuleID = rule.id
                            }
                            .buttonStyle(.plain)
                            .focusable(false)
                            .font(.system(size: 14))
                            .foregroundStyle(textTertiary)
                            .frame(width: 34, alignment: .trailing)
                            .background(
                                RuleMenuAnchor(
                                    triggerID: rule.id,
                                    trigger: $menuRuleID,
                                    editTitle: strings.edit,
                                    deleteTitle: strings.delete,
                                    onEdit: { editRule(rule) },
                                    onDelete: { deleteRule(rule) }
                                )
                            )
                        }
                        .frame(height: Self.ruleRowHeight - 1)
                        Divider().overlay(dividerColor)
                    }
                }
            }
            .frame(width: Self.gestureContentWidth, alignment: .topLeading)
        }
        .borderTop(dividerColor)
        .frame(height: gestureMainHeight, alignment: .top)
    }

    private func choiceRow(_ title: String, detail: String? = nil, selected: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(selected ? accentText : textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 12)
                if let detail {
                    Text(detail)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(textTertiary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 32)
            .frame(maxWidth: .infinity)
            .background(selected ? accentText.opacity(0.07) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
    }

    private func smallButton(_ title: String, primary: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(primary ? Color.white : textSecondary)
                .frame(width: 78, height: 24)
                .background(primary ? controlTint : Color.clear, in: Capsule())
                .overlay(Capsule().strokeBorder(primary ? controlTint : dividerColor))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .focusable(false)
    }

    private var apps: [GestureAppChoice] {
        let choices = Dictionary(grouping: state.gestureProfile.rules, by: \.appBundleID)
            .map { bundle, rules in
                GestureAppChoice(name: rules.first?.appName ?? bundle, bundle: bundle, count: rules.count)
            }
        return GestureRuleEditor.withGlobalChoice(choices, title: strings.allApps)
            .sorted { $0.name < $1.name }
    }

    private var currentAppName: String {
        apps.first(where: { $0.bundle == selectedBundle })?.name ?? strings.allApps
    }

    private var currentRules: [GestureRule] {
        state.gestureProfile.rules.filter { $0.appBundleID == selectedBundle }
    }

    private var shortcutTitle: String {
        draftShortcut.map(\.displayName).joined(separator: " ")
    }

    private func gestureTitle(_ rule: GestureRule) -> String {
        let modifiers = rule.requiredModifiers.map(\.displayName).sorted().joined()
        let gesture = strings.gestureName(rule.gesture)
        return modifiers.isEmpty ? gesture : "\(modifiers) \(gesture)"
    }

    private func deviceName(_ device: TouchDeviceKind) -> String {
        switch device {
        case .trackpad: strings.trackpad
        case .magicMouse: strings.magicMouse
        case .touchBar: "Touch Bar"
        }
    }

    private func deviceIcon(_ device: TouchDeviceKind) -> String {
        let preferred =
            switch device {
            case .trackpad: "rectangle.and.hand.point.up.left"
            case .magicMouse: "computermouse"
            case .touchBar: "rectangle.inset.filled.and.person.filled"
            }
        return NSImage(systemSymbolName: preferred, accessibilityDescription: nil) == nil ? "circle" : preferred
    }

    private var shortcutBinding: Binding<[ShortcutKey]> {
        Binding(
            get: { draftShortcut },
            set: {
                draftShortcut = $0
                duplicateRule = false
            }
        )
    }

    private var gestureBinding: Binding<GestureKind> {
        Binding(
            get: { draftGesture },
            set: {
                draftGesture = $0
                duplicateRule = false
            }
        )
    }

    private func startRecording() {
        appsPopupOpen = false
        gestureMenuTrigger = false
        menuRuleID = nil
        recording = true
    }

    private func cancelRecording() {
        recording = false
    }

    private func beginRule(appName: String, bundle: String) {
        editingRuleID = nil
        menuRuleID = nil
        draftAppName = appName
        draftBundle = bundle
        draftGesture = .tipTapRight
        draftShortcut = [.command, .keyT]
        draftAction = .keyboardShortcut([.command, .keyT])
        draftRequiredModifiers = []
        duplicateRule = false
        composing = true
        recording = false
    }

    private func saveRule() {
        guard !requiresScrollModifier else { return }
        var profile = state.gestureProfile
        let existingIndex = editingRuleID.flatMap { id in profile.rules.firstIndex { $0.id == id } }
        let candidate: GestureRule
        if let existingIndex {
            candidate = GestureRuleEditor.updated(
                profile.rules[existingIndex],
                appName: draftAppName,
                bundleID: draftBundle,
                gesture: draftGesture,
                shortcut: draftShortcut,
                requiredModifiers: draftRequiredModifiers)
        } else {
            candidate = GestureRule(
                appName: draftAppName,
                appBundleID: draftBundle,
                gesture: draftGesture,
                action: GestureRuleEditor.action(draftAction, shortcut: draftShortcut),
                requiredModifiers: draftRequiredModifiers,
                touchDevice: GestureRuleEditor.touchDevice(for: draftGesture))
        }
        guard !GestureRuleEditor.isDuplicate(in: profile, candidate, excluding: candidate.id) else {
            duplicateRule = true
            return
        }
        let mode: String
        if let existingIndex {
            profile.rules[existingIndex] = candidate
            mode = "update"
        } else {
            profile.rules.append(candidate)
            mode = "insert"
        }
        duplicateRule = false
        guard state.updateGestureProfile(profile) else {
            presentAppAlert(strings.saveFailed, strings: strings)
            return
        }
        EventTapService.log(
            "Gesture rule saved mode=\(mode) app=\(draftBundle) name=\(draftAppName) gesture=\(draftGesture.rawValue) ruleID=\(candidate.id) action=\(candidate.action.displayName) rules=\(profile.rules.count)"
        )
        selectedBundle = draftBundle
        composing = false
        editingRuleID = nil
        menuRuleID = nil
    }

    private func syncDraftApp() {
        draftAppName = currentAppName
        draftBundle = selectedBundle
    }

    private func editRule(_ rule: GestureRule) {
        editingRuleID = rule.id
        draftAppName = rule.appName
        draftBundle = rule.appBundleID
        draftGesture = rule.gesture
        draftAction = rule.action
        draftShortcut =
            switch rule.action {
            case .keyboardShortcut(let keys), .targetedShortcut(let keys, _, _): keys
            default: []
            }
        draftRequiredModifiers = rule.requiredModifiers
        duplicateRule = false
        selectedBundle = rule.appBundleID
        composing = true
        recording = false
        menuRuleID = nil
    }

    private func deleteRule(_ rule: GestureRule) {
        var profile = state.gestureProfile
        profile.rules.removeAll { $0.id == rule.id }
        guard state.updateGestureProfile(profile) else {
            presentAppAlert(strings.saveFailed, strings: strings)
            return
        }
        withAnimation(fade) { menuRuleID = nil }
    }

    private func pickApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = false
        guard runPanel(panel) == .OK, let url = panel.url, let bundle = Bundle(url: url), let id = bundle.bundleIdentifier else { return }
        beginRule(appName: bundle.object(forInfoDictionaryKey: "CFBundleName") as? String ?? url.deletingPathExtension().lastPathComponent,
                  bundle: id)
    }

    private func reviewBTTImport(file: URL? = nil) {
        presentBTTImport(state: state, file: file, onApply: syncSelectedBundle)
    }

    private func importBTTPreset() {
        let panel = NSOpenPanel()
        let presetType = UTType(filenameExtension: "bttpreset") ?? .json
        panel.allowedContentTypes = [.json, presetType]
        panel.allowsMultipleSelection = false
        guard runPanel(panel) == .OK, let url = panel.url else { return }
        reviewBTTImport(file: url)
    }

    private func syncSelectedBundle() {
        if !apps.contains(where: { $0.bundle == selectedBundle }), let first = apps.first {
            selectedBundle = first.bundle
        }
        syncDraftApp()
    }

}

private struct GestureMenuAnchor: NSViewRepresentable {
    @Binding var trigger: Bool
    @Binding var selection: GestureKind
    let strings: AppStrings

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        context.coordinator.anchor = view
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.anchor = nsView
        context.coordinator.selectionBinding = $selection
        context.coordinator.strings = strings
        if trigger {
            DispatchQueue.main.async {
                trigger = false
                context.coordinator.present()
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    @MainActor
    final class Coordinator {
        weak var anchor: NSView?
        var panel: BespokePopupPanel?
        var selectionBinding: Binding<GestureKind>?
        var strings = AppStrings()

        func present() {
            guard let anchor, let selectionBinding else { return }
            panel?.dismiss()
            let current = selectionBinding.wrappedValue
            let content = GestureChoiceMenu(current: current, strings: strings) { [weak self] kind in
                self?.selectionBinding?.wrappedValue = kind
                self?.panel?.dismiss()
                self?.panel = nil
            }
            let width: CGFloat = 240
            let intrinsicHeight = CGFloat(GestureKind.allCases.count) * 32 + 12
            let maxHeight: CGFloat = 320
            let size = NSSize(width: width, height: min(intrinsicHeight, maxHeight))
            let panel = BespokePopupPanel(rootView: content, contentSize: size)
            panel.show(below: anchor, gap: 6)
            self.panel = panel
        }
    }
}

private struct GestureChoiceMenu: View {
    let current: GestureKind
    let strings: AppStrings
    let onSelect: (GestureKind) -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                ForEach(GestureKind.allCases, id: \.self) { kind in
                    Button { onSelect(kind) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(kind == current ? accentText : Color.clear)
                                .frame(width: 12, alignment: .center)
                            Text(strings.gestureName(kind))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(kind == current ? accentText : textPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 12)
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .frame(maxWidth: .infinity)
                        .background(kind == current ? accentText.opacity(0.07) : Color.clear)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                }
            }
            .padding(.vertical, 6)
        }
        .popupChrome()
    }
}

private struct RuleMenuAnchor: NSViewRepresentable {
    let triggerID: UUID
    @Binding var trigger: UUID?
    let editTitle: String
    let deleteTitle: String
    let onEdit: () -> Void
    let onDelete: () -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        context.coordinator.anchor = view
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.anchor = nsView
        context.coordinator.editTitle = editTitle
        context.coordinator.deleteTitle = deleteTitle
        context.coordinator.onEdit = onEdit
        context.coordinator.onDelete = onDelete
        if trigger == triggerID {
            DispatchQueue.main.async {
                trigger = nil
                context.coordinator.present()
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    @MainActor
    final class Coordinator {
        weak var anchor: NSView?
        var panel: BespokePopupPanel?
        var editTitle: String = ""
        var deleteTitle: String = ""
        var onEdit: (() -> Void)?
        var onDelete: (() -> Void)?

        func present() {
            guard let anchor else { return }
            panel?.dismiss()
            let content = RuleMenu(
                editTitle: editTitle,
                deleteTitle: deleteTitle,
                onEdit: { [weak self] in
                    let edit = self?.onEdit
                    self?.panel?.dismiss()
                    self?.panel = nil
                    edit?()
                },
                onDelete: { [weak self] in
                    let delete = self?.onDelete
                    self?.panel?.dismiss()
                    self?.panel = nil
                    delete?()
                }
            )
            let size = NSSize(width: 92, height: 57)
            let panel = BespokePopupPanel(rootView: content, contentSize: size)
            panel.show(below: anchor, gap: 6, horizontalAlignment: .trailing)
            self.panel = panel
        }
    }
}

private struct RuleMenu: View {
    let editTitle: String
    let deleteTitle: String
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            menuButton(editTitle, action: onEdit)
            Rectangle().fill(dividerColor).frame(height: 1).padding(.horizontal, 8)
            menuButton(deleteTitle, action: onDelete)
        }
        .padding(.vertical, 2)
        .popupChrome()
    }

    private func menuButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .frame(height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
    }
}

private struct ShortcutRecorderView: NSViewRepresentable {
    @Binding var keys: [ShortcutKey]
    var onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(keys: $keys, onCancel: onCancel)
    }

    func makeNSView(context: Context) -> RecorderNSView {
        let view = RecorderNSView()
        context.coordinator.attach(to: view)
        return view
    }

    func updateNSView(_ view: RecorderNSView, context: Context) {
        context.coordinator.keys = $keys
        context.coordinator.onCancel = onCancel
        context.coordinator.attach(to: view)
    }

    static func dismantleNSView(_ view: RecorderNSView, coordinator: Coordinator) {
        coordinator.stopMonitoring()
        view.onKey = nil
    }

    @MainActor
    final class Coordinator {
        var keys: Binding<[ShortcutKey]>
        var onCancel: () -> Void

        private weak var view: RecorderNSView?
        private var eventMonitor: Any?
        private var activeModifiers: [ShortcutKey] = []

        init(keys: Binding<[ShortcutKey]>, onCancel: @escaping () -> Void) {
            self.keys = keys
            self.onCancel = onCancel
        }

        func attach(to view: RecorderNSView) {
            self.view = view
            view.onKey = { [weak self] event in
                self?.record(event)
            }
            startMonitoring()
            focusRecorder()
        }

        func stopMonitoring() {
            if let eventMonitor {
                NSEvent.removeMonitor(eventMonitor)
                self.eventMonitor = nil
            }
        }

        private func startMonitoring() {
            guard eventMonitor == nil else { return }
            eventMonitor = NSEvent.addLocalMonitorForEvents(
                matching: [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown]
            ) { [weak self] event in
                self?.handleLocalEvent(event) ?? event
            }
        }

        private func focusRecorder() {
            Task { @MainActor [weak self] in
                guard let view = self?.view else { return }
                view.window?.makeFirstResponder(view)
            }
        }

        private func handleLocalEvent(_ event: NSEvent) -> NSEvent? {
            guard let view, event.window === view.window else { return event }
            switch event.type {
            case .keyDown, .flagsChanged:
                record(event)
                return nil
            case .keyUp:
                return nil
            case .leftMouseDown, .rightMouseDown, .otherMouseDown:
                if view.bounds.contains(view.convert(event.locationInWindow, from: nil)) {
                    return event
                }
                onCancel()
                return event
            default:
                return event
            }
        }

        private func record(_ event: NSEvent) {
            switch event.type {
            case .flagsChanged:
                recordModifierChange(event)
            case .keyDown:
                recordKeyDown(event)
            default:
                break
            }
        }

        private func recordModifierChange(_ event: NSEvent) {
            guard let key = event.shortcutKey,
                  let flag = key.modifierEventFlag else { return }

            if activeModifiers.contains(key) {
                activeModifiers.removeAll { $0 == key }
                return
            }

            guard event.modifierFlags.contains(flag.eventModifierFlag) else { return }
            activeModifiers.append(key)
            keys.wrappedValue = activeModifiers
        }

        private func recordKeyDown(_ event: NSEvent) {
            guard let key = event.shortcutKey,
                  key.modifierEventFlag == nil else { return }
            let modifiers = activeModifiers.isEmpty ? event.modifierShortcutKeys : activeModifiers
            keys.wrappedValue = (modifiers + [key]).deduplicatedShortcutKeys()
        }
    }
}

private final class RecorderNSView: NSView {
    var onKey: ((NSEvent) -> Void)?
    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event: NSEvent) { onKey?(event) }
    override func flagsChanged(with event: NSEvent) { onKey?(event) }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        onKey?(event)
        return true
    }
}

private extension NSEvent {
    var shortcutKey: ShortcutKey? {
        ShortcutKey(keyCode: CGKeyCode(keyCode))
    }

    var modifierShortcutKeys: [ShortcutKey] {
        var result: [ShortcutKey] = []
        if modifierFlags.contains(.command) { result.append(.command) }
        if modifierFlags.contains(.control) { result.append(.control) }
        if modifierFlags.contains(.option) { result.append(.option) }
        if modifierFlags.contains(.shift) { result.append(.shift) }
        if modifierFlags.contains(.function) { result.append(.function) }
        return result
    }
}

private extension CGEventFlags {
    var eventModifierFlag: NSEvent.ModifierFlags {
        switch self {
        case .maskCommand: .command
        case .maskControl: .control
        case .maskAlternate: .option
        case .maskShift: .shift
        case .maskSecondaryFn: .function
        default: []
        }
    }
}

private extension Array where Element == ShortcutKey {
    func deduplicatedShortcutKeys() -> [ShortcutKey] {
        reduce(into: []) { result, key in
            if !result.contains(key) {
                result.append(key)
            }
        }
    }
}

private struct SpeedSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil
    let tint: Color
    let trackColor: Color

    @State private var grabOffset: CGFloat? = nil

    private let trackHeight: CGFloat = 6
    private let thumbSize: CGFloat = 18

    var body: some View {
        GeometryReader { geo in
            let usable = max(0, geo.size.width - thumbSize)
            let span = range.upperBound - range.lowerBound
            let normalized = span > 0 ? (value - range.lowerBound) / span : 0
            let progress = min(max(normalized, 0), 1)
            let thumbX = CGFloat(progress) * usable
            let thumbCenter = thumbX + thumbSize / 2

            ZStack(alignment: .leading) {
                Capsule().fill(trackColor).frame(height: trackHeight)
                Capsule().fill(tint).frame(width: thumbCenter, height: trackHeight)
                Circle().fill(Color.white)
                    .frame(width: thumbSize, height: thumbSize)
                    .shadow(color: Color.black.opacity(0.18), radius: 1.5, x: 0, y: 1)
                    .offset(x: thumbX)
            }
            .frame(height: thumbSize)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        // Preserve grab offset when the press starts inside the thumb;
                        // otherwise center the thumb on the press (click-to-jump).
                        let offset: CGFloat
                        if let existing = grabOffset {
                            offset = existing
                        } else {
                            let startX = gesture.startLocation.x
                            offset = abs(startX - thumbCenter) <= thumbSize / 2
                                ? startX - thumbCenter
                                : 0
                            grabOffset = offset
                        }
                        let targetCenter = gesture.location.x - offset
                        let clampedCenter = min(max(targetCenter, thumbSize / 2), thumbSize / 2 + usable)
                        let newThumbX = clampedCenter - thumbSize / 2
                        let newNormalized = usable > 0 ? Double(newThumbX / usable) : 0
                        var v = range.lowerBound + newNormalized * span
                        if let step, step > 0 {
                            v = (v / step).rounded() * step
                        }
                        value = min(max(v, range.lowerBound), range.upperBound)
                    }
                    .onEnded { _ in grabOffset = nil }
            )
        }
        .frame(height: thumbSize)
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) {
            adjust(by: -keyboardDelta)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            adjust(by: keyboardDelta)
            return .handled
        }
        .accessibilityRepresentation {
            if let step, step > 0 {
                Slider(value: $value, in: range, step: step)
            } else {
                Slider(value: $value, in: range)
            }
        }
    }

    private var keyboardDelta: Double {
        if let step, step > 0 { return step }
        return max((range.upperBound - range.lowerBound) / 100, 0.001)
    }

    private func adjust(by delta: Double) {
        var v = value + delta
        if let step, step > 0 {
            v = (v / step).rounded() * step
        }
        value = min(max(v, range.lowerBound), range.upperBound)
    }
}

extension ModifierKey {
    var displayName: String {
        switch self {
        case .command: "⌘"
        case .option: "⌥"
        case .control: "⌃"
        case .shift: "⇧"
        case .function: "fn"
        }
    }
}

private extension View {
    func borderTop(_ color: Color) -> some View {
        overlay(alignment: .top) { Rectangle().fill(color).frame(height: 1) }
    }

    func popupChrome(cornerRadius: CGFloat = 10) -> some View {
        self
            .background(surface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(dividerColor, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.10), radius: 4, y: 1)
            .shadow(color: Color.black.opacity(0.18), radius: 24, y: 12)
    }
}
