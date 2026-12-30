import Foundation


final class LocalGuideService: TroubleshootingService, MaintenanceGuideService, ErrorCodeService, ApplianceHealthService, VoiceAssistantService {
    func troubleshoot(applianceType: ApplianceType, symptoms: String, errorCode: String?) async throws -> TroubleshootingResult {
        let codeText = errorCode?.isEmpty == false ? " · " + (errorCode ?? "") : ""

        return TroubleshootingResult(
            summary: "\(applianceType.displayName) · \(symptoms)\(codeText)",
            possibleCauses: [tr("Cause unconfirmed. Check the exact model manual.")],
            maintenanceActions: safeMaintenanceActions(for: applianceType),
            warnings: SafetyPolicy.warnings(for: applianceType),
            escalationAdvice: SafetyPolicy.escalationAdvice(for: applianceType)
        )
    }

    func maintenanceGuides(for applianceType: ApplianceType) async throws -> [MaintenanceGuide] {
        let warnings = SafetyPolicy.warnings(for: applianceType)
        let difficulty: MaintenanceDifficulty = applianceType.isHighRisk ? .professional : .easy

        return [
            MaintenanceGuide(
                applianceType: applianceType,
                title: tr("Routine visual check"),
                estimatedTimeMinutes: 6,
                difficulty: .easy,
                requiredTools: [tr("Torch"), tr("Manufacturer manual")],
                safetyWarnings: warnings,
                steps: [
                    tr("Confirm the appliance is in a safe, normal operating state."),
                    tr("Check visible labels, displays, vents, and accessible controls."),
                    tr("Look for leaks, heat damage, unusual smells, or warning indicators."),
                    tr("Record findings in the appliance history.")
                ]
            ),
            MaintenanceGuide(
                applianceType: applianceType,
                title: applianceType.isHighRisk ? tr("Professional service preparation") : tr("Filter or surface care"),
                estimatedTimeMinutes: applianceType.isHighRisk ? 4 : 12,
                difficulty: difficulty,
                requiredTools: applianceType.isHighRisk ? [tr("Service history"), tr("Photos of labels")] : [tr("Microfibre cloth"), tr("Warm water"), tr("Manufacturer-approved cleaner")],
                safetyWarnings: warnings,
                steps: applianceType.isHighRisk ? [
                    tr("Photograph the external model label and any visible warning state."),
                    tr("Do not open covers, sealed panels, or safety-critical parts."),
                    tr("Book a qualified professional and share the saved report.")
                ] : [
                    tr("Power down only where the manufacturer manual recommends it."),
                    tr("Remove loose debris from accessible filter or surface areas."),
                    tr("Clean gently using manufacturer-approved materials."),
                    tr("Reassemble and log the maintenance date.")
                ]
            )
        ]
    }

    func interpretErrorCode(_ code: String, applianceType: ApplianceType) async throws -> ErrorCodeResult {

        return ErrorCodeResult(
            code: code.uppercased(),
            explanation: tr("This code may indicate a manufacturer-specific warning. FixLens AR treats error-code guidance as informational and recommends confirming with the appliance manual."),
            possibleCauses: [tr("Cause unconfirmed. Check the exact model manual.")],
            troubleshootingSteps: safeMaintenanceActions(for: applianceType),
            warnings: SafetyPolicy.warnings(for: applianceType),
            escalationAdvice: SafetyPolicy.escalationAdvice(for: applianceType)
        )
    }

    func evaluateHealth(for appliances: [Appliance], tasks: [MaintenanceTask]) async throws -> [HealthInsight] {

        return appliances.map { appliance in
            let relatedTasks = tasks.filter { $0.applianceId == appliance.id }
            let overdueCount = relatedTasks.filter { !$0.completed && $0.dueDate < .now }.count
            let open = relatedTasks.filter { !$0.completed }.sorted { $0.dueDate < $1.dueDate }

            return HealthInsight(
                applianceID: appliance.id,
                applianceName: appliance.modelPlaceholder,
                healthScore: appliance.healthScore,
                riskScore: overdueCount,
                insight: overdueCount > 0 ? tr("Maintenance is overdue. Prioritize routine checks and update the service log.") : tr("No overdue checks."),
                nextAction: open.first.map { $0.title + " · " + $0.dueDate.localDate } ?? tr("All tasks complete.")
            )
        }
    }

    func answerVoiceQuestion(_ transcript: String, applianceType: ApplianceType?) async throws -> VoiceAssistantResponse {
        let type = applianceType ?? .unknown

        return VoiceAssistantResponse(
            summary: type.displayName + " · " + transcript,
            spokenResponse: type.displayName + ". " + safeMaintenanceActions(for: type).joined(separator: " "),
            suggestedActions: safeMaintenanceActions(for: type),
            warnings: SafetyPolicy.warnings(for: type)
        )
    }

    private func safeMaintenanceActions(for applianceType: ApplianceType) -> [String] {
        if applianceType.isHighRisk {
            return [
                tr("Record the external label and any displayed warnings."),
                tr("Do not open sealed panels, gas components, electrical internals, or high-voltage areas."),
                tr("Contact a qualified professional if the warning persists or the appliance appears unsafe.")
            ]
        }

        return [
            tr("Visible components") + " · " + applianceType.maintenanceComponents.joined(separator: ", "),
            tr("Clean only manufacturer-approved parts."),
            tr("Log the result and schedule the next maintenance reminder.")
        ]
    }
}
