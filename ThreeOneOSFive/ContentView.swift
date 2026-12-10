import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var tabNavigation: AppTabNavigationState

    init() {
        _tabNavigation = State(initialValue: AppTabNavigationState())
    }

    var body: some View {
        ZStack {
            BlazedInterfaceBackground()

            Group {
                if horizontalSizeClass == .regular {
                    regularLayout
                } else {
                    compactLayout
                }
            }
            .padding(0)
        }
        .tint(AppTheme.accent)
        .preferredColorScheme(.dark)
        .buttonStyle(BlazePulseButtonStyle())
        .imageScale(.small)
        .onAppear {
            tabNavigation.reconcileSelection(with: featureVisibility)
        }
    }

    private var compactLayout: some View {
        sectionContent(selectedVisibleSection)
    }

    private var regularLayout: some View {
        NavigationSplitView {
            List {
                ForEach(featureVisibility.visibleSections) { section in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            tabNavigation.select(section.rawValue)
                        }
                    } label: {
                        Label(language.text(section.titleKey), systemImage: section.systemImage)
                            .fontWeight(section.rawValue == tabNavigation.selectedTab ? .semibold : .regular)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(
                        section.rawValue == tabNavigation.selectedTab
                            ? AppTheme.accent.opacity(0.14)
                            : Color.black.opacity(0.2)
                    )
                    .accessibilityAddTraits(
                        section.rawValue == tabNavigation.selectedTab ? .isSelected : []
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.black.opacity(0.18))
            .navigationTitle("JERE STORE")
            .navigationSplitViewColumnWidth(min: 210, ideal: 240, max: 300)
        } detail: {
            sectionContent(selectedVisibleSection)
                .id(selectedVisibleSection.rawValue)
        }
        .navigationSplitViewStyle(.balanced)
        .background(Color.clear)
    }

    @ViewBuilder
    private func sectionContent(_ section: AppSection) -> some View {
        switch section {
        case .home:
            DashboardView()
        }
    }

    private var tabSelection: Binding<Int> {
        Binding(
            get: { tabNavigation.selectedTab },
            set: { tabNavigation.select($0) }
        )
    }

    private var featureVisibility: FeatureVisibility {
        FeatureVisibility()
    }

    private var selectedVisibleSection: AppSection {
        guard let section = AppSection(rawValue: tabNavigation.selectedTab),
              featureVisibility.isVisible(section) else {
            return .home
        }
        return section
    }
}

private struct CompactTabLabel: View {
    let title: String
    let systemImage: String

    @ViewBuilder
    var body: some View {
        if let image = UIImage(
            systemName: systemImage,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
        )?.withRenderingMode(.alwaysTemplate) {
            Image(uiImage: image)
        } else {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .medium))
        }
        Text(title)
    }
}

private extension AppSection {
    var titleKey: String {
        switch self {
        case .home: return "tab.home"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        }
    }
}

// MARK: - DashboardView
private struct DashboardView: View {
    @Environment(\.appLanguage) private var language
    @EnvironmentObject private var appState: AppState
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ZStack {
                BlazedInterfaceBackground()

                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 14) {
                            brandHeader
                            deviceSection
                            HackerSectionHeader(
                                title: language.text("dashboard.modules"),
                                systemImage: "square.stack.3d.up.fill"
                            )
                            .padding(.horizontal, 2)
                            VStack(spacing: 12) {
                                FreeFireGameEntryView(game: .max, index: "01")
                                FreeFireGameEntryView(game: .regular, index: "02")
                                FreeFireGameEntryView(game: .capCut, index: "03")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .padding(.bottom, 16)
                    }
                    bottomDock
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .tint(AppTheme.accent)
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }

    private var brandHeader: some View {
        HStack(spacing: 14) {
            BlazedBrandArtwork(size: 64)
            VStack(alignment: .leading, spacing: 4) {
                AnimatedBrandTitle(title: "JERE STORE", subtitle: "SECURE CONSOLE")
                Text(language.text("common.version", Bundle.main.object(forInfoDictionaryKey: "AppReleaseDisplayVersion") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(AppTheme.terminal.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .hackerPanel(cornerRadius: 18)
    }

    private var deviceSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            HackerSectionHeader(
                title: language.text("dashboard.system_status"),
                systemImage: "terminal.fill"
            )
            HackerStatusRow(
                label: language.text("dashboard.hardware_model"),
                value: AppInfo.displayMachineName
            )
            HackerStatusRow(
                label: language.text("settings.ios_version"),
                value: "\(AppInfo.osVersion) (\(AppInfo.osBuild))"
            )
            HackerStatusRow(
                label: language.text("settings.exploit_compatibility"),
                value: language.text(appState.isSupported ? "settings.supported" : "settings.exploit_unverified"),
                valueTint: appState.isSupported ? AppTheme.terminal : AppTheme.warning
            )

            if appState.kernelExploitApplicable && AppInfo.versionTuple.major < 26 {
                HStack(spacing: 6) {
                    HackerStatusRow(
                        label: language.text("dashboard.kernel_status"),
                        value: appState.kernelExploitRunning
                            ? language.text("dashboard.kernel_running")
                            : language.text(appState.exploitStatus.isSuccess ? "dashboard.kernel_active" : "dashboard.kernel_inactive"),
                        valueTint: appState.exploitStatus.isSuccess ? AppTheme.terminal : .white.opacity(0.6)
                    )
                    if appState.kernelExploitRunning {
                        ProgressView().controlSize(.mini)
                    }
                }
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 14)
        .hackerPanel(cornerRadius: 16)
    }

    private var bottomDock: some View {
        HStack(spacing: 10) {
            dockButton(
                title: language.text("tab.home"),
                systemImage: "house.fill",
                active: true
            ) { }
            dockButton(
                title: language.text("tab.settings"),
                systemImage: "gearshape.fill",
                active: false
            ) { showSettings = true }
        }
        .padding(12)
        .hackerPanel(cornerRadius: 16)
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(
            LinearGradient(
                colors: [Color.black.opacity(0.15), Color.black.opacity(0.94)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppTheme.glow.opacity(0.28))
                .frame(height: 1)
        }
    }

    private func dockButton(
        title: String,
        systemImage: String,
        active: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .bold))
                Text(title.uppercased())
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .tracking(1.4)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(active ? AppTheme.glow : .white.opacity(0.78))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(active ? AppTheme.glow.opacity(0.14) : Color.black.opacity(0.5))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke((active ? AppTheme.glow : Color.white.opacity(0.3)).opacity(0.7), lineWidth: 1)
            )
        }
        .buttonStyle(BlazePulseButtonStyle())
        .accessibilityLabel(title)
    }
}

private extension FreeFireGame {
    var scheme: String {
        switch self {
        case .max: return "freefiremax"
        case .regular: return "freefire"
        case .capCut: return "com.googleusercontent.apps.753696289953-c71g0mbsqjtrtdgf1ov874fpru7f22g6"
        }
    }

    var titleKey: String {
        switch self {
        case .max: return "freefire.title"
        case .regular: return "freefire.title_regular"
        case .capCut: return "capcut.title"
        }
    }

    var artworkName: String {
        switch self {
        case .max: return "FreeFireMax"
        case .regular: return "FreeFire"
        case .capCut: return ""
        }
    }

    var logoURL: String {
        "https://play-lh.googleusercontent.com/M78HyakHaxKrjoeqYx41E9DXfVYYtx67nvc7Ks4G4zFQeaAJdGCi8gzzGSrHIwlrmnJS6zD9S4fAXqdEwfuHQAQ=w480-h960"
    }

    var aimProjectNames: [String] {
        switch self {
        case .max: return ["Aim Cuello 95", "Aim Pecho 95", "Aim Cabeza 95", "Aim Drag 95"]
        case .regular: return ["Aim Cuello 95 Free Fire", "Aim Pecho 95 Free Fire", "Aim Cabeza 95 Free Fire", "Aim Drag 95 Free Fire"]
        case .capCut: return []
        }
    }

    var locationProjectNames: [String] {
        switch self {
        case .max: return []
        case .regular: return []
        case .capCut: return []
        }
    }

    var skinProjectNames: [String] {
        switch self {
        case .max: return []
        case .regular: return []
        case .capCut: return []
        }
    }

    var openGameKey: String {
        switch self {
        case .max: return "freefire.open_game"
        case .regular: return "freefire.open_game_regular"
        case .capCut: return "capcut.open"
        }
    }

    func canOpen() -> Bool {
        guard let url = URL(string: "\(scheme)://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }
}

// MARK: - FreeFireGameEntryView
private struct FreeFireGameEntryView: View {
    @Environment(\.appLanguage) private var language
    let game: FreeFireGame
    var index: String = ""
    @State private var isAvailable: Bool
    @State private var showNotice = false
    @State private var navigateToPatch = false

    init(game: FreeFireGame, index: String = "") {
        self.game = game
        self.index = index
        _isAvailable = State(initialValue: game.canOpen())
    }

    var body: some View {
        Button {
            if game == .max || game == .regular {
                showNotice = true
            } else {
                navigateToPatch = true
            }
        } label: {
            HStack(spacing: 14) {
                FreeFireArtwork(game: game, size: 68)
                VStack(alignment: .leading, spacing: 5) {
                    Text("[MODULE \(index)]")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .tracking(1.6)
                        .foregroundStyle(AppTheme.glow.opacity(0.75))
                    Text(language.text(game.titleKey).uppercased())
                        .font(.system(size: 16, weight: .heavy, design: .monospaced))
                        .foregroundStyle(isAvailable ? .white : .secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    HStack(spacing: 5) {
                        Circle()
                            .fill(isAvailable ? AppTheme.terminal : AppTheme.warning)
                            .frame(width: 6, height: 6)
                        Text(language.text(isAvailable ? "dashboard.ready" : "dashboard.unavailable"))
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(isAvailable ? AppTheme.terminal.opacity(0.9) : .secondary)
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right.circle.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(AppTheme.glow.opacity(0.75))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .hackerPanel(cornerRadius: 16, active: isAvailable)
            .opacity(isAvailable ? 1 : 0.62)
        }
        .buttonStyle(.plain)
        .buttonStyle(BlazePulseButtonStyle())
        .scaleEffect(isAvailable ? 1 : 0.98)
        .animation(.easeOut(duration: 0.15), value: isAvailable)
        .navigationDestination(isPresented: $navigateToPatch) {
            FreeFirePatchView(game: game)
        }
        .alert(language.text("freefire.notice_title"), isPresented: $showNotice) {
            Button(language.text("freefire.notice_confirm")) {
                navigateToPatch = true
            }
        } message: {
            Text(language.text("freefire.notice_message"))
        }
        .tint(AppTheme.accent)
        .padding(.horizontal, 16)
        .padding(.top, 0)
        .onAppear { isAvailable = game.canOpen() }
    }
}

// MARK: - PatchSection
private enum PatchSection {
    case aim
    case visual
}

// MARK: - FreeFirePatchView
private struct FreeFirePatchView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.openURL) private var openURL
    let game: FreeFireGame
    @StateObject private var store: PatchProjectStore
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var isGameAvailable: Bool
    @State private var patchSection: PatchSection = .aim
    @State private var visualPassword = ""
    @State private var unlockingVisual: String?
    @State private var visualUnlockFailed = false

    init(game: FreeFireGame) {
        self.game = game
        _store = StateObject(wrappedValue: PatchProjectStore(game: game))
        _isGameAvailable = State(initialValue: game.canOpen())
    }

    // MARK: - Hàm lấy danh sách item
    private var aimItems: [PatchLibraryItem] {
        let names = game.aimProjectNames
        return names.compactMap { name in
            store.items.first { item in
                item.project?.name == name
            }
        }
    }

    private var locationItems: [PatchLibraryItem] {
        let names = game.locationProjectNames
        var seen: Set<UUID> = []
        return names.compactMap { name in
            guard let match = store.items.first(where: { item in
                let currentName = item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent
                let normalizedName = currentName.lowercased()
                let aliasSet = [name.lowercased(), name.replacingOccurrences(of: " ", with: "").lowercased()]
                return aliasSet.contains(normalizedName)
                    || normalizedName == name.lowercased().replacingOccurrences(of: " ", with: "")
                    || normalizedName == "chamskhongmau"
                    || normalizedName == "dinhviblue"
            }) else { return nil }
            if seen.insert(match.id).inserted { return match }
            return nil
        }
    }

    // MARK: - Display Name
    private func aimDisplayName(for item: PatchLibraryItem) -> String {
        aimDisplayName(forProjectName: item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent)
    }

    private func aimDisplayName(forProjectName name: String) -> String {
        switch name {
        case "Aim Neck": return language.text("freefire.aim_neck")
        case "Aim Chest": return language.text("freefire.aim_chest")
        case "Aim Body": return language.text("freefire.aim_body")
        case "Aim Drag": return language.text("freefire.aim_drag")
        case "Aim Magic": return language.text("freefire.aim_magic")
        case "Aim Đầu": return language.text("freefire.aim_head")
        case "Aim Neck Free Fire": return language.text("freefire.aim_neck")
        case "Aim Body Free Fire": return language.text("freefire.aim_body")
        case "Aim Drag Free Fire": return language.text("freefire.aim_drag")
        case "Aim Head Free Fire": return language.text("freefire.aim_head")
        case "Aim Magic Free Fire": return language.text("freefire.aim_magic")
        case "Aim Cuello 95", "Aim Cuello 95 Free Fire": return language.text("freefire.aim_neck_95")
        case "Aim Pecho 95", "Aim Pecho 95 Free Fire": return language.text("freefire.aim_chest_95")
        case "Aim Cabeza 95", "Aim Cabeza 95 Free Fire": return language.text("freefire.aim_head_95")
        case "Aim Drag 95", "Aim Drag 95 Free Fire": return language.text("freefire.aim_drag_95")
        case "Unlock FPS 144": return language.text("freefire.unlock_fps_144")
        default: return cleanPatchName(name)
        }
    }

    private func aimColor(for patch: BundledPatch) -> Color {
        switch patch.resourceName {
        case "Pose01", "Pose05": return Color(red: 0.20, green: 0.74, blue: 1.00)
        case "Pose02", "Pose06": return Color(red: 0.12, green: 0.88, blue: 1.00)
        case "Pose03", "Pose07": return Color(red: 0.20, green: 0.74, blue: 1.00)
        case "Pose04", "Pose08": return Color(red: 0.20, green: 0.74, blue: 1.00)
        default: return AppTheme.glow
        }
    }

    private func cleanPatchName(_ name: String) -> String {
        name.replacingOccurrences(of: ".3105", with: "", options: .caseInsensitive)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func locationDisplayName(for item: PatchLibraryItem) -> String {
        switch item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent {
        case "Súng Trắng": return language.text("freefire.white_gun")
        case "Chạm Đỏ": return language.text("freefire.red_touch")
        case "Chams + Holo tím": return language.text("freefire.chams_holo")
        case "Chams Không màu", "ChamsKhongMau": return language.text("freefire.chams_no_color")
        case "Định vị blue", "DinhViBlue": return language.text("freefire.blue_location")
        case "Định Vị": return language.text("freefire.location_main")
        default: return item.project?.name ?? language.text("freefire.location")
        }
    }

    private func visualItem(for patch: BundledPatch) -> PatchLibraryItem? {
        store.items.first { $0.project?.name == patch.projectName }
    }

    private var visualTint: Color {
        Color(red: 0.20, green: 0.74, blue: 1.00)
    }

    private var patchSectionSwitcher: some View {
        HStack(spacing: 8) {
            patchSectionButton(.aim, helpKey: "freefire.aim_selection")
            patchSectionButton(.visual, helpKey: "freefire.visual_selection")
        }
        .padding(6)
        .hackerPanel(cornerRadius: 14, brackets: false)
        .padding(.horizontal, 2)
        .padding(.top, 2)
    }

    private func patchSectionButton(_ section: PatchSection, helpKey: String) -> some View {
        let isSelected = patchSection == section
        let tint = section == .visual ? visualTint : AppTheme.glow
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                patchSection = section
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: section == .visual ? "eye.fill" : "scope")
                    .font(.system(size: 12, weight: .black))
                Text(language.text(helpKey).uppercased())
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .tracking(1.1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(isSelected ? tint : .white.opacity(0.55))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? tint.opacity(0.16) : Color.black.opacity(0.35))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke((isSelected ? tint : Color.white.opacity(0.18)).opacity(isSelected ? 0.9 : 0.45), lineWidth: 1)
            )
            .overlay {
                if isSelected {
                    HackerCornerBrackets(color: tint.opacity(0.85), length: 8, lineWidth: 1)
                        .padding(2)
                }
            }
        }
        .buttonStyle(BlazePulseButtonStyle())
        .accessibilityLabel(language.text(helpKey))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var visualSection: some View {
        let tint = visualTint
        ForEach(Array(game.visualPatches.enumerated()), id: \.element.resourceName) { index, patch in
            let item = visualItem(for: patch)
            let isEnabled = item.map { DevicePatchService.latestReceipt(projectID: $0.id) != nil } ?? false
            let isLocked = item == nil && patch.requiresPassword
            let moduleID = String(format: "VIS.%02d", index + 1)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text(moduleID)
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .tracking(1.5)
                        .foregroundStyle(tint)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .stroke(tint.opacity(0.5), lineWidth: 0.8)
                        )
                    Spacer(minLength: 6)
                    Circle()
                        .fill(isEnabled ? AppTheme.terminal : (isLocked ? AppTheme.warning : tint.opacity(0.55)))
                        .frame(width: 5, height: 5)
                    Text(language.text(isEnabled ? "freefire.visual_active" : (isLocked ? "freefire.visual_locked" : "freefire.visual_ready")).uppercased())
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(isEnabled ? AppTheme.terminal : .white.opacity(0.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }

                HStack(spacing: 12) {
                    Image(systemName: isLocked ? "lock.fill" : "eye.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(LinearGradient(colors: [tint, AppTheme.glow], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 42, height: 42)
                        .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(tint.opacity(0.45), lineWidth: 1)
                        )
                    VStack(alignment: .leading, spacing: 4) {
                        Text((patch.displayName ?? patch.projectName).uppercased())
                            .font(.system(size: 15, weight: .black, design: .monospaced))
                            .tracking(0.4)
                            .foregroundStyle(LinearGradient(colors: [.white, tint], startPoint: .leading, endPoint: .trailing))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(isLocked
                             ? "> " + language.text("freefire.visual_needs_password").uppercased()
                             : "> " + language.text(isEnabled ? "freefire.restore_visual" : "freefire.activate_visual").uppercased())
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(tint.opacity(0.9))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                }

                Rectangle()
                    .fill(tint.opacity(0.22))
                    .frame(height: 1)

                if isLocked {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 7) {
                            Image(systemName: "key.fill")
                            Text(language.text("freefire.visual_password_hint").uppercased())
                        }
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(tint.opacity(0.9))

                        SecureField(language.text("freefire.visual_password_placeholder"), text: $visualPassword)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 10)
                            .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(tint.opacity(0.45), lineWidth: 1)
                            )

                        Button {
                            unlockVisual(patch)
                        } label: {
                            HStack(spacing: 7) {
                                if unlockingVisual == patch.resourceName {
                                    ProgressView().controlSize(.mini).tint(.white)
                                } else {
                                    Image(systemName: "lock.open.fill")
                                }
                                Text(language.text("freefire.visual_unlock").uppercased())
                                Spacer(minLength: 4)
                                Text("[ >> ]")
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .tracking(1.0)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(tint.opacity(0.16))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(tint.opacity(0.6), lineWidth: 1)
                            )
                        }
                        .buttonStyle(BlazePulseButtonStyle())
                        .disabled(visualPassword.isEmpty || unlockingVisual != nil || store.isBusy)

                        if visualUnlockFailed {
                            Text("> " + language.text("patch.error.wrong_password").uppercased())
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(AppTheme.warning)
                        }
                    }
                } else {
                    Button {
                        guard let item else { return }
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.64)) {
                            store.setEnabled(
                                !isEnabled,
                                for: item,
                                group: .visual,
                                displayName: patch.displayName ?? patch.projectName
                            )
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: isEnabled ? "arrow.uturn.backward" : "play.fill")
                            Text(language.text(isEnabled ? "freefire.restore_visual" : "freefire.activate_visual").uppercased())
                            Spacer(minLength: 4)
                            Text(isEnabled ? "[ ON ]" : "[ OFF ]")
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(isEnabled ? AppTheme.terminal : .white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(tint.opacity(isEnabled ? 0.22 : 0.10))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(tint.opacity(isEnabled ? 0.85 : 0.45), lineWidth: 1)
                        )
                    }
                    .buttonStyle(BlazePulseButtonStyle())
                    .disabled(store.isBusy)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .hackerPanel(cornerRadius: 18, tint: tint, active: isEnabled)
            .animation(.easeInOut(duration: 0.25), value: isEnabled)
        }
    }

    private func unlockVisual(_ patch: BundledPatch) {
        guard unlockingVisual == nil else { return }
        visualUnlockFailed = false
        unlockingVisual = patch.resourceName
        let password = visualPassword
        Task {
            let installed = await store.installLockedVisualPatch(patch, password: password)
            unlockingVisual = nil
            if installed {
                visualPassword = ""
                if let item = visualItem(for: patch) {
                    store.setEnabled(true, for: item, group: .visual, displayName: patch.displayName ?? patch.projectName)
                }
            } else {
                visualUnlockFailed = true
            }
        }
    }

    private var skinItems: [PatchLibraryItem] {
        game.skinProjectNames.compactMap { name in
            store.items.first { $0.project?.name == name }
        }
    }

    private func skinDisplayName(for item: PatchLibraryItem) -> String {
        switch item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent {
        case "Mod Skin Gojo": return language.text("freefire.gojo")
        default: return item.project?.name ?? language.text("freefire.mod_skin")
        }
    }

    private var moduleCode: String {
        switch game {
        case .max: return "01"
        case .regular: return "02"
        case .capCut: return "03"
        }
    }

    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        FreeFireArtwork(game: game, size: 92)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("[ MODULE // \(moduleCode) ]")
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .tracking(1.8)
                                .foregroundStyle(AppTheme.glow.opacity(0.8))
                            Text(language.text(game.titleKey).uppercased())
                                .font(.system(size: 18, weight: .black, design: .monospaced))
                                .tracking(0.5)
                                .foregroundStyle(
                                    LinearGradient(colors: [.white, AppTheme.glow], startPoint: .leading, endPoint: .trailing)
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(isGameAvailable ? AppTheme.terminal : AppTheme.warning)
                                    .frame(width: 6, height: 6)
                                Text(language.text(isGameAvailable ? "dashboard.ready" : "dashboard.unavailable").uppercased())
                                    .font(.system(size: 9, weight: .black, design: .monospaced))
                                    .tracking(1.1)
                                    .foregroundStyle(isGameAvailable ? AppTheme.terminal : AppTheme.warning)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                        }
                        Spacer(minLength: 0)
                    }

                    if game != .capCut {
                        Rectangle()
                            .fill(AppTheme.glow.opacity(0.22))
                            .frame(height: 1)
                        HackerStatusRow(
                            label: "TARGETS",
                            value: "\(aimItems.count) MODULES",
                            valueTint: AppTheme.terminal
                        )
                        if let project = aimItems.first?.project {
                            HackerStatusRow(
                                label: "BUNDLE",
                                value: project.allBundleIdentifiers.joined(separator: " · "),
                                valueTint: .white.opacity(0.72)
                            )
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .hackerPanel(cornerRadius: 20)

                if isLoading {
                    ProgressView(language.text("freefire.loading"))
                        .padding(.vertical, 40)
                } else if let error = loadError {
                    Text(error)
                        .foregroundColor(.red)
                        .padding()
                } else {
                    // Nội dung chính
                    if game != .capCut {
                        patchSectionSwitcher

                        HackerSectionHeader(
                            title: language.text(patchSection == .visual ? "freefire.visual_selection" : "freefire.aim_selection"),
                            systemImage: patchSection == .visual ? "eye.fill" : "scope",
                            tint: patchSection == .visual ? visualTint : AppTheme.glow
                        )
                        .padding(.horizontal, 2)
                        .padding(.top, 2)
                    }

                    if store.isBusy {
                        ProgressView(language.text("patch.operation_in_progress"))
                            .font(.footnote)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal)
                    }

                    if game == .capCut {
                        if let item = aimItems.first {
                            Toggle(isOn: Binding(
                                get: { DevicePatchService.latestReceipt(projectID: item.id) != nil },
                                set: {
                                    store.setEnabled(
                                        $0,
                                        for: item,
                                        group: .capCut,
                                        displayName: language.text("capcut.title")
                                    )
                                }
                            )) {
                                Label(language.text("capcut.activate_pro"), systemImage: "crown.fill")
                                    .font(.system(size: 12, weight: .black, design: .monospaced))
                                    .tracking(0.9)
                            }
                            .tint(AppTheme.glow)
                            .padding(14)
                            .hackerPanel(cornerRadius: 16)
                            .disabled(store.isBusy)
                        }
                    } else if patchSection == .aim {
                        ForEach(Array(game.bundledPatches.enumerated()), id: \.element.resourceName) { index, patch in
                            let item = store.items.first(where: { $0.project?.name == patch.projectName })
                            let isEnabled = item.map { DevicePatchService.latestReceipt(projectID: $0.id) != nil } ?? false
                            let color = aimColor(for: patch)
                            let moduleID = String(format: "AIM.%02d", index + 1)
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 8) {
                                    Text(moduleID)
                                        .font(.system(size: 9, weight: .black, design: .monospaced))
                                        .tracking(1.5)
                                        .foregroundStyle(color)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                                .stroke(color.opacity(0.5), lineWidth: 0.8)
                                        )
                                    Spacer(minLength: 6)
                                    Circle()
                                        .fill(isEnabled ? AppTheme.terminal : color.opacity(0.55))
                                        .frame(width: 5, height: 5)
                                    Text(language.text(isEnabled ? "freefire.bypass" : "dashboard.ready").uppercased())
                                        .font(.system(size: 9, weight: .black, design: .monospaced))
                                        .tracking(1.2)
                                        .foregroundStyle(isEnabled ? AppTheme.terminal : .white.opacity(0.5))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.7)
                                }

                                HStack(spacing: 12) {
                                    Image(systemName: "scope")
                                        .font(.system(size: 19, weight: .bold))
                                        .foregroundStyle(LinearGradient(colors: [color, AppTheme.glow], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 42, height: 42)
                                        .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(color.opacity(0.45), lineWidth: 1)
                                        )
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(aimDisplayName(forProjectName: patch.projectName).uppercased())
                                            .font(.system(size: 15, weight: .black, design: .monospaced))
                                            .tracking(0.4)
                                            .foregroundStyle(LinearGradient(colors: [.white, color], startPoint: .leading, endPoint: .trailing))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.7)
                                        Text(item == nil
                                             ? "> " + language.text("dashboard.unavailable").uppercased()
                                             : "> " + language.text(isEnabled ? "freefire.bypass" : "freefire.inject").uppercased())
                                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                            .tracking(1.1)
                                            .foregroundStyle(color.opacity(0.9))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                    }
                                    Spacer(minLength: 0)
                                }

                                Rectangle()
                                    .fill(color.opacity(0.22))
                                    .frame(height: 1)

                                Button {
                                    withAnimation(.spring(response: 0.32, dampingFraction: 0.64)) {
                                        store.toggleBundledPatch(
                                            patch,
                                            displayName: aimDisplayName(forProjectName: patch.projectName)
                                        )
                                    }
                                } label: {
                                    HStack(spacing: 7) {
                                        Image(systemName: isEnabled ? "arrow.uturn.backward" : "play.fill")
                                        Text(language.text(isEnabled ? "freefire.bypass" : "freefire.activate_aim").uppercased())
                                        Spacer(minLength: 4)
                                        Text(isEnabled ? "[ ON ]" : "[ OFF ]")
                                            .foregroundStyle(.white.opacity(0.5))
                                    }
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .tracking(1.0)
                                    .foregroundStyle(isEnabled ? AppTheme.terminal : .white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(color.opacity(isEnabled ? 0.22 : 0.10))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(color.opacity(isEnabled ? 0.85 : 0.45), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(BlazePulseButtonStyle())
                                .disabled(store.isBusy)
                                .accessibilityLabel("\(language.text(isEnabled ? "freefire.bypass" : "freefire.activate_aim")) \(aimDisplayName(forProjectName: patch.projectName))")
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .hackerPanel(cornerRadius: 18, tint: color, active: isEnabled)
                            .animation(.easeInOut(duration: 0.25), value: isEnabled)
                        }
                    } else {
                        visualSection
                    }

                    Button {
                        guard let url = URL(string: "\(game.scheme)://") else { return }
                        if isGameAvailable {
                            openURL(url)
                        }
                    } label: {
                        HStack(spacing: 11) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(AppTheme.glow.opacity(isGameAvailable ? 0.16 : 0.06))
                                    .frame(width: 40, height: 40)
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .stroke(AppTheme.glow.opacity(isGameAvailable ? 0.55 : 0.22), lineWidth: 1)
                                    .frame(width: 40, height: 40)
                                Image(systemName: isGameAvailable ? "gamecontroller.fill" : "gamecontroller")
                                    .font(.system(size: 16, weight: .black))
                                    .foregroundStyle(isGameAvailable ? AppTheme.glow : .white.opacity(0.35))
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(
                                    (isGameAvailable ? language.text(game.openGameKey) : language.text("dashboard.unavailable")).uppercased()
                                )
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                                .tracking(1.2)
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: isGameAvailable ? [.white, AppTheme.glow] : [.white.opacity(0.5), .white.opacity(0.35)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                                HStack(spacing: 5) {
                                    Text(">")
                                        .foregroundStyle(AppTheme.glow.opacity(0.7))
                                    Text(isGameAvailable ? "LAUNCH SEQUENCE READY" : "TARGET NOT INSTALLED")
                                        .foregroundStyle(isGameAvailable ? AppTheme.terminal.opacity(0.9) : AppTheme.warning.opacity(0.9))
                                }
                                .font(.system(size: 8, weight: .black, design: .monospaced))
                                .tracking(1.1)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                            }
                            Spacer(minLength: 6)
                            Text(isGameAvailable ? "[ RUN ]" : "[ -- ]")
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(isGameAvailable ? AppTheme.terminal : .white.opacity(0.32))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 11)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.black.opacity(0.5))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(AppTheme.glow.opacity(isGameAvailable ? 0.6 : 0.22), lineWidth: 1)
                        )
                        .overlay(alignment: .topLeading) {
                            HackerCornerBrackets(color: AppTheme.glow.opacity(0.85), length: 9, lineWidth: 1)
                                .padding(3)
                        }
                        .overlay(alignment: .bottomTrailing) {
                            HackerCornerBrackets(color: AppTheme.glow.opacity(0.4), length: 9, lineWidth: 1)
                                .rotationEffect(.degrees(180))
                                .padding(3)
                        }
                    }
                    .buttonStyle(BlazePulseButtonStyle())
                    .disabled(!isGameAvailable)
                    .opacity(isGameAvailable ? 1 : 0.6)
                }
            }
            .padding(16)
        }
        .background {
            ZStack {
                BlazedInterfaceBackground()

                if game != .capCut {
                    GeometryReader { proxy in
                        Image("AimSelectionWallpaper")
                            .resizable()
                            .scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                    }
                    .opacity(0.16)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                }
            }
        }
        .overlay(alignment: .center) {
            if let notice = store.activationNotice {
                VStack(spacing: 10) {
                    ProgressView()
                        .tint(AppTheme.glow)
                        .scaleEffect(0.8)
                    HackerActivationBanner(
                        title: language.text(notice.titleKey),
                        optionName: notice.optionName,
                        detail: language.text(notice.detailKey),
                        tint: AppTheme.glow
                    )
                }
                .padding(.horizontal, 16)
                .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: store.activationNotice?.id)
        .navigationTitle(language.text(game.titleKey))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarBackground(.hidden, for: .tabBar)
        .onAppear {
            isGameAvailable = game.canOpen()
        }
        .task {
            await loadPatchLibrary()
        }
        .onChange(of: store.activationNotice?.id) { _ in
            guard let notice = store.activationNotice else { return }
            AimSoundPlayer.shared.play(notice.isRestore ? .deactivated : .activated)
        }
        .alert(item: $store.alert) { alert in
            let title = Text(language.text(alert.titleKey))
            let message = Text(alert.message(language: language))
            if alert.messageKey == "patch.error.pairing_tunnel_required" {
                return Alert(
                    title: title,
                    message: message,
                    primaryButton: .default(Text(language.text("settings.open_localdevvpn"))) {
                        if let url = URL(string: "localdevvpn://") {
                            openURL(url)
                        }
                    },
                    secondaryButton: .cancel(Text(language.text("common.cancel")))
                )
            }
            return Alert(
                title: title,
                message: message,
                dismissButton: .default(Text(language.text("common.ok")))
            )
        }
    }

    // MARK: - Hàm tải patch (chạy background)
    private func loadPatchLibrary() async {
        // Chỉ tải một lần (dùng static flag)
        guard !Self.loadedGames.contains(game) else {
            // Nếu đã tải, chỉ cần reload store và tắt loading
            await MainActor.run {
                store.reload()
                isLoading = false
            }
            return
        }

        // Bắt đầu loading
        await MainActor.run {
            isLoading = true
            loadError = nil
        }

        // Chạy tác vụ nặng trong background
        await Task.detached(priority: .userInitiated) {
            do {
                // Gọi các hàm install (có thể là đồng bộ, nhưng chạy ở background)
                // Nếu các hàm này throw, catch sẽ bắt
                try await withCheckedThrowingContinuation { continuation in
                    DispatchQueue.global(qos: .userInitiated).async {
                        // Thực hiện cài đặt
                        for patch in game.bundledPatches {
                            if patch.resourceName.hasSuffix(".3105") {
                                PatchProjectLibrary.installBundledFileIfNeeded(
                                    filename: patch.resourceName,
                                    projectName: patch.projectName,
                                    password: patch.password
                                )
                            } else {
                                PatchProjectLibrary.installBundledPackageIfNeeded(
                                    resourceName: patch.resourceName,
                                    projectName: patch.projectName,
                                    password: patch.password
                                )
                            }
                        }

                        // Sau khi cài xong, reload store
                        DispatchQueue.main.async {
                            store.reload()
                            // Đánh dấu đã load
                            Self.loadedGames.insert(game)
                            continuation.resume()
                        }
                    }
                }
                // Cập nhật UI: tắt loading
                await MainActor.run {
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    loadError = "Failed to load patches: \(error.localizedDescription)"
                    isLoading = false
                }
            }
        }.value // chờ task hoàn thành
    }

    // Static flag để chỉ load một lần
    private static var loadedGames: Set<FreeFireGame> = []
}

// MARK: - FreeFireArtwork
private struct FreeFireArtwork: View {
    let game: FreeFireGame
    let size: CGFloat

    var body: some View {
        Image(game == .capCut ? "CapCutPro" : (game.artworkName.isEmpty ? "BlazedXLogo" : game.artworkName))
            .resizable()
            .scaledToFill()
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.2, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
                .stroke(AppTheme.glow.opacity(0.55), lineWidth: 1)
        )
    }

}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(AppState())
            .environment(\.appLanguage, .english)
            .previewDevice(PreviewDevice(rawValue: "iPhone 14"))
            .previewDisplayName("iPhone 14")
    }
}
#endif
