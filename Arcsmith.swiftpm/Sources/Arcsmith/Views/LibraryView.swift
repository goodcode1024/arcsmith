import SwiftUI

struct LibraryView: View {
    @ObservedObject var app: AppModel
    @State private var showNewProject = false
    @State private var newProjectName = "Untitled Study"
    @State private var renameTarget: ProjectSummary?
    @State private var renameDraft = ""
    @State private var deleteTarget: ProjectSummary?
    @State private var showHelp = false

    var body: some View {
        ZStack {
            libraryBackground
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 30) {
                    header
                    hero
                    featureStrip
                    recentSection
                    footer
                }
                .padding(.horizontal, 30)
                .padding(.top, 24)
                .padding(.bottom, 36)
                .frame(maxWidth: 1240)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showHelp) {
            HelpSheet()
        }
    }

    private var libraryBackground: some View {
        ZStack {
            Arc.background
            LinearGradient(
                colors: [Color(hex: 0x111923), Arc.background, Color(hex: 0x07090C)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [Arc.accent.opacity(0.10), Color.clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 760
            )
            RadialGradient(
                colors: [Arc.cyan.opacity(0.05), Color.clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 620
            )
            GeometryReader { proxy in
                Path { path in
                    let step: CGFloat = 54
                    var x: CGFloat = 0
                    while x < proxy.size.width {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: proxy.size.height))
                        x += step
                    }
                    var y: CGFloat = 0
                    while y < proxy.size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                        y += step
                    }
                }
                .stroke(Color.white.opacity(0.018), lineWidth: 0.5)
            }
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(spacing: 14) {
            BrandMark(size: 40)
            VStack(alignment: .leading, spacing: 0) {
                Text("Arcsmith")
                    .font(.arc(21, weight: .semibold, rounded: true))
                    .foregroundStyle(Arc.text)
                    .tracking(0.8)
                Text("弧匠 · PRECISION CAD FOR iPAD")
                    .font(.arc(8, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(Arc.textTertiary)
            }

            ArcPill(text: "ON-DEVICE ONLY", color: Arc.success, filled: true)
                .padding(.leading, 4)

            Spacer()

            Button {
                showHelp = true
            } label: {
                Image(systemName: "questionmark.circle")
            }
            .buttonStyle(ArcIconButtonStyle(size: 36))

            Button {
                newProjectName = "Untitled Study"
                showNewProject = true
            } label: {
                Label("New Project", systemImage: "plus")
                    .font(.arc(12, weight: .semibold, rounded: true))
            }
            .buttonStyle(ArcPrimaryButtonStyle(compact: true))
        }
        .alert("New Project", isPresented: $showNewProject) {
            TextField("Project name", text: $newProjectName)
            Button("Cancel", role: .cancel) {}
            Button("Create") {
                app.createProject(named: newProjectName)
                newProjectName = "Untitled Study"
            }
        } message: {
            Text("A local document stored in Arcsmith. Nothing leaves this iPad.")
        }
    }

    private var hero: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Arc.accent)
                        .frame(width: 5, height: 5)
                    Text("DIRECT MODELLING STUDIO")
                        .font(.arc(9, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(Arc.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Shape ideas.")
                        .font(.arc(42, weight: .semibold, rounded: true))
                        .foregroundStyle(Arc.text)
                    Text("Keep them yours.")
                        .font(.arc(42, weight: .semibold, rounded: true))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Arc.accent, Arc.accentSoft],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                }

                Text("A native iPad solid modeller built around touch and Apple Pencil. Sketch, extrude, boolean and export — entirely on this device.")
                    .font(.arc(13))
                    .foregroundStyle(Arc.textSecondary)
                    .lineSpacing(3)
                    .frame(maxWidth: 440, alignment: .leading)

                HStack(spacing: 9) {
                    Button {
                        newProjectName = "Untitled Study"
                        showNewProject = true
                    } label: {
                        Label("Start a design", systemImage: "plus")
                    }
                    .buttonStyle(ArcPrimaryButtonStyle())

                    Button {
                        app.openSample()
                    } label: {
                        Label("Open the sample", systemImage: "cube.transparent")
                    }
                    .buttonStyle(ArcSecondaryButtonStyle())
                }
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HeroArtwork()
                .frame(width: 220, height: 230)
        }
        .padding(28)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x161E29), Color(hex: 0x0C1017)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RadialGradient(
                    colors: [Arc.accent.opacity(0.12), Color.clear],
                    center: .trailing,
                    startRadius: 20,
                    endRadius: 520
                )
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(Arc.strokeStrong, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 30, y: 16)
    }

    private var featureStrip: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 210, maximum: 360), spacing: 12)],
            spacing: 12
        ) {
            FeatureTile(
                symbol: "pencil.tip",
                title: "Pencil-first",
                detail: "Hover snapping, precise strokes and double-tap mode switching."
            )
            FeatureTile(
                symbol: "cube.transparent",
                title: "Real solids",
                detail: "Sketch, extrude, boolean and measure with the local mesh kernel."
            )
            FeatureTile(
                symbol: "lock.shield",
                title: "Private by default",
                detail: "No account, no cloud, no API. Every project stays on this iPad."
            )
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Your studio")
                        .font(.arc(20, weight: .semibold, rounded: true))
                        .foregroundStyle(Arc.text)
                    Text("Local projects, newest first.")
                        .font(.arc(11))
                        .foregroundStyle(Arc.textTertiary)
                }
                Spacer()
                Text("\(app.summaries.count) PROJECT\(app.summaries.count == 1 ? "" : "S")")
                    .font(.arc(8, weight: .semibold))
                    .tracking(1.1)
                    .foregroundStyle(Arc.textTertiary)
            }

            if app.summaries.isEmpty {
                emptyState
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 250, maximum: 360), spacing: 14)],
                    spacing: 14
                ) {
                    ForEach(app.summaries) { summary in
                        ProjectCard(
                            summary: summary,
                            onOpen: { app.open(summary) },
                            onRename: {
                                renameTarget = summary
                                renameDraft = summary.name
                            },
                            onDuplicate: { app.duplicate(summary) },
                            onDelete: { deleteTarget = summary }
                        )
                    }
                }
            }
        }
        .alert("Rename Project", isPresented: Binding(
            get: { renameTarget != nil },
            set: { if !$0 { renameTarget = nil } }
        )) {
            TextField("Project name", text: $renameDraft)
            Button("Cancel", role: .cancel) { renameTarget = nil }
            Button("Rename") {
                if let target = renameTarget {
                    app.rename(target, to: renameDraft)
                }
                renameTarget = nil
            }
        }
    }

    private var emptyState: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Arc.accent.opacity(0.10))
                    .frame(width: 58, height: 58)
                Image(systemName: "square.stack.3d.up")
                    .font(.system(size: 23, weight: .light))
                    .foregroundStyle(Arc.accent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Your first idea starts here")
                    .font(.arc(15, weight: .semibold, rounded: true))
                    .foregroundStyle(Arc.text)
                Text("Create a blank document or explore the finished headphone stand sample.")
                    .font(.arc(11))
                    .foregroundStyle(Arc.textSecondary)
            }
            Spacer()
            Button("Open sample") { app.openSample() }
                .buttonStyle(ArcSecondaryButtonStyle(compact: true))
            Button("New project") { showNewProject = true }
                .buttonStyle(ArcPrimaryButtonStyle(compact: true))
        }
        .padding(20)
        .arcPanel(radius: 20)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Image(systemName: "ipad.and.iphone.slash")
                .font(.system(size: 11))
            Text("iPad only · SwiftUI + SceneKit · 100% on-device · no API calls")
                .font(.arc(10))
            Spacer()
            Text("弧匠 1.0")
                .font(.arc(10, weight: .medium))
                .foregroundStyle(Arc.textTertiary)
        }
        .foregroundStyle(Arc.textTertiary)
        .padding(.top, 8)
        .alert("Delete Project?", isPresented: Binding(
            get: { deleteTarget != nil },
            set: { if !$0 { deleteTarget = nil } }
        )) {
            Button("Cancel", role: .cancel) { deleteTarget = nil }
            Button("Delete", role: .destructive) {
                if let target = deleteTarget {
                    app.delete(target)
                }
                deleteTarget = nil
            }
        } message: {
            Text("This permanently removes “\(deleteTarget?.name ?? "")” from this iPad.")
        }
    }
}

private struct FeatureTile: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Arc.accent)
                .frame(width: 32, height: 32)
                .background(Circle().fill(Arc.accent.opacity(0.09)))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.arc(12, weight: .semibold, rounded: true))
                    .foregroundStyle(Arc.text)
                Text(detail)
                    .font(.arc(10))
                    .foregroundStyle(Arc.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.025))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Arc.stroke, lineWidth: 1)
        )
    }
}

private struct HeroArtwork: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Arc.accent.opacity(0.12))
                .frame(width: 230, height: 230)
                .blur(radius: 52)

            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
                .frame(width: 250, height: 250)

            Circle()
                .trim(from: 0.08, to: 0.72)
                .stroke(
                    AngularGradient(colors: [Arc.accent, Arc.cyan, Arc.accent], center: .center),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                )
                .frame(width: 282, height: 282)
                .rotationEffect(.degrees(-20))

            ForEach(0..<4) { index in
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Arc.cyan.opacity(0.14 - Double(index) * 0.025), lineWidth: 1)
                    .frame(width: 150 + CGFloat(index) * 26, height: 150 + CGFloat(index) * 26)
                    .rotationEffect(.degrees(45))
            }

            BrandMark(size: 172, showBorder: false)
                .rotationEffect(.degrees(-4))
                .shadow(color: Arc.accent.opacity(0.35), radius: 40)

            VStack {
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(Arc.cyan).frame(width: 4, height: 4)
                    Text("SKETCH → SOLID")
                        .font(.arc(8, weight: .semibold))
                        .tracking(1.4)
                        .foregroundStyle(Arc.textTertiary)
                }
                .padding(.bottom, 6)
            }
        }
    }
}

private struct ProjectCard: View {
    let summary: ProjectSummary
    var onOpen: () -> Void
    var onRename: () -> Void
    var onDuplicate: () -> Void
    var onDelete: () -> Void

    private var accentHue: Double {
        Double(abs(summary.id.uuidString.hashValue % 40)) / 40.0
    }

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    LinearGradient(
                        colors: [
                            Color(hue: 0.07 + accentHue * 0.06, saturation: 0.35, brightness: 0.28),
                            Color(hex: 0x0C1016)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    GeometryReader { proxy in
                        Path { path in
                            let step: CGFloat = 22
                            var x: CGFloat = 0
                            while x < proxy.size.width {
                                path.move(to: CGPoint(x: x, y: 0))
                                path.addLine(to: CGPoint(x: x, y: proxy.size.height))
                                x += step
                            }
                            var y: CGFloat = 0
                            while y < proxy.size.height {
                                path.move(to: CGPoint(x: 0, y: y))
                                path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                                y += step
                            }
                        }
                        .stroke(Color.white.opacity(0.05), lineWidth: 0.5)
                    }

                    BrandMark(size: 74, showBorder: false)
                        .opacity(0.95)
                        .padding(18)

                    HStack {
                        Spacer()
                        if summary.isSample {
                            ArcPill(text: "SAMPLE", color: Arc.accent, filled: true)
                                .padding(12)
                        }
                    }
                }
                .frame(height: 122)
                .clipped()

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(summary.name)
                            .font(.arc(14, weight: .semibold, rounded: true))
                            .foregroundStyle(Arc.text)
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Arc.textTertiary)
                    }
                    HStack(spacing: 8) {
                        Text("\(summary.bodyCount) bodies")
                        Text("·")
                        Text(summary.relativeDate)
                    }
                    .font(.arc(9))
                    .foregroundStyle(Arc.textTertiary)
                }
                .padding(14)
            }
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Arc.panel)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Arc.stroke, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(action: onRename) {
                Label("Rename", systemImage: "pencil")
            }
            Button(action: onDuplicate) {
                Label("Duplicate", systemImage: "square.on.square")
            }
            Divider()
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
