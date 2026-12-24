import SwiftUI

/// What a shared badge looks like: a designed image, not just the sticker.
enum BadgeShareFormat: String, CaseIterable, Identifiable {
    case story, book
    var id: String { rawValue }
    var title: String {
        switch self {
        case .story: String(localized: "New badge")
        case .book: String(localized: "My badges")
        }
    }
}

/// The share sheet: a live preview of the image, a switch between the
/// two designs, and the iOS share sheet.
struct BadgeShareSheet: View {
    let badge: Badge
    let badges: [Badge]
    let streak: Int

    @AppStorage("userName") private var userName = ""
    @State private var format: BadgeShareFormat = .story
    @State private var rendered: Image?
    @Environment(\.dismiss) private var dismiss

    private var name: String { userName.trimmingCharacters(in: .whitespaces) }

    private var message: String {
        let line = String(localized: "I just earned “\(badge.title)” in Sova 🦉")
        guard let link = Links.appPage else { return line }
        return line + " " + link.absoluteString
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Picker(String(localized: "Design"), selection: $format) {
                    ForEach(BadgeShareFormat.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)

                card
                    .environment(\.colorScheme, .light)
                    .scaleEffect(0.72)
                    .frame(width: 360 * 0.72, height: 640 * 0.72)
                    .animation(.smooth(duration: 0.3), value: format)

                Spacer(minLength: 0)

                if let rendered {
                    ShareLink(item: rendered, message: Text(message),
                              preview: SharePreview(badge.title, image: rendered)) {
                        Label(String(localized: "Share"), systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.big(.indigo))
                } else {
                    ProgressView().frame(height: 60)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background { CanvasBackground() }
            .navigationTitle(String(localized: "Share"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
            }
        }
        .task(id: format) { render() }
    }

    @ViewBuilder
    private var card: some View {
        switch format {
        case .story:
            StoryShareCard(badge: badge, name: name,
                           collected: badges.filter(\.earned).count, total: badges.count)
        case .book:
            BookShareCard(badges: badges, name: name, streak: streak)
        }
    }

    /// Draws the card at 3× (1080 × 1920) for a sharp image.
    @MainActor
    private func render() {
        let renderer = ImageRenderer(content: card.environment(\.colorScheme, .light))
        renderer.scale = 3
        if let image = renderer.uiImage { rendered = Image(uiImage: image) }
    }
}

// MARK: - The designs (drawn at 360 × 640 points)

/// The badge's own poster: its name, the owl standing behind the sheet, how
/// many you have, and an App Store tag.
struct StoryShareCard: View {
    let badge: Badge
    let name: String
    let collected: Int
    let total: Int

    var body: some View {
        let harmony = Harmony.tone(badge.tone)
        ZStack(alignment: .top) {
            harmony.bg
            ZStack {
                Circle().fill(harmony.pill).frame(width: 330, height: 330)
                BadgeOwl(badge: badge).frame(width: 288).offset(y: -112)
            }
            .position(x: 180, y: 492)
            VStack(alignment: .leading, spacing: 0) {
                ShareHeader(ink: harmony.ink)
                Text(badge.title + ".")
                    .font(.hero(50, weight: .heavy))
                    .tracking(-2.3)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.top, 20)
                Text(badge.story)
                    .font(.allo(size: 16, weight: .semibold))
                    .foregroundStyle(harmony.mute)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
            .foregroundStyle(harmony.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(22)
            VStack(alignment: .leading, spacing: 12) {
                Text(name.isEmpty ? String(localized: "\(collected) of \(total) badges collected")
                                  : String(localized: "\(name) has \(collected) of \(total) badges"))
                    .font(.allo(size: 17, weight: .heavy))
                    .tracking(-0.3)
                    .foregroundStyle(Color.navy)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 4)
                AppStoreTag(title: String(localized: "Plan your day with Sova"))
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 18)
            .background(Color.canvas, in: UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous))
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(width: 360, height: 640)
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
        .dynamicTypeSize(.large)
    }
}

/// The whole collection as cards.
struct BookShareCard: View {
    let badges: [Badge]
    let name: String
    let streak: Int

    var body: some View {
        let earned = badges.filter(\.earned).count
        VStack(alignment: .leading, spacing: 0) {
            ShareHeader(ink: Color.navy)
            Text(name.isEmpty ? String(localized: "My badges.") : String(localized: "\(name)'s badges."))
                .font(.hero(44, weight: .heavy))
                .tracking(-2)
                .foregroundStyle(Color.navy)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.top, 12)
            Text(streak > 1 ? String(localized: "\(earned) of \(badges.count) collected · \(streak)-day streak")
                            : String(localized: "\(earned) of \(badges.count) collected"))
                .font(.allo(size: 15, weight: .semibold))
                .foregroundStyle(Color.navy.opacity(0.7))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 3), spacing: 7) {
                ForEach(badges) { BadgeCard(badge: $0, height: 128) }
            }
            .padding(.top, 14)
            Spacer(minLength: 0)
            AppStoreTag(title: String(localized: "Collect them with Sova"))
        }
        .padding(18)
        .frame(width: 360, height: 640, alignment: .topLeading)
        .background(Color.canvas)
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
        .dynamicTypeSize(.large)
    }
}

// MARK: - Pieces

/// The Sova mark: the owl on its indigo tile, and the name.
private struct ShareHeader: View {
    let ink: Color

    var body: some View {
        HStack(spacing: 8) {
            SovaTile(size: 30)
            Text("Sova")
                .font(.allo(size: 18, weight: .heavy))
                .tracking(-0.4)
            Spacer()
            Text(Date.now.formatted(.dateTime.month(.abbreviated).day()))
                .font(.allo(size: 14, weight: .semibold))
        }
        .foregroundStyle(ink)
    }
}

/// The app icon, drawn: the yellow owl on indigo.
private struct SovaTile: View {
    let size: CGFloat

    var body: some View {
        OwlMark(size: size * 0.62, blinks: false, reactsToTap: false)
            .frame(width: size, height: size)
            .background(Color.owlEye, in: .rect(cornerRadius: size * 0.23, style: .continuous))
    }
}

/// "Plan your day with Sova. Free on the App Store. Get".
private struct AppStoreTag: View {
    let title: String

    var body: some View {
        HStack(spacing: 10) {
            SovaTile(size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.allo(size: 15, weight: .heavy)).tracking(-0.3)
                Text(String(localized: "Free on the App Store")).font(.allo(size: 12, weight: .semibold)).opacity(0.75)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Text(String(localized: "Get"))
                .font(.allo(size: 14, weight: .heavy))
                .foregroundStyle(Color.navy)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(StickerTone.yellow.fill, in: .capsule)
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 12)
        .frame(height: 58)
        .background(Color.navy, in: .rect(cornerRadius: 20, style: .continuous))
    }
}
