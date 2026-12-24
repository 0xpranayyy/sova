import SwiftUI
import StoreKit

/// The Sova Plus paywall, as a pink poster with a sheet over it. What you'd
/// want to know first comes first: what Plus gives, the three plans with
/// real prices, and one button.
/// The details and the small print follow for anyone who scrolls.
struct PlusView: View {
    var reason: PlusReason = .general

    @Environment(PlusStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.purchase) private var purchase
    @State private var plan: PlusPlan = .yearly
    /// Only promise the free week to someone who can still get it.
    @State private var trialEligible = false
    @State private var cheers = 0
    @State private var celebrating = false
    @State private var nothingToRestore = false
    @State private var arrived = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private var trial: Product.SubscriptionOffer? { trialEligible ? store.trialOffer : nil }

    private var selectedProduct: Product? {
        switch plan {
        case .yearly: store.yearlyProduct
        case .monthly: store.monthlyProduct
        case .lifetime: store.lifetimeProduct
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                poster
                VStack(alignment: .leading, spacing: 30) {
                    plans
                    PlusDetails(trial: trial, store: store) { Task { await restore() } }
                }
                .readableColumn(560)
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 28)
            }
        }
        .scrollIndicators(.hidden)
        .posterPage(Harmony.pink.bg)
        .safeAreaInset(edge: .top, spacing: 0) { bar }
        .safeAreaInset(edge: .bottom, spacing: 0) { buyBar }
        .tint(Color.ink)
        .alert(String(localized: "Nothing to restore"), isPresented: $nothingToRestore) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text("We couldn't find a Sova Plus purchase on this Apple Account.")
        }
        // Restoring an earlier purchase, or one approved later: close.
        .onChange(of: store.isPlus) { _, plus in if plus && !celebrating { dismiss() } }
        .task {
            if store.productsState != .loaded { await store.loadProducts() }
            trialEligible = await store.isEligibleForTrial()
        }
        .task {
            // What you get walks up beside the owl.
            try? await Task.sleep(for: .milliseconds(250))
            arrived = true
        }
    }

    // MARK: The poster

    /// Stays put while the page scrolls, so closing is always one tap.
    private var bar: some View {
        HStack {
            Text("Sova Plus")
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            CircleAction(symbol: "xmark", label: String(localized: "Close"), inverted: false) { dismiss() }
        }
        .foregroundStyle(Color.navy)
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 4)
        .frame(maxWidth: ReadableLayout.readable + 32)
        .frame(maxWidth: .infinity)
        .background(Harmony.pink.bg.ignoresSafeArea(edges: .top))
    }

    private var poster: some View {
        VStack(alignment: .leading, spacing: 6) {
            HeadlineLines(text: celebrating && cheers > 0 ? String(localized: "Welcome\nto Plus.") : reason.headline, size: 50)
                .foregroundStyle(Color.navy)
                .contentTransition(.opacity)
            Text(reason.line)
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Harmony.pink.mute)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 108 + Radius.sheet)
        .frame(maxWidth: ReadableLayout.readable + 32, alignment: .leading)
        .overlay(alignment: .bottom) { crowd }
        .frame(maxWidth: .infinity)
        .background(Harmony.pink.bg)
        .overlay(alignment: .bottom) { SheetEdge() }
        .clipped()
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .animation(.smooth(duration: 0.3), value: cheers)
    }

    /// What Plus gives, standing behind the sheet with the crowned owl. The
    /// thing you came for stands first.
    private var crowd: some View {
        HStack(alignment: .bottom, spacing: -6) {
            ForEach(Array(gifts.enumerated()), id: \.element) { index, gift in
                giftView(gift)
                    .rotationEffect(.degrees(index.isMultiple(of: 2) ? -7 : 6))
                    .offset(y: arrived || reduceMotion ? 0 : 110)
                    .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.7).delay(Double(index) * 0.08), value: arrived)
            }
            Spacer(minLength: 0)
            Image("badge-hundred-art")
                .resizable()
                .scaledToFit()
                .frame(width: 124)
                .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 130, height: 100)) }
                .offset(y: cheers > 0 && !reduceMotion ? -4 : 12)
                .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.5), value: cheers)
        }
        .padding(.leading, 26)
        .padding(.trailing, 10)
        .offset(y: 26 - Radius.sheet)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private enum Gift: Hashable { case unlimited, sync, icon }

    private var gifts: [Gift] {
        switch reason {
        case .general, .rituals, .goals: [.unlimited, .sync, .icon]
        case .sync: [.sync, .unlimited, .icon]
        case .icons: [.icon, .unlimited, .sync]
        }
    }

    @ViewBuilder
    private func giftView(_ gift: Gift) -> some View {
        switch gift {
        case .unlimited: Thing(symbol: "infinity", tone: .mint, width: 66)
        case .sync: Thing(symbol: "icloud.fill", tone: .cyan, width: 66)
        case .icon:
            // Square, so it stands on the same line as the taller cards.
            Image("IconPreview-Shades")
                .resizable()
                .frame(width: 80, height: 80)
                .clipShape(.rect(cornerRadius: 19, style: .continuous))
        }
    }

    // MARK: Plans

    @ViewBuilder
    private var plans: some View {
        switch store.productsState {
        case .loading:
            VStack(spacing: 8) {
                PlanCard.placeholder(wide: true)
                pair { PlanCard.placeholder(wide: false); PlanCard.placeholder(wide: false) }
            }
            .accessibilityLabel(String(localized: "Loading plans"))
        case .failed:
            VStack(alignment: .leading, spacing: 6) {
                Text("Couldn't reach the App Store.")
                    .font(.hero(24, weight: .heavy))
                    .tracking(-0.9)
                    .foregroundStyle(Color.ink)
                Text("Check your connection and try again.")
                    .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Color.inkSecondary)
                Button(String(localized: "Try again")) { Task { await store.loadProducts() } }
                    .buttonStyle(.inkCompact)
                    .padding(.top, 10)
            }
            .surface(cornerRadius: Radius.card, padding: 20)
        case .loaded:
            VStack(spacing: 8) {
                if let yearly = store.yearlyProduct {
                    PlanCard(title: String(localized: "Yearly"),
                             detail: String(localized: "Just \(store.monthlyEquivalent(of: yearly)) a month"),
                             price: yearly.displayPrice, per: String(localized: "a year"),
                             notes: [trial.map { String(localized: "\(PlusStore.describe($0.period)) free") },
                                     store.yearlySavingsPercent.map { String(localized: "Save \($0)%") }].compactMap { $0 },
                             wide: true, selected: plan == .yearly) { pick(.yearly) }
                }
                pair {
                    if let monthly = store.monthlyProduct {
                        PlanCard(title: String(localized: "Monthly"),
                                 detail: String(localized: "Cancel anytime"),
                                 price: monthly.displayPrice, per: String(localized: "a month"),
                                 selected: plan == .monthly) { pick(.monthly) }
                    }
                    if let lifetime = store.lifetimeProduct {
                        PlanCard(title: String(localized: "Lifetime"),
                                 detail: String(localized: "Yours to keep"),
                                 price: lifetime.displayPrice, per: String(localized: "once"),
                                 selected: plan == .lifetime) { pick(.lifetime) }
                    }
                }
            }
            .disabled(store.isPurchasing)
            .sovaFeedback(.selection, trigger: plan)
            .onAppear(perform: pickAvailablePlan)
        }
    }

    /// Two plans side by side, or stacked when the text is large.
    @ViewBuilder
    private func pair<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: 8) { content() }
        } else {
            HStack(spacing: 8) { content() }.fixedSize(horizontal: false, vertical: true)
        }
    }

    private func pick(_ newPlan: PlusPlan) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { plan = newPlan }
    }

    /// If yearly didn't load for some reason, select a plan that did.
    private func pickAvailablePlan() {
        guard selectedProduct == nil else { return }
        if store.monthlyProduct != nil { plan = .monthly } else if store.lifetimeProduct != nil { plan = .lifetime }
    }

    // MARK: Buy bar

    private var ctaTitle: String {
        guard let product = selectedProduct else { return String(localized: "Continue") }
        switch plan {
        case .yearly:
            return trial != nil ? String(localized: "Start my free week")
                                : String(localized: "Continue · \(product.displayPrice)/year")
        case .monthly: return String(localized: "Continue · \(product.displayPrice)/month")
        case .lifetime: return String(localized: "Buy once · \(product.displayPrice)")
        }
    }

    private var ctaNote: String {
        guard let product = selectedProduct else { return " " }
        switch plan {
        case .yearly:
            if let trial {
                return String(localized: "Free for \(PlusStore.describe(trial.period)), then \(product.displayPrice)/year. Cancel anytime.")
            }
            return String(localized: "Renews yearly. Cancel anytime.")
        case .monthly: return String(localized: "Renews monthly. Cancel anytime.")
        case .lifetime: return String(localized: "One payment. No subscription.")
        }
    }

    private var buyBar: some View {
        VStack(spacing: 8) {
            Button {
                Task { await buy() }
            } label: {
                ZStack {
                    Text(ctaTitle)
                        .contentTransition(.opacity)
                        .opacity(store.isPurchasing ? 0 : 1)
                    if store.isPurchasing { ProgressView().tint(StickerTone.indigo.deep) }
                }
                .animation(.smooth(duration: 0.2), value: ctaTitle)
            }
            .buttonStyle(.big(.indigo))
            .disabled(selectedProduct == nil || store.isPurchasing || celebrating)

            Text(ctaNote)
                .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
                .animation(.smooth(duration: 0.2), value: ctaNote)
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .frame(maxWidth: .infinity)
        .background(Color.canvas.ignoresSafeArea())
    }

    // MARK: Actions

    private func buy() async {
        guard let product = selectedProduct else { return }
        celebrating = true
        if await store.buy(product, using: purchase) {
            Haptics.celebrate()
            cheers += 1
            try? await Task.sleep(for: .milliseconds(1100))
            dismiss()
        } else {
            celebrating = false
        }
    }

    private func restore() async {
        await store.restore()
        if !store.isPlus { nothingToRestore = true }
    }
}

enum PlusPlan: Hashable {
    case yearly, monthly, lifetime
}
