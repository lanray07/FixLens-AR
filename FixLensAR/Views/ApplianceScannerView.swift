import SwiftData
import SwiftUI
import VisionKit
import AVFoundation

struct LabelReader: UIViewControllerRepresentable {
    let select: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.text()], recognizesMultipleItems: true, isHighlightingEnabled: true)
        scanner.delegate = context.coordinator
        do { try scanner.startScanning() } catch {
            DispatchQueue.main.async { select("") }
        }
        return scanner
    }

    func makeCoordinator() -> Handler { Handler(select) }
    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {}
    static func dismantleUIViewController(_ controller: DataScannerViewController, coordinator: Handler) {
        controller.stopScanning()
    }

    final class Handler: NSObject, DataScannerViewControllerDelegate {
        let select: (String) -> Void
        init(_ select: @escaping (String) -> Void) { self.select = select }
        func dataScanner(_ scanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            if case .text(let text) = item { select(text.transcript) }
        }
        func dataScanner(_ scanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            select("")
        }
    }
}

struct ReadLabelButton: View {
    @Binding var value: String
    @State private var showing = false
    @State private var failed = false
    @Environment(\.locale) var locale
    var body: some View {
        let copy = InspectionCopy(locale)
        Button {
            Task {
                guard DataScannerViewController.isSupported,
                      await AVCaptureDevice.requestAccess(for: .video),
                      DataScannerViewController.isAvailable else { failed = true; return }
                showing = true
            }
        } label: { Label(copy.scan, systemImage: "text.viewfinder") }
        .sheet(isPresented: $showing) {
            NavigationStack {
                LabelReader { text in
                    showing = false
                    if text.isEmpty { failed = true } else { value = String(text.prefix(100)) }
                }
                .navigationTitle(copy.scan)
                .toolbar { Button(role: .cancel) { showing = false } label: { Image(systemName: "xmark") } }
            }
        }
        .alert(tr("Camera unavailable. Enter the text manually."), isPresented: $failed) { Button("OK") {} }
    }
}

struct ApplianceScannerView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.locale) private var locale
    @EnvironmentObject var store: SubscriptionStore
    @Query private var appliances: [Appliance]
    @State private var model = ""
    @State private var site = ""
    @State private var type = ApplianceType.unknown
    @State private var due = Date.now.addingTimeInterval(86400 * 7)
    @State private var saved: UUID?
    @State private var error = ""

    var body: some View {
        let copy = InspectionCopy(locale)
        Form {
            Section {
                Text(copy.headline).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                Image(systemName: type == .unknown ? "viewfinder" : type.symbolName)
                    .font(.system(size: 64)).foregroundStyle(.mint)
                    .frame(maxWidth: .infinity).padding()
                    .accessibilityHidden(true)
                LabeledContent(copy.model) { TextField(copy.model, text: $model).multilineTextAlignment(.trailing) }
                ReadLabelButton(value: $model)
                Picker(copy.device, selection: $type) {
                    ForEach(ApplianceType.allCases) { item in
                        Text(copy.name(item)).tag(item)
                    }
                }
                if store.activePlan == .propertyProMonthly {
                    LabeledContent(copy.site) { TextField(copy.site, text: $site).multilineTextAlignment(.trailing) }
                    Text("Property Pro").font(.caption).foregroundStyle(.mint)
                }
            } header: { Text(copy.device) }
            if type != .unknown {
                Section(copy.check) {
                    DatePicker(copy.date, selection: $due, in: Date.now..., displayedComponents: .date)
                    if type.isHighRisk { Text(SafetyPolicy.professionalEscalation).foregroundStyle(.orange) }
                }
            }
            if let saved {
                NavigationLink(value: AppRoute.appliance(saved)) { Label(copy.history, systemImage: "checkmark.circle.fill") }
            } else if appliances.count >= 3 && !store.isPro {
                NavigationLink(value: AppRoute.paywall) { Text("FixLens Pro") }
            } else {
                Button(copy.save) { save() }
                    .disabled(type == .unknown || model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if !error.isEmpty { Text(error).foregroundStyle(.red) }
        }
        .navigationTitle(copy.add)
#if DEBUG && targetEnvironment(simulator)
        .onAppear {
            if ProcessInfo.processInfo.environment["FIXLENS_CAPTURE"] != nil {
                site = "01"
                model = "WM 4200"
                type = .washingMachine
            }
        }
#endif
        .onChange(of: model) { _, value in
            saved = nil
            if let match = InspectionCopy(locale).suggest(value) { type = match }
        }
        .onChange(of: type) { saved = nil }
        .onChange(of: site) { saved = nil }
        .onChange(of: due) { saved = nil }
    }

    private func save() {
        let label = String(model.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100))
        let address = store.activePlan == .propertyProMonthly ? String(site.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)) : ""
        let item = Appliance(applianceType: type, modelPlaceholder: label, healthScore: 0)
        item.propertyName = address
        context.insert(item)
        let task = MaintenanceTask(applianceId: item.id, title: label + " · " + InspectionCopy(locale).check,
                                   dueDate: due, safetyLevel: type.isHighRisk ? .professionalOnly : .normal)
        context.insert(task)
        do {
            try context.save()
            saved = item.id
            error = ""
            if UserDefaults.standard.bool(forKey: "maintenanceNotificationsEnabled") {
                Task { await NotificationScheduler().scheduleReminder(for: task) }
            }
        } catch {
            context.rollback()
            self.error = error.localizedDescription
        }
    }
}
