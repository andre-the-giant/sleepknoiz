import SleepknoizCore
import SwiftUI

/// The packs for sale, the bundle, previews and Restore purchases.
struct StoreSheet: View {
    let focusPackID: String?

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    private var store: StoreModel { app.store }
    private var paidPacks: [Pack] { app.catalog.packs.filter { !$0.isFree } }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.lg) {
                    header
                    if let message = store.message { MessageBanner(message: message) }
                    if !store.ownsEverything { bundleCard }
                    ForEach(paidPacks) { pack in
                        PackCard(pack: pack).id(pack.id)
                    }
                    restore
                }
                .padding(.horizontal, Theme.Space.lg)
                .padding(.vertical, Theme.Space.xl)
            }
            .onAppear {
                if let focusPackID { proxy.scrollTo(focusPackID, anchor: .top) }
            }
        }
        .background { AmbientBackground(intensity: 0.6) }
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.bar + 6)
        .presentationBackground(Graphite.background)
        .sensoryFeedback(.success, trigger: store.purchaseCount)
        .onDisappear {
            app.preview.stop()
            store.clearMessage()
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text("store.title")
                    .font(.display())
                    .foregroundStyle(Graphite.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("store.subtitle")
                    .font(.ui(.subheadline))
                    .foregroundStyle(Graphite.textSecondary)
            }
            Spacer()
            Button("common.done") { dismiss() }
                .font(.ui(.body, weight: .semibold))
                .foregroundStyle(Graphite.accent)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    private var bundleCard: some View {
        let id = app.catalog.bundle.productID
        let ownsSome = !store.unlockedPacks.isEmpty
        return VStack(alignment: .leading, spacing: Theme.Space.sm) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundStyle(Graphite.glow)
                    .accessibilityHidden(true)
                Text(LocalizedStringKey(app.catalog.bundle.nameKey))
                    .font(.display(.title2))
                    .foregroundStyle(Graphite.textPrimary)
                Spacer()
                if let saving = store.bundleSaving {
                    Text("store.bundle.saving \(saving.formatted(.percent.precision(.fractionLength(0))))")
                        .font(.ui(.caption, weight: .bold))
                        .foregroundStyle(Graphite.background)
                        .padding(.horizontal, Theme.Space.xs)
                        .padding(.vertical, Theme.Space.xxs)
                        .background(Graphite.glow, in: .capsule)
                }
            }
            Text("store.bundle.description")
                .font(.ui(.subheadline))
                .foregroundStyle(Graphite.textSecondary)
            if ownsSome {
                Text("store.bundle.partial")
                    .font(.ui(.footnote))
                    .foregroundStyle(Theme.textTertiary)
            }
            BuyButton(productID: id, prominent: true)
        }
        .padding(Theme.Space.lg)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.card + 4, style: .continuous)
                .fill(RadialGradient(colors: [Graphite.accent.opacity(0.28), Graphite.surface],
                                     center: .topLeading, startRadius: 0, endRadius: 320))
        )
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card + 4, style: .continuous)
            .strokeBorder(Graphite.accent.opacity(0.45), lineWidth: 1))
    }

    private var restore: some View {
        Button {
            Task { await store.restore() }
        } label: {
            HStack(spacing: Theme.Space.xs) {
                if store.isRestoring { ProgressView().tint(Graphite.textSecondary) }
                Text("store.restore")
            }
            .font(.ui(.subheadline, weight: .medium))
            .foregroundStyle(Graphite.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .disabled(store.isRestoring)
        .padding(.top, Theme.Space.sm)
    }
}

private struct PackCard: View {
    let pack: Pack
    @Environment(AppModel.self) private var app

    var body: some View {
        let owned = app.store.owns(pack: pack)
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            HStack(spacing: Theme.Space.sm) {
                Image(systemName: pack.symbol)
                    .font(.ui(.title3, weight: .medium))
                    .foregroundStyle(Graphite.accent)
                    .frame(width: 44, height: 44)
                    .background(Graphite.accent.opacity(0.14), in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey(pack.nameKey))
                        .font(.display(.title3))
                        .foregroundStyle(Graphite.textPrimary)
                    Text("mixes.sounds \(app.catalog.sounds(in: pack.id).count)")
                        .font(.ui(.caption))
                        .foregroundStyle(Theme.textTertiary)
                }
                Spacer()
            }
            VStack(spacing: Theme.Space.xxs) {
                ForEach(app.catalog.sounds(in: pack.id)) { sound in
                    PreviewRow(sound: sound, canPreview: !owned)
                }
            }
            if let product = app.store.products[pack.productID ?? ""], !product.description.isEmpty, !owned {
                Text(product.description)
                    .font(.ui(.footnote))
                    .foregroundStyle(Graphite.textSecondary)
            }
            if owned {
                Label("store.owned", systemImage: "checkmark.seal.fill")
                    .font(.ui(.subheadline, weight: .semibold))
                    .foregroundStyle(Graphite.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
            } else if let id = pack.productID {
                BuyButton(productID: id, prominent: false)
            }
        }
        .padding(Theme.Space.lg)
        .background(Graphite.surface, in: .rect(cornerRadius: Theme.Radius.card + 4, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card + 4, style: .continuous)
            .strokeBorder(Theme.hairline, lineWidth: 1))
    }
}

private struct PreviewRow: View {
    let sound: Sound
    let canPreview: Bool
    @Environment(AppModel.self) private var app

    var body: some View {
        let isPreviewing = app.preview.soundID == sound.id
        HStack(spacing: Theme.Space.sm) {
            Image(systemName: sound.symbol)
                .font(.ui(.subheadline))
                .foregroundStyle(isPreviewing ? Graphite.accent : Graphite.textSecondary)
                .symbolEffect(.variableColor.iterative, isActive: isPreviewing)
                .frame(width: 28)
                .accessibilityHidden(true)
            Text(LocalizedStringKey(sound.nameKey))
                .font(.ui(.subheadline))
                .foregroundStyle(Graphite.textPrimary)
            Spacer()
            if canPreview, case .file(let fileName) = sound.source {
                Button {
                    app.preview.toggle(soundID: sound.id, fileName: fileName)
                } label: {
                    Image(systemName: isPreviewing ? "stop.circle.fill" : "play.circle")
                        .font(.ui(.title3))
                        .foregroundStyle(Graphite.accent)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(isPreviewing
                    ? Text("store.preview.stop \(String(localized: String.LocalizationValue(sound.nameKey)))")
                    : Text("store.preview \(String(localized: String.LocalizationValue(sound.nameKey)))"))
            }
        }
        .frame(minHeight: 44)
    }
}

private struct BuyButton: View {
    let productID: String
    let prominent: Bool
    @Environment(AppModel.self) private var app

    var body: some View {
        let store = app.store
        let product = store.products[productID]
        let busy = store.purchasing == productID
        Button {
            Task { await store.buy(productID) }
        } label: {
            HStack(spacing: Theme.Space.xs) {
                if busy || product == nil {
                    ProgressView().tint(prominent ? Graphite.background : Graphite.accent)
                } else if let product {
                    Text("store.buy \(product.displayPrice)")
                }
            }
            .font(.ui(.headline))
            .foregroundStyle(prominent ? Graphite.background : Graphite.accent)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(prominent ? AnyShapeStyle(Graphite.accent) : AnyShapeStyle(Graphite.accent.opacity(0.14)), in: .capsule)
        }
        .buttonStyle(.pressable)
        .disabled(product == nil || store.purchasing != nil)
    }
}

private struct MessageBanner: View {
    let message: StoreModel.Message

    var body: some View {
        Label(text, systemImage: icon)
            .font(.ui(.subheadline, weight: .medium))
            .foregroundStyle(Graphite.textPrimary)
            .padding(Theme.Space.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surfaceRaised, in: .rect(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    private var text: LocalizedStringKey {
        switch message {
        case .pending: "store.pending"
        case .restored: "store.restore.done"
        case .failed: "store.error"
        case .unavailable: "store.unavailable"
        }
    }

    private var icon: String {
        switch message {
        case .pending: "hourglass"
        case .restored: "checkmark.circle"
        case .failed, .unavailable: "exclamationmark.triangle"
        }
    }
}
