import SwiftUI

struct MuscleMap: View {
    let primary: Set<MuscleArea>
    var supporting: Set<MuscleArea> = []

    var body: some View {
        HStack(spacing: 24) {
            figure("Front", rear: false)
            figure("Back", rear: true)
        }
        .accessibilityHidden(true)
    }

    private func figure(_ caption: String, rear: Bool) -> some View {
        VStack(spacing: 6) {
            BodyFigure(primary: primary, supporting: supporting, rear: rear)
                .aspectRatio(0.49, contentMode: .fit)
            Text(caption).font(.caption2.weight(.semibold)).foregroundStyle(muted)
        }
        .frame(maxWidth: 124)
    }
}

struct BodyFigure: View {
    var primary: Set<MuscleArea> = []
    var supporting: Set<MuscleArea> = []
    var rear = false
    var build: BodyBuild? = nil

    var body: some View {
        Canvas { context, size in
            let widthScale: CGFloat = switch build {
            case .narrow: 0.88
            case .wide: 1.12
            default: 1
            }
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: size.width * (0.5 + (x - 50) / 116 * widthScale), y: y / 200 * size.height)
            }
            func draw(_ vertices: [(CGFloat, CGFloat)], area: MuscleArea? = nil, mirrored: Bool = false) {
                for flip in mirrored ? [false, true] : [false] {
                    let points = vertices.map { point(flip ? 100 - $0.0 : $0.0, $0.1) }
                    let path = Path { p in
                        p.addLines(points)
                        p.closeSubpath()
                    }
                    let color: Color
                    if let area, primary.contains(area) { color = lavender }
                    else if let area, supporting.contains(area) { color = lavender.opacity(0.47) }
                    else { color = Color(white: area == nil ? 0.31 : 0.22) }
                    context.fill(path, with: .color(color))
                }
            }

            draw([(42, 6), (47, 2), (53, 2), (58, 6), (60, 17), (55, 26), (45, 26), (40, 17)])
            draw([(45, 28), (55, 28), (58, 32), (71, 37), (50, 42), (29, 37), (42, 32)])
            draw([(27, 40), (35, 41), (30, 55), (19, 61), (20, 49)], area: .shoulders, mirrored: true)
            draw([(19, 64), (29, 58), (28, 73), (21, 87), (14, 85)], area: .arms, mirrored: true)
            draw([(14, 88), (21, 91), (15, 104), (8, 112), (4, 110), (9, 97)], area: .arms, mirrored: true)
            draw([(4, 112), (8, 115), (6, 123), (1, 126), (-2, 121)], mirrored: true)
            if rear {
                draw([(39, 40), (48, 44), (48, 66), (35, 55)], area: .back, mirrored: true)
                draw([(31, 58), (48, 69), (48, 96), (37, 87), (32, 74)], area: .back, mirrored: true)
                draw([(33, 86), (47, 99), (48, 111), (36, 116), (29, 106)], area: .glutes, mirrored: true)
            } else {
                draw([(39, 40), (48, 44), (48, 62), (40, 64), (32, 58)], area: .chest, mirrored: true)
                draw([(38, 66), (48, 65), (48, 77), (40, 79)], area: .belly, mirrored: true)
                draw([(39, 81), (48, 80), (48, 92), (42, 97)], area: .belly, mirrored: true)
                draw([(32, 65), (37, 74), (37, 91), (30, 107), (31, 86)], area: .core, mirrored: true)
                draw([(40, 98), (48, 96), (50, 108), (45, 119), (34, 109)], area: .belly)
            }
            if rear {
                draw([(31, 110), (43, 119), (47, 130), (42, 156), (34, 151), (28, 130)],
                     area: .hamstrings, mirrored: true)
            } else {
                draw([(31, 110), (39, 118), (40, 134), (38, 153), (34, 151), (28, 130)],
                     area: .quads, mirrored: true)
                draw([(41, 120), (44, 121), (47, 130), (42, 156), (40, 153), (42, 134)],
                     area: .adductors, mirrored: true)
            }
            draw([(34, 154), (41, 159), (38, 168), (33, 165)], mirrored: true)
            draw([(33, 168), (39, 170), (38, 184), (34, 192), (30, 184), (30, 174)], area: .calves, mirrored: true)
            draw([(29, 188), (35, 194), (37, 198), (25, 198), (24, 196)], mirrored: true)
        }
    }
}

struct MuscleChoices: View {
    @Binding var selected: Set<MuscleArea>

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 94), spacing: 8)], spacing: 8) {
            ForEach(MuscleArea.allCases) { area in
                Button {
                    if selected.contains(area) { selected.remove(area) } else { selected.insert(area) }
                } label: {
                    Text(area.rawValue).font(.subheadline.weight(.medium))
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(selected.contains(area) ? .black : .white)
                        .background(selected.contains(area) ? lavender : panel, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected.contains(area) ? [.isSelected] : [])
            }
        }
    }
}
