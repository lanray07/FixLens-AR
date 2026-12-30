import RealityKit
import SwiftUI

struct ARMaintenanceView: UIViewRepresentable {
    @ObservedObject var engine: AROverlayEngine
    let applianceType: ApplianceType

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        DispatchQueue.main.async { engine.configure(arView, type: applianceType) }
        return arView
    }

    func updateUIView(_ arView: ARView, context: Context) {

    }

    static func dismantleUIView(_ arView: ARView, coordinator: ()) {
        arView.session.pause()
    }
}
