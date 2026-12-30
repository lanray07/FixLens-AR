import SwiftData
import SwiftUI

@main
@MainActor
struct FixLensARApp: App {
    @StateObject private var services: AppServices
    @StateObject private var subscriptionStore: SubscriptionStore
    private let modelContainer: ModelContainer

    init() {
        let subscriptionStore = SubscriptionStore()
        _subscriptionStore = StateObject(wrappedValue: subscriptionStore)
        _services = StateObject(wrappedValue: AppServices.local(subscriptionStore: subscriptionStore))

        do {
            modelContainer = try FixLensModelContainerFactory.makeContainer()
        } catch {
            fatalError("Unable to create FixLens AR model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
#if DEBUG && targetEnvironment(simulator)
                if ProcessInfo.processInfo.environment["FIXLENS_CAPTURE"] != nil {
                    CaptureGallery()
                } else { AppShellView() }
#else
                AppShellView()
#endif
            }
                .environmentObject(services)
                .environmentObject(subscriptionStore)
                .modelContainer(modelContainer)
                .preferredColorScheme(.dark)
        }
    }
}

enum FixLensModelContainerFactory {
    static func makeContainer() throws -> ModelContainer {
        let schema = Schema([
            HomeProfile.self,
            Appliance.self,
            MaintenanceTask.self,
            ScanResult.self,
            ErrorCode.self,
            VoiceTranscript.self,
            MaintenanceReport.self,
            SubscriptionState.self
        ])
        var preview = false
#if DEBUG && targetEnvironment(simulator)
        preview = ProcessInfo.processInfo.environment["FIXLENS_CAPTURE"] != nil
#endif
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: preview)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}

#if DEBUG && targetEnvironment(simulator)
import UIKit

private struct CaptureGallery: View {
    @Environment(\.modelContext) private var context
    @State private var code = "en-GB"
    @State private var page = 0
    @EnvironmentObject private var store: SubscriptionStore
    private var locale: Locale { Locale(identifier: code) }

    var body: some View {
        NavigationStack {
            switch page {
            case 0: ApplianceScannerView()
            case 1: PropertyPortfolioView()
            default: MaintenanceCalendarView()
            }
        }
        .id(code + String(page))
        .environment(\.locale, locale)
        .environment(\.layoutDirection, locale.language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight)
        .task { await capture() }
    }

    @MainActor private func capture() async {
        guard let codes = ProcessInfo.processInfo.environment["FIXLENS_CAPTURE"] else { return }
        let directory = URL.documentsDirectory.appending(path: "previews")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            store.activatePreviewPlan(.propertyProMonthly)
            var rows: [(Appliance, MaintenanceTask)] = []
            for (index, type) in [ApplianceType.washingMachine, .fridge, .dishwasher, .boiler].enumerated() {
                let appliance = Appliance(applianceType: type, modelPlaceholder: ["WM 4200", "RF 810", "DW 202", "B 250"][index], healthScore: 0)
                appliance.propertyName = index < 2 ? "01" : "02"
                let task = MaintenanceTask(applianceId: appliance.id, title: "", dueDate: Date.now.addingTimeInterval(Double([3,8,14,-2][index]) * 86400), completed: index == 3)
                context.insert(appliance)
                context.insert(task)
                rows.append((appliance,task))
            }
            try context.save()
            try await Task.sleep(for: .seconds(2))
            for name in codes.split(separator: " ").map(String.init) {
                UserDefaults.standard.set(name, forKey: "language")
                code = name
                let copy = InspectionCopy(Locale(identifier: name))
                for (item, task) in rows {
                    task.title = copy.name(item.applianceType) + " · " + item.modelPlaceholder
                }
                for (index, screen) in ["label","inventory","calendar"].enumerated() {
                    page = index
                    try await Task.sleep(for: .milliseconds(900))
                    guard let window = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow else { return }
                    let renderer = UIGraphicsImageRenderer(bounds: window.bounds)
                    let data = renderer.pngData { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
                    try data.write(to: directory.appending(path: name + "-" + screen + ".png"), options: .atomic)
                }
            }
            try Data().write(to: directory.appending(path: "done"))
        } catch { print(error) }
    }
}
#endif
