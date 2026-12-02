import SwiftUI

enum ExportScope: String, CaseIterable, Identifiable {
    case all
    case selected

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All visible bodies"
        case .selected: return "Selected body"
        }
    }
}

struct ExportSheet: View {
    @ObservedObject var model: CADModel
    var onReady: (URL) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var format: MeshExportFormat = .stl
    @State private var scope: ExportScope = .all
    @State private var errorMessage: String?

    private var bodies: [CADBody] {
        if scope == .selected, let id = model.selectedBodyID {
            return model.project.bodies.filter { $0.id == id }
        }
        return model.project.bodies.filter(\.isVisible)
    }

    private var triangles: Int {
        bodies.reduce(0) { $0 + $1.triangleCount }
    }

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(
                title: "Export",
                subtitle: "Local mesh files, ready for printing or another app.",
                onClose: { dismiss() }
            )
            DividerLine()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 9) {
                        SectionLabel(text: "Format")
                        HStack(spacing: 8) {
                            ForEach(MeshExportFormat.allCases) { item in
                                Button {
                                    format = item
                                    Haptic.select()
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.title)
                                            .font(.arc(14, weight: .semibold, rounded: true))
                                            .foregroundStyle(format == item ? Arc.text : Arc.textSecondary)
                                        Text(item.detail)
                                            .font(.arc(9))
                                            .foregroundStyle(Arc.textTertiary)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(format == item ? Arc.accent.opacity(0.09) : Color.white.opacity(0.035))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(format == item ? Arc.accent.opacity(0.5) : Arc.stroke, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        SectionLabel(text: "Include")
                        HStack(spacing: 8) {
                            ForEach(ExportScope.allCases) { item in
                                ChoiceChip(title: item.title, selected: scope == item) {
                                    scope = item
                                }
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        MetricCell(value: "\(bodies.count)", label: "BODIES")
                        MetricCell(value: triangles.formatted(), label: "TRIANGLES")
                        MetricCell(value: "MM", label: "UNITS")
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "lock.shield")
                            .font(.system(size: 12))
                            .foregroundStyle(Arc.success)
                        Text("Exported with the system share sheet. Arcsmith never uploads your models.")
                            .font(.arc(10))
                            .foregroundStyle(Arc.textTertiary)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.arc(10))
                            .foregroundStyle(Arc.danger)
                    }
                }
                .padding(20)
            }
            DividerLine()
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(ArcSecondaryButtonStyle())
                Spacer()
                Button {
                    export()
                } label: {
                    Label("Create \(format.title)", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(ArcPrimaryButtonStyle())
                .disabled(bodies.isEmpty)
                .opacity(bodies.isEmpty ? 0.4 : 1)
            }
            .padding(16)
        }
        .background(Arc.backgroundRaised)
        .presentationDetents([.height(620)])
        .presentationDragIndicator(.visible)
    }

    private func export() {
        let url = model.store.exportURL(name: model.project.name, ext: format.fileExtension)
        do {
            try MeshIO.write(
                format: format,
                bodies: bodies,
                projectName: model.project.name,
                to: url
            )
            Haptic.success()
            dismiss()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                onReady(url)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct MetricCell: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.arcMono(14, weight: .semibold))
                .foregroundStyle(Arc.text)
            Text(label)
                .font(.arc(8, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(Arc.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.035)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Arc.stroke, lineWidth: 1))
    }
}
