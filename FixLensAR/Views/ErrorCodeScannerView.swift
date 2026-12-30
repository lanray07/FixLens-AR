import SwiftData
import SwiftUI

struct ErrorCodeScannerView: View {
    @EnvironmentObject private var services: AppServices
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel = ErrorCodeScannerViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionHeader(
                    title: tr("Error Code Scanner"),
                    subtitle: tr("Read display text and check the code against your model manual."),
                    icon: "text.viewfinder"
                )

                GlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Picker(tr("Appliance"), selection: $viewModel.selectedType) {
                            ForEach(ApplianceType.allCases.filter { $0 != .unknown }) { type in
                                Text(type.displayName).tag(type)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(.white)

                        TextField(tr("Code"), text: $viewModel.code)
                            .textInputAutocapitalization(.characters)
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                        HStack(spacing: 12) {
                            ReadLabelButton(value: $viewModel.code)

                            Button {
                                Task {
                                    await viewModel.interpret(service: services.errorCodes, context: modelContext)
                                }
                            } label: {
                                Label(tr("Review"), systemImage: "sparkles")
                                    .font(.headline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(FixLensTheme.emerald, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                    .foregroundStyle(.black)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if !viewModel.recognizedText.isEmpty {
                    ReportPreviewView(title: tr("Recognized display text"), rows: viewModel.recognizedText)
                }

                if viewModel.isLoading {
                    LoadingStateView(title: tr("Interpreting code"))
                }

                if let errorMessage = viewModel.errorMessage {
                    ErrorStateView(message: errorMessage)
                }

                if let result = viewModel.result {
                    ErrorCodeCard(result: result)
                    SafetyBanner(title: tr("Error-code safety guidance"), warnings: result.warnings + [result.escalationAdvice])
                }
            }
            .padding(20)
        }
        .background(PremiumBackground())
        .navigationTitle(tr("Error Code"))
        .onChange(of: viewModel.code) { viewModel.result = nil }
        .onChange(of: viewModel.selectedType) { viewModel.result = nil }
    }
}
