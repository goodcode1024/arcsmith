import SwiftUI

struct HelpSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(
                title: "Precision, in your hands",
                subtitle: "A short guide to the Arcsmith studio.",
                onClose: { dismiss() }
            )
            DividerLine()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        BrandMark(size: 54)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Arcsmith · 弧匠")
                                .font(.arc(18, weight: .semibold, rounded: true))
                                .foregroundStyle(Arc.text)
                            Text("A native iPad solid modeller. No account, no cloud, no API.")
                                .font(.arc(11))
                                .foregroundStyle(Arc.textSecondary)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .arcPanel(radius: 18, raised: true)

                    helpSection(
                        title: "Navigate",
                        symbol: "hand.draw",
                        rows: [
                            ("One finger drag", "Orbit the camera"),
                            ("Pinch", "Zoom in and out"),
                            ("Two finger drag", "Pan the camera"),
                            ("Double tap", "Frame the whole design")
                        ]
                    )

                    helpSection(
                        title: "Apple Pencil",
                        symbol: "pencil.tip",
                        rows: [
                            ("Draw", "One finger or Pencil draws on the sketch plane"),
                            ("Hover", "A snapped cursor previews the exact point"),
                            ("Double tap", "Toggle between Sketch and Select"),
                            ("Precision", "Points snap to 1 mm and to existing vertices")
                        ]
                    )

                    helpSection(
                        title: "Modelling",
                        symbol: "cube",
                        rows: [
                            ("Solid", "Add boxes, cylinders, spheres, cones and tori"),
                            ("Sketch", "Draw lines, rectangles and circles on a plane"),
                            ("Extrude", "Turn a closed profile into a new solid or a boolean"),
                            ("Boolean", "Union, subtract or intersect two selected solids"),
                            ("Inspect", "Slide position, rotation and scale; assign materials")
                        ]
                    )

                    HStack(spacing: 10) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(Arc.success)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Your work stays here")
                                .font(.arc(12, weight: .semibold, rounded: true))
                                .foregroundStyle(Arc.text)
                            Text("Projects are stored as local documents. Arcsmith links no networking framework and makes no API calls.")
                                .font(.arc(10))
                                .foregroundStyle(Arc.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(Arc.success.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .strokeBorder(Arc.success.opacity(0.16), lineWidth: 1)
                    )

                    HStack {
                        Text("ARC SMITH 1.0 · iPADOS 17+")
                            .font(.arc(8, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Arc.textTertiary)
                        Spacer()
                        Text("Made for the studio")
                            .font(.arc(9))
                            .foregroundStyle(Arc.textTertiary)
                    }
                }
                .padding(20)
            }
        }
        .background(Arc.backgroundRaised)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func helpSection(title: String, symbol: String, rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Arc.accent)
                SectionLabel(text: title)
            }
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { item in
                    HStack(alignment: .top, spacing: 10) {
                        Text(item.element.0)
                            .font(.arc(11, weight: .medium))
                            .foregroundStyle(Arc.textSecondary)
                            .frame(width: 120, alignment: .leading)
                        Text(item.element.1)
                            .font(.arc(11))
                            .foregroundStyle(Arc.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 7)
                    if item.offset < rows.count - 1 {
                        DividerLine()
                    }
                }
            }
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.03)))
        }
    }
}
