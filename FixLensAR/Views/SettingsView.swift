import SwiftData
import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var subscriptionStore: SubscriptionStore
    @Query private var profiles: [HomeProfile]
    @Query private var appliances: [Appliance]
    @Query private var tasks: [MaintenanceTask]
    @Query private var scans: [ScanResult]
    @Query private var errorCodes: [ErrorCode]
    @Query private var transcripts: [VoiceTranscript]
    @Query private var reports: [MaintenanceReport]
    @Query private var subscriptionStates: [SubscriptionState]
    @AppStorage("voiceResponsesEnabled") private var voiceResponsesEnabled = true
    @AppStorage("arLabelsEnabled") private var arLabelsEnabled = true
    @AppStorage("maintenanceNotificationsEnabled") private var notificationsEnabled = false
    @State private var showingDeleteConfirmation = false

    @AppStorage("language") var language = ""
    var body: some View {
        List {
            Section {
                Picker(tr("Language"), selection: $language) {
                    Text(tr("System")).tag("")
                    ForEach(AppLanguage.choices, id: \.self) { key in
                        Text(Locale(identifier: key).localizedString(forIdentifier: key) ?? key).tag(key)
                    }
                }
                NavigationLink(value: AppRoute.paywall) {
                    SettingsRow(title: tr("Subscription"), subtitle: subscriptionStore.activePlan.displayName, icon: "creditcard")
                }
                Toggle(isOn: $voiceResponsesEnabled) {
                    SettingsRow(title: tr("Voice responses"), subtitle: tr("Voice playback"), icon: "speaker.wave.2")
                }
                Toggle(isOn: $notificationsEnabled) {
                    SettingsRow(title: tr("Notifications"), subtitle: tr("Maintenance reminders"), icon: "bell.badge")
                }
                .onChange(of: notificationsEnabled) {
                    Task {
                        let scheduler = NotificationScheduler()
                        if notificationsEnabled {
                            await scheduler.requestAuthorization()
                            for task in tasks where !task.completed { await scheduler.scheduleReminder(for: task) }
                        } else {
                            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                        }
                    }
                }
            } header: {
                Text(tr("Preferences"))
            }

            Section {
                NavigationLink(value: AppRoute.portfolio) {
                    SettingsRow(title: tr("Property portfolio"), subtitle: tr("Appliances grouped by property"), icon: "building.2")
                }
                NavigationLink(value: AppRoute.reports) {
                    SettingsRow(title: tr("PDF reports"), subtitle: tr("Export maintenance logs"), icon: "doc.richtext")
                }
            } header: {
                Text(tr("Records"))
            }

            Section {
                Link(destination: LegalLinks.privacyPolicyURL) {
                    SettingsRow(title: tr("Privacy Policy"), subtitle: tr("How FixLens AR handles app data"), icon: "hand.raised")
                }
                Link(destination: LegalLinks.termsOfUseURL) {
                    SettingsRow(title: tr("Terms of Use (EULA)"), subtitle: tr("Apple standard licensed application agreement"), icon: "doc.plaintext")
                }
                SettingsRow(title: tr("Safety Disclaimer"), subtitle: SafetyPolicy.educationalDisclaimer, icon: "exclamationmark.shield")
            } header: {
                Text(tr("Legal"))
            }

            Section {
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label(tr("Delete all data"), systemImage: "trash")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(PremiumBackground())
        .navigationTitle(tr("Settings"))
        .confirmationDialog(tr("Delete all FixLens AR data?"), isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button(tr("Delete all data"), role: .destructive) {
                deleteAllData()
            }
            Button(tr("Cancel"), role: .cancel) {}
        } message: {
            Text(tr("This removes local profiles, appliances, scans, transcripts, reports, and subscription cache records."))
        }
    }

    private func deleteAllData() {
        profiles.forEach { modelContext.delete($0) }
        appliances.forEach { modelContext.delete($0) }
        tasks.forEach { modelContext.delete($0) }
        scans.forEach { modelContext.delete($0) }
        errorCodes.forEach { modelContext.delete($0) }
        transcripts.forEach { modelContext.delete($0) }
        reports.forEach { modelContext.delete($0) }
        subscriptionStates.forEach { modelContext.delete($0) }
        try? modelContext.save()
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}

private struct SettingsRow: View {
    let title: String
    let subtitle: String
    let icon: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(FixLensTheme.electricBlue)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(FixLensTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
