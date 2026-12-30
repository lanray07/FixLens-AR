import Foundation

enum SafetyPolicy {
    static var educationalDisclaimer: String { tr("FixLens AR is an educational maintenance tool only. It is not professional repair advice, gas engineering advice, electrical certification, or a replacement for qualified tradespeople.") }

    static var professionalEscalation: String { tr("Stop and contact a qualified professional if you see gas, burning smells, exposed wiring, leaks near electrics, sealed-system parts, high voltage, carbon monoxide warnings, or anything you are unsure about.") }

    static func warnings(for applianceType: ApplianceType) -> [String] {
        var warnings = [
            tr("Follow the manufacturer manual before performing any maintenance."),
            tr("Switch off and isolate appliances only where the manual says it is safe to do so."),
            tr("Do not open sealed systems or bypass safety devices.")
        ]

        if applianceType.isHighRisk {
            warnings.insert(tr("Professional escalation recommended for gas, boiler, high-voltage, HVAC, or safety-critical work."), at: 0)
            warnings.append(tr("FixLens AR can help identify external labels, filters, controls, and safe observation points, but it will not guide dangerous repair procedures."))
        }

        if applianceType == .electricalPanel {
            warnings.insert(tr("Do not remove electrical panel covers or touch internal wiring."), at: 0)
        }

        if applianceType == .boiler || applianceType == .hob || applianceType == .waterHeater {
            warnings.insert(tr("Do not attempt gas adjustments, combustion checks, flue work, or pressure-related repairs."), at: 0)
        }

        return warnings
    }

    static func escalationAdvice(for applianceType: ApplianceType) -> String {
        applianceType.isHighRisk ? professionalEscalation : tr("Use FixLens AR for routine maintenance guidance only. Escalate to a professional if the issue appears unsafe, hidden, sealed, or outside routine care.")
    }

    static func safeActionSummary(for applianceType: ApplianceType) -> String {
        if applianceType.isHighRisk {
            return tr("Safe guidance is limited to external inspection, label reading, routine cleaning where manufacturer-approved, and professional escalation.")
        }
        return tr("Safe guidance focuses on routine cleaning, visual checks, manufacturer-approved filter care, reminders, and maintenance record keeping.")
    }
}
