import SwiftUI
import StoreKit

/// Below the plans, for anyone who wants the whole story: how the free
/// week works, free vs Plus, Sova's promise, and the small print Apple asks
/// every subscription to show.
struct PlusDetails: View {
    let trial: Product.SubscriptionOffer?
    let store: PlusStore

    /// Restores and says so when there's nothing to restore.
    let onRestore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            if let trial { timeline(trial) }
            comparison
            promise
            smallPrint
        }
    }

    // MARK: Free week

    private func timeline(_ trial: Product.SubscriptionOffer) -> some View {
        let days = PlusStore.days(in: trial.period)
        return VStack(alignment: .leading, spacing: 10) {
            EditorHeading(title: String(localized: "How the free trial works"))
            VStack(spacing: 8) {
                step(symbol: "lock.open.fill", tone: .yellow, day: String(localized: "Today"),
                     text: String(localized: "Everything in Plus unlocks. Nothing to pay."))
                if days > 2 {
                    step(symbol: "bell.fill", tone: .lilac, day: String(localized: "Day \(days - 2)"),
                         text: String(localized: "We'll remind you the trial is ending."))
                }
                step(symbol: "star.fill", tone: .mint, day: String(localized: "Day \(days)"),
                     text: String(localized: "Your yearly plan starts. Cancel anytime before, and you won't pay."))
            }
        }
    }

    private func step(symbol: String, tone: StickerTone, day: String, text: String) -> some View {
        HStack(spacing: 12) {
            CardIcon(symbol: symbol, tone: tone)
            VStack(alignment: .leading, spacing: 1) {
                Text(day)
                    .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                    .tracking(-0.4)
                    .foregroundStyle(Color.ink)
                Text(text)
                    .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(Color.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .cardBackground()
        .accessibilityElement(children: .combine)
    }

    // MARK: Free vs Plus

    private static let column: CGFloat = 64

    /// A small table whose Plus column is one yellow block.
    private var comparison: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorHeading(title: String(localized: "Free or Plus"))
            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    Spacer()
                    Text("Free").frame(width: Self.column).foregroundStyle(Color.inkSecondary)
                    Text("Plus").frame(width: Self.column).foregroundStyle(Color.navy)
                }
                .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(minHeight: 40)
                .accessibilityHidden(true)
                row(String(localized: "Tasks"), free: .endless, plus: .endless)
                row(String(localized: "Rituals"), free: .count(PlusGate.freeRituals), plus: .endless)
                row(String(localized: "Active goals"), free: .count(PlusGate.freeGoals), plus: .endless)
                row(String(localized: "Widgets and Siri"), free: .yes, plus: .yes)
                row(String(localized: "iCloud sync"), free: .no, plus: .yes)
                row(String(localized: "App icons"), free: .count(1), plus: .count(7))
            }
            .padding(.bottom, 6)
            .background(alignment: .trailing) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(StickerTone.yellow.fill)
                    .frame(width: Self.column)
            }
            .padding(.leading, 16)
            .padding([.trailing, .vertical], 8)
            .cardBackground()
        }
    }

    private enum Value {
        case endless, yes, no, count(Int)

        var spoken: String {
            switch self {
            case .endless: String(localized: "unlimited")
            case .yes: String(localized: "yes")
            case .no: String(localized: "no")
            case .count(let number): "\(number)"
            }
        }
    }

    private func row(_ title: String, free: Value, plus: Value) -> some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.allo(size: 16, weight: .heavy, relativeTo: .headline))
                .tracking(-0.3)
                .foregroundStyle(Color.ink)
            Spacer(minLength: 4)
            mark(free).foregroundStyle(Color.inkSecondary).frame(width: Self.column)
            mark(plus).foregroundStyle(Color.navy).frame(width: Self.column)
        }
        .frame(minHeight: 40)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(String(localized: "Free")) \(free.spoken), \(String(localized: "Plus")) \(plus.spoken)")
    }

    @ViewBuilder
    private func mark(_ value: Value) -> some View {
        switch value {
        case .endless: Image(systemName: "infinity").font(.system(size: 17, weight: .bold))
        case .yes: Image(systemName: "checkmark").font(.system(size: 14, weight: .black))
        case .no: Image(systemName: "minus").font(.system(size: 14, weight: .bold)).opacity(0.6)
        case .count(let number): Text("\(number)").font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
        }
    }

    // MARK: Promise

    private var promise: some View {
        HeadlineLines(text: String(localized: "No ads.\nNo tracking.\nNo account."), size: 34)
            .foregroundStyle(Color.navy)
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 142, alignment: .topLeading)
            .background(alignment: .bottomTrailing) {
                PosterOwl(size: 104, tone: .mint, happy: true)
                    .offset(x: -18, y: 34)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .background(StickerTone.mint.fill)
            .clipShape(.rect(cornerRadius: Radius.hero, style: .continuous))
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    // MARK: Small print (App Store Guideline 3.1.2)

    private var smallPrint: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(terms)
                .font(.allo(size: 13, weight: .medium, relativeTo: .footnote))
                .foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 18) {
                Link(String(localized: "Terms of Use"), destination: Links.terms)
                Link(String(localized: "Privacy Policy"), destination: Links.privacy)
                Button(String(localized: "Restore"), action: onRestore)
                    .disabled(store.isPurchasing)
            }
            .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
            .foregroundStyle(Color.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(minHeight: 44)
        }
        .padding(.horizontal, 4)
    }

    private var terms: String {
        var lines: [String] = []
        if let yearly = store.yearlyProduct, let monthly = store.monthlyProduct {
            lines.append(String(localized: "Sova Plus Yearly (\(yearly.displayPrice) a year) and Monthly (\(monthly.displayPrice) a month) are auto-renewing subscriptions."))
        }
        if trial != nil {
            lines.append(String(localized: "The free trial turns into the yearly plan when it ends, unless you cancel before."))
        }
        lines.append(String(localized: "Payment is charged to your Apple Account. A subscription renews automatically unless it's cancelled at least 24 hours before the end of the current period. Manage or cancel it anytime in Settings > Apple Account > Subscriptions."))
        if let lifetime = store.lifetimeProduct {
            lines.append(String(localized: "Lifetime (\(lifetime.displayPrice)) is a single payment, not a subscription."))
        }
        return lines.joined(separator: " ")
    }
}
