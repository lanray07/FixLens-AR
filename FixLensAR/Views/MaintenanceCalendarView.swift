import SwiftData
import SwiftUI

struct MaintenanceCalendarView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var services: AppServices
    @Query(sort: \MaintenanceTask.dueDate, order: .forward) private var tasks: [MaintenanceTask]

    private var upcoming: [MaintenanceTask] {
        tasks.filter { !$0.completed }
    }

    private var completed: [MaintenanceTask] {
        tasks.filter { $0.completed && $0.category != "Observation" }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionHeader(
                    title: InspectionCopy(AppLanguage.locale).headline,
                    icon: "calendar"
                )

                if tasks.isEmpty {
                    EmptyStateView(title: tr("No scheduled tasks"), message: tr("Scan an appliance to create your first maintenance profile."), systemImage: "calendar.badge.plus")
                } else {
                    taskSection(title: tr("Upcoming"), tasks: upcoming)
                    taskSection(title: tr("Completed"), tasks: completed)
                }
            }
            .padding(20)
        }
        .background(PremiumBackground())
        .navigationTitle(tr("Calendar"))
    }

    private func taskSection(title: String, tasks: [MaintenanceTask]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: title)
            if tasks.isEmpty {
                EmptyStateView(title: tr("Nothing here"), message: tr("Tasks will appear as your maintenance plan evolves."), systemImage: "checkmark.circle")
            } else {
                ForEach(tasks) { task in
                    MaintenanceTaskCard(task: task) {
                        toggle(task)
                    }
                }
            }
        }
    }

    private func toggle(_ task: MaintenanceTask) {
        task.completed.toggle()
        task.completedAt = task.completed ? .now : nil
        Task { await services.notifications.scheduleReminder(for: task) }
        try? modelContext.save()
    }
}
