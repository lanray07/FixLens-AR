import SwiftData
import SwiftUI

struct ReportsView: View {
    @EnvironmentObject private var services: AppServices
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Appliance.createdAt, order: .reverse) private var appliances: [Appliance]
    @Query(sort: \MaintenanceTask.dueDate, order: .forward) private var tasks: [MaintenanceTask]
    @Query(sort: \MaintenanceReport.createdAt, order: .reverse) private var reports: [MaintenanceReport]
    @StateObject private var viewModel = ReportsViewModel()

    @EnvironmentObject var store: SubscriptionStore
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionHeader(
                    title: tr("PDF Reports"),
                    subtitle: tr("Export appliance reports, maintenance history, property summaries, and service logs."),
                    icon: "doc.richtext"
                )

                ReportPreviewView(title: tr("Preview"), rows: [
                    tr("Appliances") + " · \(appliances.count)",
                    tr("Open tasks") + " · \(tasks.filter { !$0.completed }.count)",
                    tr("Generated reports") + " · \(reports.count)",
                    SafetyPolicy.educationalDisclaimer
                ])

                if !store.isPro {
                    NavigationLink("FixLens Pro", value: AppRoute.paywall)
                } else {
                PrimaryActionButton(title: tr("Export Property Report"), systemImage: "square.and.arrow.up", isLoading: viewModel.isExporting) {
                    viewModel.export(appliances: appliances, tasks: tasks, context: modelContext, pdfService: services.pdfReports)
                }

                }
                if let errorMessage = viewModel.errorMessage {
                    ErrorStateView(message: errorMessage)
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: tr("Recent reports"))
                    if reports.isEmpty {
                        EmptyStateView(title: tr("No reports yet"), message: tr("Export a report to create your first service log."), systemImage: "doc.badge.plus")
                    } else {
                        ForEach(reports) { report in
                            ReportPreviewView(title: tr(report.reportType), rows: [
                                report.createdAt.localTimestamp,
                                tr("Stored in FixLens AR")
                            ])
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(PremiumBackground())
        .navigationTitle(tr("Reports"))
        .sheet(item: $viewModel.sharePayload) { payload in
            ShareSheet(activityItems: [payload.url])
        }
    }
}
