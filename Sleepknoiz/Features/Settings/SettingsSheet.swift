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
                                .foregroundStyle(Ember.textSecondary)
                        }
                    }
                    .foregroundStyle(Ember.textPrimary)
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
            .background(Ember.background)
            .listRowBackground(Ember.surface)
            .navigationTitle(Text("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.done") { dismiss() }
                }
            }
        }
        .tint(Ember.accent)
        .presentationBackground(Ember.background)
        .onDisappear { app.store.clearMessage() }
    }
}

/// Sound credits, built from the bundled SOUND_LICENSES.md.
struct CreditsView: View {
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
                        Text(verbatim: entry.appName)
                            .font(.ui(.body, weight: .medium))
                            .foregroundStyle(Ember.textPrimary)
                        Text("credits.line \(entry.author) \(entry.license)")
                            .font(.ui(.footnote))
                            .foregroundStyle(Ember.textSecondary)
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
                    }
                    .padding(.vertical, Theme.Space.xxs)
                    .listRowBackground(Ember.surface)
                }
            } footer: {
                Text("credits.footer")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Ember.background)
        .navigationTitle(Text("settings.credits"))
    }
}

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.md) {
                ForEach(["privacy.p1", "privacy.p2", "privacy.p3", "privacy.p4"], id: \.self) { key in
                    Text(LocalizedStringKey(key))
                        .font(.ui(.body))
                        .foregroundStyle(Ember.textPrimary)
                }
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(Theme.Space.lg)
        }
        .background(Ember.background)
        .navigationTitle(Text("settings.privacy"))
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.md) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(Ember.accent)
                    .accessibilityHidden(true)
                Text(verbatim: AppInfo.displayName)
                    .font(.display())
                    .foregroundStyle(Ember.textPrimary)
                Text("about.version \(AppInfo.version)")
                    .font(.ui(.footnote))
                    .foregroundStyle(Theme.textTertiary)
                Text("about.manifesto")
                    .font(.ui(.body))
                    .foregroundStyle(Ember.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 480)
            }
            .padding(Theme.Space.xl)
            .frame(maxWidth: .infinity)
        }
        .background(Ember.background)
        .navigationTitle(Text("settings.about"))
    }
}
