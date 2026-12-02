# Arcsmith · 弧匠

<p align="center">
  <img src="Docs/AppIcon.png" width="144" height="144" alt="Arcsmith app icon">
</p>

<p align="center">
  <strong>Shape ideas. Keep them yours.</strong><br>
  A native iPad solid modeller built around touch and Apple Pencil — no account, no cloud, no API.
</p>

<p align="center">
  <a href="https://github.com/goodcode1024/arcsmith/actions/workflows/build-unsigned-ipa.yml"><img alt="Build unsigned IPA" src="https://github.com/goodcode1024/arcsmith/actions/workflows/build-unsigned-ipa.yml/badge.svg"></a>
  <a href="https://github.com/goodcode1024/arcsmith/releases/tag/unsigned-latest"><img alt="Latest unsigned IPA" src="https://img.shields.io/badge/download-unsigned%20IPA-ffb35c"></a>
  <img alt="iPadOS 17+" src="https://img.shields.io/badge/iPadOS-17%2B-6fe7dd">
  <img alt="Swift 5.9" src="https://img.shields.io/badge/Swift-5.9-fa7343">
  <img alt="No network" src="https://img.shields.io/badge/network-none-7bd88f">
</p>

---

**Arcsmith** (弧匠, *hú jiàng*) is a focused, native iPad 3D modelling studio. It brings the
direct-modelling rhythm of a desktop CAD tool to a canvas you can hold: sketch a profile,
extrude it, combine solids with booleans, transform bodies directly, measure, and export a
print-ready mesh.

Everything runs on the iPad. The app links no networking framework, contains no analytics,
and never calls an external API. Projects are plain local JSON documents.

> **Scope, honestly:** this is a new, compact modeller — not a drop-in clone of Shapr3D's
> Parasolid-class kernel. It implements a real on-device triangle/BSP solid pipeline with a
> parametric workflow, primitives, sketch-to-solid, booleans, direct transforms, measurement,
> local documents and STL/OBJ export. The roadmap below lists the next kernel upgrades.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="Docs/Screenshots/library.png" width="270" alt="Arcsmith project library"></td>
    <td align="center"><img src="Docs/Screenshots/studio.png" width="270" alt="Arcsmith studio with the headphone stand sample"></td>
    <td align="center"><img src="Docs/Screenshots/sketch.png" width="270" alt="Arcsmith sketch mode toolbar"></td>
  </tr>
  <tr>
    <td align="center"><sub>Local project library</sub></td>
    <td align="center"><sub>Direct modelling studio</sub></td>
    <td align="center"><sub>Sketch → extrude workflow</sub></td>
  </tr>
</table>

## What is inside

| | |
|---|---|
| **iPad-only native UI** | SwiftUI shell, SceneKit studio viewport, dark precision-CAD visual language, portrait and landscape. |
| **Direct modelling** | Box, cylinder, sphere, cone and torus primitives with live parameter sliders. |
| **Sketch → solid** | Draw lines, rectangles and circles on the ground, front or side plane with 1 mm snapping and vertex snapping. Closed profiles extrude as new bodies or as union/subtract/intersect operations. |
| **Local mesh booleans** | A Swift port of BSP constructive solid geometry: union, subtract and intersect, with an 18k-triangle safety budget. |
| **Apple Pencil** | Pencil drawing on the sketch plane, Pencil hover snapped cursor, double-tap to toggle Sketch/Select, larger Pencil-friendly targets, and Palm rejection through UIKit. |
| **Inspect & transform** | Tap to select; adjust XYZ position, Y rotation and uniform scale; assign eight studio materials; visibility and lock controls. |
| **Measure** | Two-point measurements on surfaces or the grid, with an in-scene dimension label. |
| **Local documents** | A project library, rename/duplicate/delete, autosave, undo/redo, and JSON documents under the app's Documents folder. |
| **Export** | Binary STL for slicers and OBJ for mesh tools, all visible bodies or the selection. |
| **Sample** | A finished studio headphone stand opens in one tap so the viewport is never an empty demo. |

## Quick start

### Swift Playgrounds on iPad (live app preview)

1. Download or clone this repository.
2. Put the **`Arcsmith.swiftpm`** folder in the Files app (iCloud Drive or On My iPad).
3. Tap the folder to open it in **Swift Playgrounds**, then press **Run**.
4. The app builds and launches full-screen on the iPad. Rotate the device to try the landscape studio.

The Swift package is an App Playground project: `Package.swift` uses `AppleProductTypes` and
the executable target lives in `Sources/Arcsmith`. All app sources and the asset catalog are
inside that package, so edits made in Swift Playgrounds are the real app.

### Xcode

Open `Arcsmith.swiftpm/Package.swift` in Xcode 15/16 to run the app playground directly, or
generate a conventional Xcode project from `project.yml`:

```bash
brew install xcodegen
python3 Scripts/generate_assets.py
xcodegen generate
open Arcsmith.xcodeproj
```

Set your own development team in Xcode to run on a device. The app is configured as
`TARGETED_DEVICE_FAMILY = 2` (iPad only).

### Unsigned IPA from GitHub Actions

Every push to `main` runs [Build unsigned IPA](https://github.com/goodcode1024/arcsmith/actions/workflows/build-unsigned-ipa.yml):

1. Generates the app icon from `Scripts/generate_assets.py` (pure Python, no image dependencies).
2. Generates the Xcode project with XcodeGen.
3. Archives with `CODE_SIGNING_ALLOWED=NO`.
4. Packages `Payload/Arcsmith.app` into `Arcsmith-unsigned.ipa`.
5. Uploads the IPA as an Actions artifact and refreshes the
   [unsigned-latest release](https://github.com/goodcode1024/arcsmith/releases/tag/unsigned-latest).

The IPA is **unsigned**. Install it with AltStore, Sideloadly, TrollStore, or your own
signing workflow. A free Apple developer account normally signs apps for 7 days at a time.
The repository never stores certificates or provisioning profiles.

## Using the studio

| Gesture | Action |
|---|---|
| One finger drag | Orbit the camera (Select/Measure mode) |
| Pinch | Zoom |
| Two finger drag | Pan |
| Double tap | Frame the whole design |
| Tap body | Select / inspect |
| Pencil or one finger drag on a plane | Draw the active sketch tool |
| Pencil hover | Snapped precision cursor |
| Pencil double-tap | Toggle Sketch and Select |

**A first model in 30 seconds**

1. Tap **Open the sample** on the library screen to see the headphone stand, or **New Project**.
2. Tap **Solid** → choose a box → **Add Box**.
3. Tap **Sketch** → choose **Rectangle** → drag on the grid.
4. Press **Extrude**, set a distance, choose **New body** or **Subtract** against a selected body.
5. Select a body in the viewport, then use the **Inspector** for position, rotation, scale and materials.
6. Tap **Export** and choose STL or OBJ.

## Architecture

```
Arcsmith.swiftpm/
├── Package.swift                 App Playground manifest (Swift Playgrounds / Xcode)
├── AppInfo.plist                 iPad-only Info.plist additions
└── Sources/Arcsmith/
    ├── App/                      @main, library/editor routing, project library model
    ├── Design/                   Colour system, glass panels, brand mark, reusable controls
    ├── Engine/                   CADModel command layer, undo/redo, persist, sample
    ├── Geometry/                 Mesh, triangulator, primitives, extrusion, BSP CSG
    ├── Model/                    Project/Body documents, sketches, STL/OBJ writers, store
    ├── Viewport/                 SceneKit studio, gestures, Pencil, picking, overlays
    └── Views/                    Library, editor, inspector, tool rail, sheets, help
```

**Modelling pipeline**

```
SketchDraft ──► closed profiles ──► MeshBuilder.extrude ─┐
PrimitiveKind ─► MeshBuilder.primitive ──────────────────┼──► CSG BSP ──► Mesh ──► SCNGeometry
Existing body world mesh ────────────────────────────────┘
```

All geometry is in millimetres. Bodies store a local mesh and a translation/rotation/scale
transform. Booleans bake the transform, run in world space, then re-centre the result.
Rendering duplicates triangles with face normals for crisp CAD shading, and draws boundary /
sharp edges as a separate line overlay. Selection tint and orange edges are applied without
re-generating geometry.

## Privacy by construction

- No `URLSession`, no network client, no third-party SDK, no analytics, no account system.
- Projects live in `Documents/Arcsmith/*.arcsmith` (JSON).
- Export uses the system share sheet and a temporary file.
- No telemetry, no crash reporting, no remote feature flags.
- The only external service involved in distribution is GitHub Actions, which builds the IPA.

## Known limitations & roadmap

This first release deliberately keeps a tight, testable surface:

- Mesh/BSP kernel, not a precise B-rep/Parasolid kernel. Very dense meshes or coplanar
  boolean stacks can produce an imperfect result; the app fails gracefully with a message.
- Sketching currently uses the three global planes, not faces of existing bodies.
- Holes/nested profiles, fillets, chamfers, constraints and parametric feature re-editing are
  the next kernel milestones.
- SVG/DXF import, USDZ export and CloudKit sync are intentionally out of scope for the
  no-network build.

**Next:** B-rep-lite surface tracking, sketch-on-face, constraint solver, fillet/chamfer,
orthographic camera, USDZ export, and a local-only version history.

## Name

**Arcsmith** joins *arc* (the precise curve at the heart of CAD) with *smith* (a craftsperson
who shapes material by hand). The Chinese name **弧匠** carries the same idea: the artisan of
the arc. It is meant to feel quiet, exact and made for a studio.

## License

MIT © 2026 goodcode1024. See [LICENSE](LICENSE).
