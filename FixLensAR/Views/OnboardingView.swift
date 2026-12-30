import SwiftData
import SwiftUI

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel = OnboardingViewModel()

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("FixLens AR")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(tr("Start your appliance log."))
                        .font(.title3.weight(.medium))
                        .foregroundStyle(FixLensTheme.secondaryText)
                    Text(tr("Read model labels, record observations and plan checks."))
                        .font(.headline)
                        .foregroundStyle(FixLensTheme.emerald)
                }
                .padding(.top, 36)

                SafetyBanner(title: tr("Safety-first guidance"), warnings: [
                    SafetyPolicy.educationalDisclaimer,
                    SafetyPolicy.professionalEscalation
                ])

                GlassCard {
                    VStack(alignment: .leading, spacing: 18) {
                        SectionHeader(title: tr("Your role"), subtitle: tr("FixLens builds the dashboard around how you care for property."), icon: "person.crop.circle.badge.checkmark")
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(UserRole.allCases) { role in
                                SelectableOptionButton(
                                    title: tr(role.rawValue),
                                    isSelected: viewModel.selectedRole == role
                                ) {
                                    viewModel.selectedRole = role
                                }
                            }
                        }
                    }
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 18) {
                        SectionHeader(title: tr("Property profile"), subtitle: tr("Set the maintenance rhythm for this home."), icon: "building.2")
                        Picker(tr("Property type"), selection: $viewModel.selectedPropertyType) {
                            ForEach(PropertyType.allCases) { type in
                                Text(tr(type.rawValue)).tag(type)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(.white)

                        Stepper(value: $viewModel.applianceCount, in: 1...80) {
                            HStack {
                                Text(tr("Appliances"))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("\(viewModel.applianceCount)")
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(FixLensTheme.electricBlue)
                            }
                        }
                    }
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 18) {
                        SectionHeader(title: tr("Maintenance goals"), subtitle: tr("Choose what FixLens should optimize for."), icon: "scope")
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(MaintenanceGoal.allCases) { goal in
                                SelectableOptionButton(
                                    title: tr(goal.rawValue),
                                    isSelected: viewModel.selectedGoals.contains(goal)
                                ) {
                                    viewModel.toggleGoal(goal)
                                }
                            }
                        }
                    }
                }

                PrimaryActionButton(title: tr("Generate Home Profile"), systemImage: "sparkles") {
                    viewModel.complete(context: modelContext)
                }
                .padding(.bottom, 32)
            }
            .padding(.horizontal, 20)
        }
        .background(PremiumBackground())
    }
}

private struct SelectableOptionButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .black : .white)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 10)
                .background(isSelected ? FixLensTheme.emerald : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(isSelected ? FixLensTheme.emerald : Color.white.opacity(0.12), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }
}
