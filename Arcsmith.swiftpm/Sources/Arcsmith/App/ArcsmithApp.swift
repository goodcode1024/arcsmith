import SwiftUI

@main
struct ArcsmithApp: App {
    @StateObject private var app = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView(app: app)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @ObservedObject var app: AppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Arc.background.ignoresSafeArea()

            if let model = app.activeModel {
                EditorView(model: model) {
                    app.closeActive()
                }
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            } else {
                LibraryView(app: app)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: app.activeModel?.project.id)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                app.activeModel?.saveNow()
            }
        }
        .onAppear {
            handleLaunchArguments()
        }
        .alert("Arcsmith", isPresented: Binding(
            get: { app.errorMessage != nil },
            set: { if !$0 { app.errorMessage = nil } }
        )) {
            Button("OK") { app.errorMessage = nil }
        } message: {
            Text(app.errorMessage ?? "Something went wrong.")
        }
    }

    private func handleLaunchArguments() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("--demoSample") || arguments.contains("--demoSketch") else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            app.openSample()
        }
        if arguments.contains("--demoSketch") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                app.activeModel?.setTool(.sketch)
                app.activeModel?.setSketchTool(.rectangle)
                app.activeModel?.requestCamera(.iso)
            }
        }
        #endif
    }
}
