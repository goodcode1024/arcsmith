import SwiftUI
import UIKit

struct ViewportView: UIViewRepresentable {
    @ObservedObject var model: CADModel
    var onPencilDoubleTap: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> CADSceneView {
        let view = CADSceneView(frame: .zero, options: nil)
        view.configure()
        wire(view, coordinator: context.coordinator)
        return view
    }

    func updateUIView(_ uiView: CADSceneView, context: Context) {
        wire(uiView, coordinator: context.coordinator)
        uiView.sync(
            project: model.project,
            selectedID: model.selectedBodyID,
            sketch: model.sketchDraft,
            measurement: model.measurement,
            tool: model.activeTool,
            showGrid: model.showGrid
        )
        if let request = model.cameraRequest {
            uiView.applyCameraRequest(request)
            context.coordinator.lastRequestID = request.id
        }
    }

    private func wire(_ view: CADSceneView, coordinator: Coordinator) {
        view.onSelect = { id in
            model.select(id)
        }
        view.onMeasurePoint = { point in
            model.addMeasurementPoint(point)
        }
        view.onSketchBegan = { point in
            model.sketchBegan(at: point)
        }
        view.onSketchMoved = { point in
            model.sketchMoved(to: point)
        }
        view.onSketchEnded = { point in
            model.sketchEnded(at: point)
        }
        view.onPencilDoubleTap = {
            onPencilDoubleTap()
        }
    }

    final class Coordinator {
        var lastRequestID: UUID?
    }
}

/// Thin wrapper around the system share sheet.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    var completion: (() -> Void)?

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in
            completion?()
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
