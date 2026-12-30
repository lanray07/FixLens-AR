import Foundation
import UIKit

struct MaintenanceReportPayload {
    let title: String
    let subtitle: String
    let generatedAt: Date
    let appliances: [Appliance]
    let tasks: [MaintenanceTask]
    let safetyNotes: [String]
}

final class PDFReportService {
    func makeReport(payload: MaintenanceReportPayload) throws -> URL {
        let pageBounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)
        let safeTitle = payload.title.replacingOccurrences(of: " ", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safeTitle)-\(UUID().uuidString.prefix(8)).pdf")

        try renderer.writePDF(to: url) { context in
            draw(payload: payload, in: pageBounds, context: context)
        }

        return url
    }

    private func draw(payload: MaintenanceReportPayload, in bounds: CGRect, context: UIGraphicsPDFRendererContext) {
        var y: CGFloat = 44
        context.beginPage()
        func line(_ value: String, heading: Bool = false) {
            let font = UIFont.systemFont(ofSize: heading ? 16 : 12, weight: heading ? .bold : .regular)
            let height = value.height(constrainedTo: bounds.width - 88, font: font)
            if y + height > bounds.height - 44 { context.beginPage(); y = 44 }
            y = draw(value, at: y, in: bounds, margin: 44, font: font, color: heading ? .systemBlue : .black) + 8
        }
        line("FixLens AR · " + payload.generatedAt.formatted(), heading: true)
        for item in payload.appliances {
            line([item.propertyName ?? "", item.applianceType.displayName, item.modelPlaceholder].filter { !$0.isEmpty }.joined(separator: " · "), heading: true)
            for task in payload.tasks where task.applianceId == item.id {
                let date = task.completedAt ?? task.dueDate
                let state = task.category == "Observation" ? "Observation" : (task.completed ? "Completed" : "Due")
                line(state + " · " + date.formatted() + " · " + task.title.components(separatedBy: .newlines).joined(separator: " "))
            }
        }
        for note in payload.safetyNotes { line(note) }
    }

    @discardableResult
    private func draw(_ text: String, at y: CGFloat, in bounds: CGRect, margin: CGFloat, font: UIFont, color: UIColor) -> CGFloat {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ]
        let rect = CGRect(x: margin, y: y, width: bounds.width - margin * 2, height: bounds.height - y)
        (text as NSString).draw(in: rect, withAttributes: attributes)
        return y + text.height(constrainedTo: rect.width, font: font) + 2
    }
}

private extension String {
    func height(constrainedTo width: CGFloat, font: UIFont) -> CGFloat {
        let rect = (self as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font],
            context: nil
        )
        return ceil(rect.height)
    }
}
