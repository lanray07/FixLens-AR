import ARKit
import Foundation
import RealityKit
import UIKit

@MainActor
final class AROverlayEngine: NSObject, ObservableObject {
    @Published var instructionSteps: [ARInstructionStep] = []
    @Published var trackingState = tr("Move the camera toward the appliance")
    @Published var isARSupported = ARWorldTrackingConfiguration.isSupported

    @Published var selected = 0
    private var pins: [Int: AnchorEntity] = [:]

    func configure(_ view: ARView, type: ApplianceType) {
        instructionSteps = ComponentLabelingEngine().steps(for: type)
        pins.removeAll()
        guard isARSupported else { trackingState = tr("AR unavailable"); return }
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        view.session.run(config)
        trackingState = tr("Choose a component and tap its visible location")
        view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(place(_:))))
    }

    @objc private func place(_ tap: UITapGestureRecognizer) {
        guard let view = tap.view as? ARView, instructionSteps.indices.contains(selected) else { return }
        guard let hit = view.raycast(from: tap.location(in: view), allowing: .existingPlaneGeometry, alignment: .any).first else {
            trackingState = tr("Move slowly until a flat surface is detected")
            return
        }
        let step = instructionSteps[selected]
        pins[selected]?.removeFromParent()
        let anchor = AnchorEntity(world: hit.worldTransform)
        let material = UnlitMaterial(color: step.isWarningZone ? .systemOrange : .systemTeal)
        anchor.addChild(ModelEntity(mesh: .generateSphere(radius: 0.012), materials: [material]))
        let text = MeshResource.generateText(step.component, extrusionDepth: 0.001, font: .systemFont(ofSize: 0.018))
        let label = ModelEntity(mesh: text, materials: [material])
        label.position = SIMD3(0.015, 0.01, 0)
        if let camera = view.session.currentFrame?.camera {
            label.orientation = simd_quatf(hit.worldTransform).inverse * simd_quatf(camera.transform)
        }
        anchor.addChild(label)
        view.scene.addAnchor(anchor)
        pins[selected] = anchor
        trackingState = "\(pins.count)/\(instructionSteps.count) · \(step.component)"
    }
}

final class ApplianceTrackingEngine {
    func trackingHint(for applianceType: ApplianceType) -> String {
        if applianceType.isHighRisk {
            return tr("Keep distance and scan external labels, controls, and warning indicators only.")
        }
        return tr("Pins mark your selections. Confirm each location using the model manual.")
    }
}

final class ComponentLabelingEngine {
    func steps(for applianceType: ApplianceType) -> [ARInstructionStep] {
        applianceType.maintenanceComponents.enumerated().map { index, component in
            ARInstructionStep(
                number: index + 1,
                component: component,
                title: component,
                detail: detail(for: component, applianceType: applianceType),
                isWarningZone: applianceType.isHighRisk && index > 1
            )
        }
    }

    private func detail(for component: String, applianceType: ApplianceType) -> String {
        if applianceType.isHighRisk {
            return tr("Identify this external area only. Stop before covers, sealed parts, gas, electrical, or high-voltage components.")
        }
        return tr("Inspect this area for debris, wear, warning indicators, or cleaning needs approved by the manufacturer.")
    }
}
