import SwiftUI
import SwiftData
import UserNotifications
import StoreKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview
    @Environment(PlusStore.self) private var store

    @AppStorage("userName") private var userName = ""
    @AppStorage("theme") private var themeRaw = SovaTheme.ember.rawValue
    @AppStorage("appearance") private var appearanceRaw = Appearance.system.rawValue
    @AppStorage("soundsOn") private var soundsOn = true
    @AppStorage("hasOnboarded") private var hasOnboarded = true
    @AppStorage("morningReminderOn") private var morningOn = false
    @AppStorage("morningReminderMinutes") private var morningMinutes = 8 * 60
    @AppStorage("eveningReminderOn") private var eveningOn = false
    @AppStorage("eveningReminderMinutes") private var eveningMinutes = 21 * 60
    @AppStorage(SovaSettings.Key.weekStart, store: SovaSettings.shared) private var weekStart = 0
    @AppStorage(SovaSettings.Key.alertOffset, store: SovaSettings.shared) private var alertOffset = 0
    @AppStorage(SovaSettings.Key.badgeOverdue, store: SovaSettings.shared) private var badgeOverdue = true
    @AppStorage(SovaSettings.Key.haptics) private var hapticsOn = true
    @AppStorage(SovaSettings.Key.iCloudSync, store: SovaSettings.shared) private var iCloudSync = false
    @State private var showSyncNote = false

    @State private var notificationsDenied = false
    @State private var confirmErase = false
    @State private var plusReason: PlusReason?
    @State private var showManage = false
    @State private var iconName: String? = UIApplication.shared.alternateIconName
    @State private var backupURL: URL?
    @State private var versionTaps = 0
    @State private var secret = 0
    @Query private var allTasks: [TaskItem]
    @Query private var allRoutines: [Routine]

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                poster
                VStack(alignment: .leading, spacing: 30) {
                    plusCard
                    nameGroup
                    remindersGroup
                    lookGroup
                    tasksGroup
                    feelGroup
                    dataGroup
                    helpGroup
                }
                .readableColumn()
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 40)
                ending
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .posterPage(Harmony.lilac.bg)
        .safeAreaInset(edge: .top, spacing: 0) { bar }
        .tint(Color.ink)
        .sheet(item: $plusReason) { PlusView(reason: $0) }
        .alert(iCloudSync ? "iCloud sync is on" : "iCloud sync is off", isPresented: $showSyncNote) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("It takes effect the next time you open Sova.")
        }
        .manageSubscriptionsSheet(isPresented: $showManage)
        .confirmationDialog("Erase everything?", isPresented: $confirmErase, titleVisibility: .visible) {
            Button("Erase All Data", role: .destructive, action: eraseAll)
        } message: {
            Text("All tasks, goals and rituals will be deleted. This can’t be undone.")
        }
        .onChange(of: morningOn) { applyReminders() }
        .onChange(of: eveningOn) { applyReminders() }
        .onChange(of: morningMinutes) { applyReminders() }
        .onChange(of: eveningMinutes) { applyReminders() }
        .task {
            await refreshPermission()
            backupURL = try? Backup.write(from: context)
        }
    }

    // MARK: The poster

    /// Stays put while the page scrolls, so closing is always one tap.
    private var bar: some View {
        HStack {
            Text("Settings")
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Color.navy)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            CircleAction(symbol: "xmark", label: String(localized: "Close"), inverted: false) { dismiss() }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 4)
        .frame(maxWidth: ReadableLayout.readable + 32)
        .frame(maxWidth: .infinity)
        .background(Harmony.lilac.bg.ignoresSafeArea(edges: .top))
    }

    /// You and Sova at a glance: your name, a few numbers, and the owl beside
    /// the app icon you picked.
    private var poster: some View {
        let done = allTasks.filter(\.isDone).count
        let streak = allRoutines.map(\.streak).max() ?? 0
        let name = userName.trimmingCharacters(in: .whitespaces)
        var facts: [String] = [done == 1 ? String(localized: "1 task done") : String(localized: "\(done) tasks done")]
        if streak > 1 { facts.append(String(localized: "\(streak)-day streak")) }
        return VStack(alignment: .leading, spacing: 4) {
            Text(name.isEmpty ? String(localized: "Hi there.") : String(localized: "Hi, \(name)."))
                .font(.hero(50, weight: .heavy))
                .tracking(-2.3)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(Color.navy)
            Text(facts.joined(separator: " · "))
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Harmony.lilac.mute)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 92 + Radius.sheet)
        .frame(maxWidth: ReadableLayout.readable + 32, alignment: .leading)
        .overlay(alignment: .bottom) {
            HStack(alignment: .bottom, spacing: -4) {
                Image(iconPreview)
                    .resizable()
                    .frame(width: 84, height: 84)
                    .clipShape(.rect(cornerRadius: 20, style: .continuous))
                    .rotationEffect(.degrees(-7))
                    .id(iconPreview)
                    .transition(.offset(y: 100))
                Thing(symbol: "slider.horizontal.3", tone: .orange, width: 66)
                    .rotationEffect(.degrees(6))
                Spacer(minLength: 0)
                PosterOwl(size: 116, tone: .lilac, happy: streak > 1).offset(y: 36)
            }
            .padding(.leading, 26)
            .padding(.trailing, 14)
            .offset(y: 24 - Radius.sheet)
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
        .background(Harmony.lilac.bg)
        .overlay(alignment: .bottom) { SheetEdge() }
        .clipped()
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: iconName)
    }

    /// The end of the page: the owl under the version, and its secret.
    private var ending: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 2) {
                Text(secret > 0 ? String(localized: "You found the owl's office.") : String(localized: "That's everything."))
                    .font(.hero(26, weight: .heavy))
                    .tracking(-1)
                Button {
                    versionTaps += 1
                    Haptics.pop(0.4)
                    if versionTaps == 7 {
                        versionTaps = 0
                        secret += 1
                        Haptics.owl()
                        Haptics.celebrate()
                    }
                } label: {
                    Text(versionTaps >= 3 ? String(localized: "\(7 - versionTaps) more…") : String(localized: "Version \(version)"))
                        .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                        .opacity(0.8)
                        .contentTransition(.numericText())
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(Color.navy)
            .padding(.top, 30)
            .frame(maxWidth: .infinity)
            OwlMark(size: 170, happy: secret > 0 || versionTaps > 0, celebrate: secret)
                .overlay { SparkleBurst(trigger: secret, radius: CGSize(width: 150, height: 110), count: 14) }
                .padding(.top, 126)
        }
        .frame(height: 236, alignment: .top)
        .frame(maxWidth: .infinity)
        .clipped()
        .background(Harmony.lilac.bg, in: UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet,
                                                               style: .continuous))
        // The color carries on under the home indicator and past the end.
        .background(alignment: .bottom) { Harmony.lilac.bg.frame(height: 600).offset(y: 560) }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: versionTaps)
    }

    // MARK: Plus

    private var plusCard: some View {
        Button {
            if store.isLifetime { return }
            if store.isPlus { showManage = true } else { plusReason = .general }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.isLifetime ? String(localized: "Yours for life") : store.isPlus ? String(localized: "Active") : String(localized: "Go further"))
                    .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                Text("Sova Plus")
                    .font(.hero(32, weight: .heavy))
                    .tracking(-1.4)
                Text(store.isPlus ? String(localized: "Thank you for keeping the owl fed.")
                                  : String(localized: "Unlimited rituals and goals, iCloud sync and app icons."))
                    .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                    .opacity(0.8)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if !store.isLifetime {
                    Text(store.isPlus ? String(localized: "Manage") : String(localized: "See Plus"))
                        .font(.allo(size: 16, weight: .heavy, relativeTo: .headline))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 44)
                        .background(Color.navy, in: .capsule)
                        .padding(.top, 12)
                }
            }
            .foregroundStyle(Color.navy)
            .padding(20)
            .padding(.trailing, 112)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(alignment: .bottomTrailing) {
                // The owl in its crown.
                Image("badge-hundred-art").resizable().scaledToFit().frame(width: 136).offset(x: -2, y: 40)
                    .accessibilityHidden(true)
            }
            .background(Harmony.pink.bg)
            .clipShape(.rect(cornerRadius: Radius.hero, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
    }

    private var syncBinding: Binding<Bool> {
        Binding(
            get: { iCloudSync && store.isPlus },
            set: { on in
                if on && !store.isPlus { plusReason = .sync; return }
                iCloudSync = on
                showSyncNote = true
            }
        )
    }

    // MARK: Groups

    private var nameGroup: some View {
        SettingsGroup(String(localized: "Your name")) {
            BigField(placeholder: String(localized: "Your name"), text: $userName, size: 26,
                     contentType: .givenName, autofocus: false, onSubmit: {})
        }
    }

    private var remindersGroup: some View {
        SettingsGroup(String(localized: "Reminders"),
                      footer: notificationsDenied ? nil : String(localized: "Two quiet notes a day, at the times you choose. Nothing else.")) {
            if notificationsDenied {
                SettingsButton(String(localized: "Turn on in iPhone Settings"), symbol: "bell.slash.fill", tone: .orange,
                               detail: String(localized: "Notifications are off for Sova.")) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
            }
            ReminderCard(title: String(localized: "Morning plan"), symbol: "sun.max.fill", tone: .yellow,
                         isOn: $morningOn, time: timeBinding($morningMinutes))
            ReminderCard(title: String(localized: "Evening check-in"), symbol: "moon.fill", tone: .lilac,
                         isOn: $eveningOn, time: timeBinding($eveningMinutes))
        }
    }

    private var lookGroup: some View {
        SettingsGroup(String(localized: "Look")) {
            AppearanceTiles(selection: $appearanceRaw)
            iconPicker
        }
    }

    private var tasksGroup: some View {
        SettingsGroup(String(localized: "Tasks")) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Color of new tasks")
                    .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                    .tracking(-0.4)
                    .foregroundStyle(Color.ink)
                TonePicker(selection: themeBinding, choices: SovaTheme.allCases.map(\.accent))
            }
            .padding(14)
            .cardBackground()
            SettingsRow(String(localized: "Alert me"), symbol: "bell.fill", tone: .yellow) {
                Picker(String(localized: "Alert me"), selection: $alertOffset) {
                    Text("At the time").tag(0)
                    Text("5 min before").tag(5)
                    Text("15 min before").tag(15)
                    Text("30 min before").tag(30)
                    Text("1 hour before").tag(60)
                }
                .labelsHidden()
            }
            .onChange(of: alertOffset) { Task { await TaskAlerts.resync(in: context) } }
            SettingsRow(String(localized: "Week starts on"), symbol: "calendar", tone: .cyan) {
                Picker(String(localized: "Week starts on"), selection: $weekStart) {
                    Text("System").tag(0)
                    Text("Sunday").tag(1)
                    Text("Monday").tag(2)
                }
                .labelsHidden()
            }
            SettingsToggle(String(localized: "Overdue count on icon"), symbol: "app.badge.fill", tone: .pink, isOn: $badgeOverdue)
                .onChange(of: badgeOverdue) { SovaRefresh.updateBadge(context) }
        }
    }

    private var feelGroup: some View {
        SettingsGroup(String(localized: "Sound and touch"), footer: String(localized: "Sounds follow your silent switch.")) {
            SettingsToggle(String(localized: "Little sounds"), symbol: "speaker.wave.2.fill", tone: .mint, isOn: $soundsOn)
                .onChange(of: soundsOn) { if soundsOn { Sounds.play(.tick) } }
            SettingsToggle(String(localized: "Haptics"), symbol: "hand.tap.fill", tone: .orange, isOn: $hapticsOn)
                .onChange(of: hapticsOn) { if hapticsOn { Haptics.pop(0.7) } }
        }
    }

    private var dataGroup: some View {
        SettingsGroup(String(localized: "Your data"),
                      footer: iCloudSync && store.isPlus ? String(localized: "Synced privately through your own iCloud. Erasing clears it everywhere.")
                                                         : String(localized: "Everything you add stays on this iPhone.")) {
            SettingsToggle(String(localized: "Sync with iCloud"), symbol: "icloud.fill", tone: .cyan,
                           locked: !store.isPlus, isOn: syncBinding)
            if let backupURL {
                ShareLink(item: backupURL) {
                    SettingsRow(String(localized: "Export a backup"), symbol: "square.and.arrow.up", tone: .mint,
                                detail: String(localized: "A readable file of everything")) { SettingsChevron() }
                }
                .buttonStyle(.pressable)
            } else {
                SettingsRow(String(localized: "Preparing backup…"), symbol: "hourglass", tone: .mint) { EmptyView() }
            }
            SettingsButton(String(localized: "Erase all data"), symbol: "trash.fill", tone: .pink, titleColor: .ember) {
                confirmErase = true
            }
        }
    }

    private var helpGroup: some View {
        SettingsGroup(String(localized: "Help")) {
            SettingsButton(String(localized: "Help and feedback"), symbol: "envelope.fill", tone: .cyan) {
                if Links.hasSupportEmail, let mail = URL(string: "mailto:\(Links.supportEmail)?subject=Sova%20feedback") {
                    openURL(mail)
                } else {
                    openURL(Links.support)
                }
            }
            SettingsButton(String(localized: "Rate Sova"), symbol: "star.fill", tone: .yellow) {
                if let url = Links.writeReview { openURL(url) } else { requestReview() }
            }
            SettingsButton(String(localized: "Replay the welcome"), symbol: "hand.wave.fill", tone: .orange) {
                dismiss()
                withAnimation(.smooth(duration: 0.6)) { hasOnboarded = false }
            }
            SettingsButton(String(localized: "Restore purchases"), symbol: "arrow.clockwise", tone: .lime) {
                Task { await store.restore() }
            }
            SettingsButton(String(localized: "Privacy policy"), symbol: "hand.raised.fill", tone: .lilac) { openURL(Links.privacy) }
            SettingsButton(String(localized: "Terms of use"), symbol: "doc.text.fill", tone: .lilac) { openURL(Links.terms) }
        }
    }

    private var themeBinding: Binding<Accent> {
        Binding(
            get: { (SovaTheme(rawValue: themeRaw) ?? .ember).accent },
            set: { accent in
                if let theme = SovaTheme.allCases.first(where: { $0.accent == accent }) { themeRaw = theme.rawValue }
            }
        )
    }

    // MARK: App icon

    private static let icons: [(name: String?, preview: String, title: String)] = [
        (nil, "IconPreview-Default", String(localized: "Sova")),
        ("AppIcon-Indigo", "IconPreview-Indigo", String(localized: "Sunny")),
        ("AppIcon-NightOwl", "IconPreview-NightOwl", String(localized: "Night Owl")),
        ("AppIcon-Shades", "IconPreview-Shades", String(localized: "Shades")),
        ("AppIcon-Scholar", "IconPreview-Scholar", String(localized: "Scholar")),
        ("AppIcon-Party", "IconPreview-Party", String(localized: "Party")),
        ("AppIcon-Royal", "IconPreview-Royal", String(localized: "Royal")),
    ]

    private var iconPreview: String {
        Self.icons.first { $0.name == iconName }?.preview ?? "IconPreview-Default"
    }

    private var iconPicker: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("App icon")
                .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                .tracking(-0.4)
                .foregroundStyle(Color.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 16) {
                ForEach(Self.icons, id: \.preview) { icon in
                    iconTile(name: icon.name, preview: icon.preview, title: icon.title)
                }
            }
        }
        .padding(14)
        .cardBackground()
    }

    private func iconTile(name: String?, preview: String, title: String) -> some View {
        let selected: Bool = iconName == name
        let locked: Bool = name != nil && !store.isPlus
        return Button {
            guard !selected else { return }
            if locked { plusReason = .icons; return }
            UIApplication.shared.setAlternateIconName(name) { error in
                if error == nil { iconName = name }
            }
        } label: {
            VStack(spacing: 7) {
                Image(preview)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 66)
                    .clipShape(.rect(cornerRadius: 15, style: .continuous))
                    .overlay(alignment: .bottomTrailing) {
                        if locked || selected {
                            Image(systemName: selected ? "checkmark" : "lock.fill")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(selected ? StickerTone.mint.deep : StickerTone.indigo.deep)
                                .frame(width: 26, height: 26)
                                .background(selected ? StickerTone.mint.fill : StickerTone.indigo.fill, in: .circle)
                                .offset(x: 6, y: 6)
                        }
                    }
                Text(title)
                    .font(.allo(size: 13, weight: .heavy, relativeTo: .caption))
                    .foregroundStyle(selected ? Color.ink : Color.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(title)
        .accessibilityValue(locked ? String(localized: "Sova Plus") : "")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Reminders and data

    private func timeBinding(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { Reminders.time(hour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60) },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                minutes.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }

    private func applyReminders() {
        let morning = morningOn ? Reminders.time(hour: morningMinutes / 60, minute: morningMinutes % 60) : nil
        let evening = eveningOn ? Reminders.time(hour: eveningMinutes / 60, minute: eveningMinutes % 60) : nil
        guard morning != nil || evening != nil else {
            Reminders.schedule(morning: nil, evening: nil)
            return
        }
        Task {
            let granted = await Reminders.enable(morning: morning, evening: evening)
            if !granted {
                morningOn = false
                eveningOn = false
                notificationsDenied = true
            }
        }
    }

    private func refreshPermission() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationsDenied = settings.authorizationStatus == .denied
    }

    private func eraseAll() {
        try? context.delete(model: TaskItem.self)
        try? context.delete(model: Milestone.self)
        try? context.delete(model: Goal.self)
        try? context.delete(model: Routine.self)
        try? context.save()
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix("sova.task.") || $0.hasPrefix("sova.ritual.") }
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
        SovaRefresh.changed(context)
    }
}

// MARK: - Pieces

/// A heading, its cards, and a quiet line under them.
struct SettingsGroup<Content: View>: View {
    let title: String
    let footer: String?
    let content: Content

    init(_ title: String, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            EditorHeading(title: title).padding(.bottom, 4)
            content
            if let footer { EditorNote(footer).padding(.top, 2) }
        }
    }
}

/// One setting as its own card: a colored square, its name, and a control.
struct SettingsRow<Control: View>: View {
    let title: String
    let symbol: String
    let tone: StickerTone
    let detail: String?
    let locked: Bool
    let titleColor: Color
    let control: Control

    init(_ title: String, symbol: String, tone: StickerTone, detail: String? = nil, locked: Bool = false,
         titleColor: Color = .ink, @ViewBuilder control: () -> Control) {
        self.title = title
        self.symbol = symbol
        self.tone = tone
        self.detail = detail
        self.locked = locked
        self.titleColor = titleColor
        self.control = control()
    }

    var body: some View {
        HStack(spacing: 12) {
            CardIcon(symbol: symbol, tone: tone)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                    .tracking(-0.4)
                    .foregroundStyle(titleColor)
                if let detail {
                    Text(detail)
                        .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(Color.inkSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            if locked {
                Text("Plus")
                    .font(.allo(size: 13, weight: .heavy, relativeTo: .caption))
                    .foregroundStyle(Color.navy)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(StickerTone.pink.fill, in: .capsule)
            }
            Spacer(minLength: 4)
            control
        }
        .padding(.leading, 14)
        .padding(.trailing, 16)
        .padding(.vertical, 9)
        .frame(minHeight: 62)
        .cardBackground()
        .contentShape(.rect)
    }
}

struct SettingsToggle: View {
    let title: String
    let symbol: String
    let tone: StickerTone
    let locked: Bool
    @Binding var isOn: Bool

    init(_ title: String, symbol: String, tone: StickerTone, locked: Bool = false, isOn: Binding<Bool>) {
        self.title = title
        self.symbol = symbol
        self.tone = tone
        self.locked = locked
        self._isOn = isOn
    }

    var body: some View {
        SettingsRow(title, symbol: symbol, tone: tone, locked: locked) {
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .tint(StickerTone.mint.fill)
        }
    }
}

struct SettingsButton: View {
    let title: String
    let symbol: String
    let tone: StickerTone
    let detail: String?
    let titleColor: Color
    let action: () -> Void

    init(_ title: String, symbol: String, tone: StickerTone, detail: String? = nil, titleColor: Color = .ink,
         action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.tone = tone
        self.detail = detail
        self.titleColor = titleColor
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            SettingsRow(title, symbol: symbol, tone: tone, detail: detail, titleColor: titleColor) { SettingsChevron() }
        }
        .buttonStyle(.pressable)
    }
}

struct SettingsChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .heavy))
            .foregroundStyle(Color.inkTertiary)
            .accessibilityHidden(true)
    }
}

/// System, Light or Dark, as three little Todays.
private struct AppearanceTiles: View {
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Appearance.allCases) { option in
                let on: Bool = selection == option.rawValue
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selection = option.rawValue }
                } label: {
                    VStack(spacing: 0) {
                        preview(option)
                            .frame(height: 96)
                            .clipShape(.rect(cornerRadius: 16, style: .continuous))
                            .padding(6)
                        Text(option.name)
                            .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                            .foregroundStyle(on ? Color.inkInverse : Color.ink)
                            .frame(minHeight: 34)
                            .padding(.bottom, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .background(on ? Color.ink : Color.surface, in: .rect(cornerRadius: Radius.tile, style: .continuous))
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(option.name)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sovaFeedback(.selection, trigger: selection)
    }

    @ViewBuilder
    private func preview(_ option: Appearance) -> some View {
        let light = mini(paper: Color(hex: 0xE6F3FE), card: .white)
        let dark = mini(paper: Color(hex: 0x0A1C38), card: Color(hex: 0x24427A))
        switch option.rawValue {
        case Appearance.light.rawValue: light
        case Appearance.dark.rawValue: dark
        default:
            HStack(spacing: 0) {
                light
                dark
            }
        }
    }

    /// A tiny Today: the poster, the owl over the sheet, and two cards.
    private func mini(paper: Color, card: Color) -> some View {
        ZStack(alignment: .bottom) {
            Harmony.sky.bg
            Circle().fill(Color.owlBody).frame(width: 26, height: 26)
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.top, 24)
            VStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 5, style: .continuous).fill(card).frame(height: 13)
                RoundedRectangle(cornerRadius: 5, style: .continuous).fill(StickerTone.yellow.fill).frame(height: 13)
            }
            .padding(.horizontal, 7)
            .padding(.top, 9)
            .frame(height: 57, alignment: .top)
            .background(paper, in: UnevenRoundedRectangle(topLeadingRadius: 11, topTrailingRadius: 11, style: .continuous))
        }
    }
}
