import SleepknoizCore
import SwiftUI

/// The app's appearance setting. Dark is the default look.
enum Appearance: String, CaseIterable, Identifiable {
    case dark, system

    static let storageKey = "settings.appearance"
    var id: String { rawValue }

    var colorScheme: ColorScheme? { self == .dark ? .dark : nil }

    var label: LocalizedStringKey {
        switch self {
        case .dark: "settings.appearance.dark"
        case .system: "settings.appearance.system"
        }
    }
}

struct SettingsSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(Appearance.storageKey) private var appearance: Appearance = .dark

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("settings.appearance", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.label).tag($0) }
                    }
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } label: {
                        LabeledContent("settings.language") {
                            Text("settings.language.value")
                                .foregroundStyle(Graphite.textSecondary)
                        }
                    }
                    .foregroundStyle(Graphite.textPrimary)
                } footer: {
                    Text("settings.language.footer")
                }

                Section {
                    Button {
                        Task { await app.store.restore() }
                    } label: {
                        HStack {
                            Text("store.restore")
                            Spacer()
                            if app.store.isRestoring { ProgressView() }
                        }
                    }
                    .disabled(app.store.isRestoring)
                } footer: {
                    switch app.store.message {
                    case .restored: Text("store.restore.done")
                    case .failed: Text("store.error")
                    default: EmptyView()
                    }
                }

                Section {
                    NavigationLink("settings.credits") { CreditsView() }
                    NavigationLink("settings.privacy") { PrivacyView() }
                    NavigationLink("settings.about") { AboutView() }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Graphite.background)
            .listRowBackground(Graphite.surface)
            .navigationTitle(Text("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.done") { dismiss() }
                }
            }
        }
        .tint(Graphite.accent)
        .presentationBackground(Graphite.background)
        .onDisappear { app.store.clearMessage() }
    }
}

/// Sound credits, built from the bundled SOUND_LICENSES.md. Names follow the app's language through the catalog.
struct CreditsView: View {
    @Environment(AppModel.self) private var app

    private let entries: [LicenseTable.Entry] = {
        guard let url = Bundle.main.url(forResource: "SOUND_LICENSES", withExtension: "md"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return LicenseTable(markdown: text).entries
    }()

    var body: some View {
        List {
            Section {
                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                        name(of: entry)
                            .font(.ui(.body, weight: .medium))
                            .foregroundStyle(Graphite.textPrimary)
                        Text("credits.line \(entry.author) \(entry.license)")
                            .font(.ui(.footnote))
                            .foregroundStyle(Graphite.textSecondary)
                        HStack(spacing: Theme.Space.md) {
                            if let url = URL(string: entry.url), url.scheme?.hasPrefix("http") == true {
                                Link(destination: url) {
                                    Text(verbatim: entry.sourceSite)
                                        .font(.ui(.footnote, weight: .medium))
                                }
                            } else {
                                Text(verbatim: entry.sourceSite)
                                    .font(.ui(.footnote))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                            if let license = entry.licenseURL {
                                Link(destination: license) {
                                    Text("credits.license")
                                        .font(.ui(.footnote, weight: .medium))
                                }
                            }
                        }
                    }
                    .padding(.vertical, Theme.Space.xxs)
                    .listRowBackground(Graphite.surface)
                }
            } footer: {
                Text("credits.edited")
                    .font(.ui(.footnote))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Graphite.background)
        .navigationTitle(Text("settings.credits"))
    }

    private func name(of entry: LicenseTable.Entry) -> Text {
        if let sound = app.catalog.catalog.sounds.first(where: { $0.source == .file(entry.file) }) {
            return Text(LocalizedStringKey(sound.nameKey))
        }
        return Text(verbatim: entry.appName)
    }
}

struct PrivacyView: View {
    /// Section titles and bodies, in reading order.
    private let sections: [(title: LocalizedStringKey, body: LocalizedStringKey)] = [
        ("privacy.local.title", "privacy.local.body"),
        ("privacy.purchases.title", "privacy.purchases.body"),
        ("privacy.not.title", "privacy.not.body"),
        ("privacy.control.title", "privacy.control.body"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.lg) {
                VStack(alignment: .leading, spacing: Theme.Space.sm) {
                    Image(systemName: "lock.shield")
                        .font(.largeTitle)
                        .foregroundStyle(Graphite.textPrimary)
                        .accessibilityHidden(true)
                    Text("privacy.headline")
                        .font(.display(.title2))
                        .foregroundStyle(Graphite.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                ForEach(sections.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: Theme.Space.xs) {
                        Text(sections[i].title)
                            .font(.ui(.headline, weight: .medium))
                            .foregroundStyle(Graphite.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        Text(sections[i].body)
                            .font(.ui(.body))
                            .foregroundStyle(Graphite.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text("privacy.footer")
                    .font(.ui(.footnote))
                    .foregroundStyle(Theme.textTertiary)
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(Theme.Space.lg)
        }
        .background(Graphite.background)
        .navigationTitle(Text("settings.privacy"))
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.md) {
                AppMark(cornerRadius: 22)
                    .frame(width: 96, height: 96)
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Theme.hairline, lineWidth: 1))
                Text(verbatim: AppInfo.displayName)
                    .font(.display())
                    .foregroundStyle(Graphite.textPrimary)
                Text("about.version \(AppInfo.version)")
                    .font(.ui(.footnote))
                    .foregroundStyle(Theme.textTertiary)
                Text("about.manifesto")
                    .font(.ui(.body))
                    .foregroundStyle(Graphite.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 480)
                studio
                    .padding(.top, Theme.Space.lg)
            }
            .padding(Theme.Space.xl)
            .frame(maxWidth: .infinity)
        }
        .background(Graphite.background)
        .navigationTitle(Text("settings.about"))
    }

    static let website = URL(string: "https://yourwebsquad.com")!

    /// The studio behind the app: logo, privacy promise, website.
    private var studio: some View {
        VStack(spacing: Theme.Space.sm) {
            Image("YourWebSquadLogo")
                .resizable()
                .scaledToFit()
                .frame(height: 24)
                .accessibilityLabel(Text(verbatim: "Your Web Squad"))
            Text("about.studio.tagline")
                .font(.ui(.body, weight: .medium))
                .foregroundStyle(Graphite.textPrimary)
            Text("about.studio.body")
                .font(.ui(.footnote))
                .foregroundStyle(Graphite.textSecondary)
            Link(destination: Self.website) {
                Label { Text(verbatim: "yourwebsquad.com") } icon: { Image(systemName: "arrow.up.right") }
                    .font(.ui(.footnote, weight: .medium))
            }
            .accessibilityHint(Text("about.studio.website.hint"))
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(Theme.Space.lg)
        .frame(maxWidth: 480)
        .background(Graphite.surface, in: .rect(cornerRadius: Theme.Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .strokeBorder(Theme.hairline, lineWidth: 1))
    }
}
