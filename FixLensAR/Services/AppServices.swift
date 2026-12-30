import Foundation
import SwiftUI

@MainActor
final class AppServices: ObservableObject {
    let troubleshooting: any TroubleshootingService
    let maintenanceGuides: any MaintenanceGuideService
    let errorCodes: any ErrorCodeService
    let applianceHealth: any ApplianceHealthService
    let voiceAssistant: any VoiceAssistantService
    let notifications: NotificationScheduler
    let pdfReports: PDFReportService
    let subscriptionStore: SubscriptionStore

    init(
        troubleshooting: any TroubleshootingService,
        maintenanceGuides: any MaintenanceGuideService,
        errorCodes: any ErrorCodeService,
        applianceHealth: any ApplianceHealthService,
        voiceAssistant: any VoiceAssistantService,
        notifications: NotificationScheduler,
        pdfReports: PDFReportService,
        subscriptionStore: SubscriptionStore
    ) {
        self.troubleshooting = troubleshooting
        self.maintenanceGuides = maintenanceGuides
        self.errorCodes = errorCodes
        self.applianceHealth = applianceHealth
        self.voiceAssistant = voiceAssistant
        self.notifications = notifications
        self.pdfReports = pdfReports
        self.subscriptionStore = subscriptionStore
    }

    static func local(subscriptionStore: SubscriptionStore) -> AppServices {
        let guide = LocalGuideService()
        return AppServices(
            troubleshooting: guide,
            maintenanceGuides: guide,
            errorCodes: guide,
            applianceHealth: guide,
            voiceAssistant: guide,
            notifications: NotificationScheduler(),
            pdfReports: PDFReportService(),
            subscriptionStore: subscriptionStore
        )
    }
}
