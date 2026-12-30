import SwiftData
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var services: AppServices
    @EnvironmentObject private var subscriptionStore: SubscriptionStore
    @Query(sort: \Appliance.createdAt, order: .reverse) private var appliances: [Appliance]
    @Query(sort: \MaintenanceTask.dueDate, order: .forward) private var tasks: [MaintenanceTask]
    @Query(sort: \ScanResult.createdAt, order: .reverse) private var scans: [ScanResult]
    @StateObject private var viewModel = DashboardViewModel()

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    private var openTasks: [MaintenanceTask] {
        tasks.filter { !$0.completed }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header

                if !subscriptionStore.isPro {
                    UpgradeBanner(plan: .proMonthly)
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    MetricPill(title: tr("Appliances"), value: "\(appliances.count)", icon: "shippingbox", tint: FixLensTheme.electricBlue)
                    MetricPill(title: tr("Completed"), value: "\(tasks.count - openTasks.count)", icon: "waveform.path.ecg", tint: FixLensTheme.emerald)
                    MetricPill(title: tr("Open Tasks"), value: "\(openTasks.count)", icon: "calendar.badge.clock", tint: FixLensTheme.warning)
                    MetricPill(title: tr("Properties"), value: "\(Set(appliances.compactMap(\.propertyName).filter { !$0.isEmpty }).count)", icon: "viewfinder", tint: .cyan)
                }

                quickActions

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: tr("Appliances"), subtitle: tr("Select a record to log an inspection."), icon: "sensor.tag.radiowaves.forward")
                    if appliances.isEmpty {
                        EmptyStateView(title: tr("No appliances yet"), message: tr("Scan an appliance to create your first maintenance profile."), systemImage: "camera.viewfinder")
                    } else {
                        ForEach(appliances) { appliance in
                            NavigationLink(value: AppRoute.appliance(appliance.id)) {
                                ApplianceCard(appliance: appliance)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: tr("Upcoming checks"), subtitle: tr("Based on your open tasks."), icon: "brain.head.profile")
                    if viewModel.isLoadingInsights {
                        LoadingStateView(title: tr("Maintenance checks"))
                    } else if viewModel.insights.isEmpty {
                        EmptyStateView(title: tr("No open tasks"), message: tr("Scan a model label or enter it manually."), systemImage: "sparkles")
                    } else {
                        ForEach(Array(viewModel.insights.prefix(3))) { insight in
                            InsightRow(insight: insight)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(PremiumBackground())
        .navigationTitle("FixLens AR")
        .task(id: appliances.count + openTasks.count) {
            await viewModel.refresh(appliances: appliances, tasks: tasks, service: services.applianceHealth)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(tr("Inspection log"))
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(tr("Scan labels, plan checks and record observations for each appliance."))
                .font(.subheadline)
                .foregroundStyle(FixLensTheme.secondaryText)
            Text(tr("Subscription") + " · " + subscriptionStore.activePlan.displayName)
                .font(.caption.weight(.bold))
                .foregroundStyle(subscriptionStore.isPro ? FixLensTheme.emerald : FixLensTheme.warning)
        }
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: tr("Quick actions"), icon: "bolt.circle")
            LazyVGrid(columns: columns, spacing: 12) {
                QuickActionTile(title: tr("Scan Appliance"), icon: "camera.viewfinder", route: .scanner)
                QuickActionTile(title: tr("AR Guide"), icon: "arkit", route: .arGuide(.washingMachine))
                QuickActionTile(title: tr("Maintenance Check"), icon: "checklist", route: .guides)
                QuickActionTile(title: tr("Inventory"), icon: "clock.arrow.circlepath", route: .portfolio)
                QuickActionTile(title: tr("Troubleshoot"), icon: "wrench.and.screwdriver", route: .troubleshooter)
                QuickActionTile(title: tr("Calendar"), icon: "calendar", route: .calendar)
                QuickActionTile(title: tr("Display code"), icon: "text.viewfinder", route: .errorScanner)
                QuickActionTile(title: tr("Read next check"), icon: "waveform", route: .voice)
            }
        }
    }
}

private struct QuickActionTile: View {
    let title: String
    let icon: String
    let route: AppRoute

    var body: some View {
        NavigationLink(value: route) {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: icon)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(FixLensTheme.electricBlue)
                    .frame(width: 36, height: 36)
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct InsightRow: View {
    let insight: HealthInsight

    var body: some View {
        GlassCard {
            HStack(spacing: 14) {

                VStack(alignment: .leading, spacing: 6) {
                    Text(insight.applianceName)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(insight.insight)
                        .font(.caption)
                        .foregroundStyle(FixLensTheme.secondaryText)
                    Text(insight.nextAction)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(FixLensTheme.emerald)
                }
                Spacer()
            }
        }
    }
}
