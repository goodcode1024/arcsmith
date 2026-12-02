import SwiftUI

struct EditorView: View {
    @ObservedObject var model: CADModel
    var onClose: () -> Void

    @State private var showPrimitive = false
    @State private var showBoolean = false
    @State private var showExtrude = false
    @State private var showExport = false
    @State private var showHelp = false
    @State private var showInspector = true
    @State private var showRenameProject = false
    @State private var projectNameDraft = ""
    @State private var shareURL: URL?
    @State private var showShare = false

    var body: some View {
        GeometryReader { geometry in
            let isNarrow = geometry.size.width < 980
            ZStack {
                studioBackground

                ViewportView(model: model) {
                    togglePencilMode()
                }
                .ignoresSafeArea()

                if model.project.bodies.isEmpty, !model.isSketching {
                    EmptySceneHint(
                        onAdd: { showPrimitive = true },
                        onSample: { model.loadSampleIntoProject() }
                    )
                    .frame(maxWidth: 460)
                    .offset(y: 12)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                VStack(spacing: 0) {
                    TopBar(
                        model: model,
                        showInspector: $showInspector,
                        onBack: {
                            model.saveNow()
                            onClose()
                        },
                        onRename: {
                            projectNameDraft = model.project.name
                            showRenameProject = true
                        },
                        onExport: { showExport = true },
                        onHelp: { showHelp = true }
                    )
                    .padding(.horizontal, 16)
                    .padding(.top, 14)

                    Spacer()
                }

                HStack(alignment: .top, spacing: 0) {
                    ToolRail(
                        model: model,
                        onShapes: { showPrimitive = true },
                        onBooleans: { showBoolean = true },
                        onHelp: { showHelp = true }
                    )
                    .padding(.top, 84)
                    .padding(.leading, 16)

                    Spacer(minLength: 0)

                    if showInspector {
                        InspectorPanel(model: model)
                            .frame(maxHeight: max(320, geometry.size.height - 180))
                            .padding(.top, 84)
                            .padding(.trailing, 16)
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }

                VStack {
                    Spacer()
                    ContextBar(
                        model: model,
                        onAdd: { showPrimitive = true },
                        onExtrude: { showExtrude = true }
                    )
                    .padding(.leading, 96)
                    .padding(.trailing, showInspector && !isNarrow ? 326 : 18)
                    .padding(.bottom, 18)
                }

                if let toast = model.toast {
                    VStack {
                        ToastView(toast: toast)
                            .padding(.top, 82)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
                }
            }
            .onAppear {
                if isNarrow { showInspector = false }
            }
            .onChange(of: isNarrow) { _, narrow in
                if narrow { showInspector = false }
            }
            .animation(.easeInOut(duration: 0.22), value: model.toast)
        }
        .background(Arc.background)
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showPrimitive) {
            PrimitiveSheet(model: model)
        }
        .sheet(isPresented: $showBoolean) {
            BooleanSheet(model: model)
        }
        .sheet(isPresented: $showExtrude) {
            ExtrudeSheet(model: model)
        }
        .sheet(isPresented: $showExport) {
            ExportSheet(model: model) { url in
                shareURL = url
                showExport = false
                showShare = true
            }
        }
        .sheet(isPresented: $showHelp) {
            HelpSheet()
        }
        .sheet(isPresented: $showShare) {
            if let shareURL {
                ShareSheet(items: [shareURL])
            }
        }
        .alert("Rename Project", isPresented: $showRenameProject) {
            TextField("Project name", text: $projectNameDraft)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                model.renameProject(projectNameDraft)
            }
        }
        .onDisappear {
            model.saveNow()
        }
    }

    private var studioBackground: some View {
        ZStack {
            Arc.background
            LinearGradient(
                colors: [
                    Color(hex: 0x151D28),
                    Color(hex: 0x0A0D12),
                    Color(hex: 0x07090C)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [Arc.accent.opacity(0.10), Color.clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 620
            )
            RadialGradient(
                colors: [Arc.cyan.opacity(0.055), Color.clear],
                center: .bottomLeading,
                startRadius: 20,
                endRadius: 560
            )
        }
        .ignoresSafeArea()
    }

    private func togglePencilMode() {
        if model.activeTool == .sketch {
            model.finishSketch()
        } else {
            model.setTool(.sketch)
            model.requestCamera(.iso)
        }
    }
}
