import SwiftData
import SwiftUI

struct ApplianceDetailView: View {
    let applianceID: UUID
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Appliance.createdAt, order: .reverse) private var appliances: [Appliance]
    @Query(sort: \MaintenanceTask.dueDate, order: .forward) private var tasks: [MaintenanceTask]
    @Query(sort: \ScanResult.createdAt, order: .reverse) private var scans: [ScanResult]

    private var appliance: Appliance? {
        appliances.first { $0.id == applianceID }
    }

    private var applianceTasks: [MaintenanceTask] {
        tasks.filter { $0.applianceId == applianceID }
    }

    private var applianceScans: [ScanResult] {
        scans.filter { $0.applianceId == applianceID }
    }

    @State private var note = ""
    @State private var component = ""
    @State private var failure = ""
    @Environment(\.locale) private var locale
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let appliance {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Label(appliance.applianceType.displayName, systemImage: appliance.applianceType.symbolName)
                                    .font(.title2.weight(.bold))
                                    .foregroundStyle(.white)
                                Spacer()

                            }

                            Text(appliance.modelPlaceholder)
                                .font(.subheadline)
                                .foregroundStyle(FixLensTheme.secondaryText)

                            NavigationLink(value: AppRoute.arGuide(appliance.applianceType)) {
                                Label("Visualize AR maintenance steps", systemImage: "arkit")
                                    .font(.headline.weight(.semibold))
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(FixLensTheme.emerald, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    let copy = InspectionCopy(locale)
                    VStack(alignment: .leading) {
                        SectionHeader(title: copy.check, icon: "list.clipboard")
                        Picker(copy.check, selection: $component) {
                            Text(copy.device).tag("")
                            ForEach(appliance.applianceType.maintenanceComponents, id: \.self) { Text($0).tag($0) }
                        }
                        TextField("Observation or display code", text: $note, axis: .vertical).textFieldStyle(.roundedBorder)
                        Button(copy.save) {
                            let entry = MaintenanceTask(applianceId: applianceID,
                                title: [component, String(note.prefix(400))].filter { !$0.isEmpty }.joined(separator: " · "),
                                dueDate: .now, completed: true, completedAt: .now, category: "Observation")
                            modelContext.insert(entry)
                            appliance.lastMaintenanceAt = .now
                            do { try modelContext.save(); note = ""; failure = "" }
                            catch { modelContext.rollback(); failure = error.localizedDescription }
                        }.disabled(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        if !failure.isEmpty { Text(failure) }
                    }
                    SafetyBanner(title: "Appliance safety", warnings: SafetyPolicy.warnings(for: appliance.applianceType))

                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Maintenance tasks", icon: "checklist")
                        if applianceTasks.isEmpty {
                            EmptyStateView(title: "No tasks", message: "Scanner recommendations and guides will create tasks here.", systemImage: "checklist")
                        } else {
                            ForEach(applianceTasks.filter { $0.category != "Observation" }) { task in
                                MaintenanceTaskCard(task: task) {
                                    task.completed.toggle()
                                    task.completedAt = task.completed ? .now : nil
                                    try? modelContext.save()
                                    Task { await NotificationScheduler().scheduleReminder(for: task) }
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: copy.history, icon: "clock.arrow.circlepath")
                        ForEach(applianceTasks.reversed().filter { $0.category == "Observation" }) { entry in
                            ReportPreviewView(title: entry.createdAt.formatted(), rows: [entry.title])
                        }
                    }
                } else {
                    EmptyStateView(title: "Appliance not found", message: "This appliance record may have been deleted.", systemImage: "exclamationmark.magnifyingglass")
                }
            }
            .padding(20)
        }
        .background(PremiumBackground())
        .navigationTitle("Appliance")
    }
}
