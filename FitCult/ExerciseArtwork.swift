import SwiftUI

struct ExerciseArtwork: View {
    let name: String
    let fallback: String

    var body: some View {
        Group {
            if let pose = ExercisePose.pose(named: name) {
                Canvas { context, size in
                    let scale = min(size.width / 128, size.height / 100)
                    let dx = (size.width - 128 * scale) / 2
                    let dy = (size.height - 100 * scale) / 2
                    func point(_ coordinate: ExercisePose.Point) -> CGPoint {
                        CGPoint(x: dx + coordinate.x * scale, y: dy + coordinate.y * scale)
                    }
                    func line(_ coordinates: [ExercisePose.Point], color: Color, width: CGFloat) {
                        guard let start = coordinates.first else { return }
                        var path = Path()
                        path.move(to: point(start))
                        for value in coordinates.dropFirst() { path.addLine(to: point(value)) }
                        context.stroke(path, with: .color(color), style: .init(lineWidth: width * scale,
                                                                            lineCap: .round, lineJoin: .round))
                    }
                    let apparatus = Color(red: 0.43, green: 0.42, blue: 0.64)
                    let outfit = Color(red: 0.49, green: 0.43, blue: 0.94)
                    let skin = Color(red: 0.88, green: 0.85, blue: 1)
                    line([.init(12, 92), .init(116, 92)], color: apparatus.opacity(0.38), width: 1.5)
                    for element in pose.apparatus { line(element, color: apparatus, width: 3) }
                    for limb in pose.far { line(limb, color: outfit.opacity(0.72), width: 6) }
                    line(pose.torso, color: outfit, width: 12)
                    for limb in pose.near { line(limb, color: skin, width: 5.5) }
                    let head = point(pose.head)
                    let radius = 6.6 * scale
                    context.fill(Path(ellipseIn: .init(x: head.x - radius, y: head.y - radius,
                                                       width: 2 * radius, height: 2 * radius)), with: .color(skin))
                    for grip in pose.grips { line(grip, color: .white.opacity(0.88), width: 3.2) }
                }
            } else {
                Image(systemName: fallback)
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(lavender)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct ExercisePose {
    struct Point {
        let x: CGFloat
        let y: CGFloat
        init(_ x: CGFloat, _ y: CGFloat) { self.x = x; self.y = y }
    }

    let head: Point
    let torso: [Point]
    let near: [[Point]]
    let far: [[Point]]
    let apparatus: [[Point]]
    let grips: [[Point]]

    init(head: Point, torso: [Point], near: [[Point]], far: [[Point]] = [],
         apparatus: [[Point]] = [], grips: [[Point]] = []) {
        self.head = head
        self.torso = torso
        self.near = near
        self.far = far
        self.apparatus = apparatus
        self.grips = grips
    }

    static func pose(named name: String) -> Self? {
        let key = ExerciseSuggestion.key(name)
        if ["tricep", "triceps", "tricep pushdown"].contains(key) {
            return library["triceps pushdown"]
        }
        return library[key == "forearm plank" ? "plank" : key]
    }

    private static let library: [String: Self] = [
        "Triceps pushdown": .init(head: .init(54, 24), torso: [.init(53, 38), .init(50, 61)],
            near: [[.init(54, 40), .init(56, 52), .init(65, 66)], [.init(51, 61), .init(57, 74), .init(58, 89), .init(68, 89)]],
            far: [[.init(53, 40), .init(52, 54), .init(61, 66)], [.init(49, 62), .init(43, 75), .init(42, 89)]],
            apparatus: [[.init(101, 91), .init(101, 14), .init(65, 14), .init(65, 65)]],
            grips: [[.init(60, 67), .init(70, 67)]]),
        "Bicep curl": .init(head: .init(60, 21), torso: [.init(60, 36), .init(60, 60)],
            near: [[.init(60, 37), .init(66, 53), .init(77, 39)], [.init(61, 61), .init(66, 75), .init(66, 88), .init(74, 88)]],
            far: [[.init(60, 37), .init(54, 53), .init(45, 39)], [.init(59, 61), .init(54, 75), .init(54, 88)]],
            grips: [[.init(72, 37), .init(81, 37)], [.init(41, 37), .init(49, 37)]]),
        "Push-up": .init(head: .init(27, 60), torso: [.init(41, 66), .init(70, 73)],
            near: [[.init(42, 67), .init(42, 80), .init(38, 89)], [.init(70, 73), .init(90, 80), .init(107, 87)]],
            far: [[.init(42, 69), .init(49, 79), .init(48, 89)], [.init(69, 75), .init(88, 81), .init(104, 89)]]),
        "Plank": .init(head: .init(27, 64), torso: [.init(41, 70), .init(70, 73)],
            near: [[.init(42, 71), .init(41, 88), .init(24, 88)], [.init(70, 73), .init(89, 80), .init(107, 88)]],
            far: [[.init(43, 72), .init(48, 88), .init(34, 88)], [.init(70, 75), .init(90, 82), .init(104, 89)]]),
        "Crunch": .init(head: .init(30, 61), torso: [.init(43, 68), .init(64, 84)],
            near: [[.init(44, 69), .init(59, 65), .init(66, 60)], [.init(65, 84), .init(81, 63), .init(94, 86), .init(108, 89)]],
            far: [[.init(45, 71), .init(58, 70), .init(66, 65)], [.init(64, 85), .init(79, 66), .init(88, 87), .init(101, 89)]]),
        "Calf raise": .init(head: .init(61, 18), torso: [.init(60, 30), .init(59, 55)],
            near: [[.init(60, 32), .init(66, 45), .init(74, 51)], [.init(59, 56), .init(62, 71), .init(59, 83), .init(71, 90)]],
            far: [[.init(59, 55), .init(55, 72), .init(52, 83), .init(63, 90)]]),
        "Pike push-up": .init(head: .init(36, 70), torso: [.init(46, 62), .init(66, 39)],
            near: [[.init(46, 61), .init(50, 74), .init(36, 88)], [.init(66, 40), .init(81, 65), .init(104, 90)]],
            far: [[.init(46, 64), .init(57, 75), .init(47, 89)], [.init(66, 43), .init(82, 70), .init(98, 89)]]),
        "Prone W raise": .init(head: .init(65, 30), torso: [.init(65, 45), .init(65, 66)],
            near: [[.init(60, 44), .init(42, 57), .init(31, 43)], [.init(70, 44), .init(88, 57), .init(99, 43)],
                   [.init(61, 66), .init(57, 78), .init(55, 88)], [.init(69, 66), .init(73, 78), .init(75, 88)]]),
        "Bodyweight squat": .init(head: .init(67, 25), torso: [.init(62, 38), .init(47, 60)],
            near: [[.init(61, 41), .init(78, 43), .init(95, 40)], [.init(47, 60), .init(73, 67), .init(68, 86), .init(82, 88)]],
            far: [[.init(59, 43), .init(76, 47), .init(92, 44)], [.init(46, 61), .init(62, 68), .init(55, 87), .init(66, 88)]]),
        "Reverse lunge": .init(head: .init(57, 24), torso: [.init(57, 38), .init(57, 60)],
            near: [[.init(58, 40), .init(63, 51), .init(57, 58)], [.init(58, 60), .init(82, 65), .init(80, 88), .init(95, 88)]],
            far: [[.init(56, 60), .init(48, 83), .init(24, 83), .init(23, 90)]]),
        "Glute bridge": .init(head: .init(29, 82), torso: [.init(42, 83), .init(67, 66)],
            near: [[.init(44, 83), .init(58, 89), .init(71, 89)], [.init(67, 66), .init(88, 59), .init(94, 88), .init(107, 89)]],
            far: [[.init(67, 68), .init(83, 62), .init(88, 89), .init(99, 89)]]),
        "Bird dog": .init(head: .init(38, 47), torso: [.init(47, 58), .init(72, 60)],
            near: [[.init(48, 59), .init(48, 75), .init(45, 89)], [.init(73, 60), .init(91, 58), .init(111, 54)]],
            far: [[.init(46, 58), .init(29, 53), .init(14, 50)], [.init(70, 61), .init(72, 86), .init(84, 88)]]),
        "March in place": .init(head: .init(61, 20), torso: [.init(60, 34), .init(60, 58)],
            near: [[.init(60, 35), .init(47, 48), .init(42, 41)], [.init(59, 59), .init(82, 57), .init(81, 76), .init(91, 77)]],
            far: [[.init(61, 37), .init(68, 49), .init(75, 46)], [.init(60, 59), .init(58, 72), .init(56, 88), .init(66, 89)]]),
        "Jumping jack": .init(head: .init(64, 29), torso: [.init(64, 43), .init(64, 64)],
            near: [[.init(59, 43), .init(47, 32), .init(41, 15)], [.init(69, 43), .init(81, 32), .init(87, 15)],
                   [.init(61, 63), .init(51, 76), .init(42, 88), .init(34, 89)],
                   [.init(67, 63), .init(77, 76), .init(86, 88), .init(94, 89)]]),
        "Cat–cow": .init(head: .init(38, 61), torso: [.init(49, 61), .init(62, 48), .init(78, 61)],
            near: [[.init(49, 61), .init(48, 75), .init(44, 89)], [.init(78, 61), .init(76, 86), .init(91, 88)]],
            far: [[.init(51, 61), .init(56, 75), .init(54, 89)], [.init(79, 62), .init(81, 85), .init(98, 87)]]),
        "Goblet squat": .init(head: .init(66, 24), torso: [.init(62, 37), .init(49, 58)],
            near: [[.init(62, 39), .init(72, 49), .init(76, 34)], [.init(49, 58), .init(75, 65), .init(71, 86), .init(82, 88)]],
            far: [[.init(46, 59), .init(60, 69), .init(55, 86), .init(64, 88)]],
            grips: [[.init(76, 26), .init(76, 41)], [.init(71, 27), .init(81, 27)]]),
        "Hip thrust": .init(head: .init(28, 49), torso: [.init(39, 59), .init(69, 61)],
            near: [[.init(47, 59), .init(56, 70), .init(68, 61)], [.init(69, 61), .init(91, 62), .init(88, 86), .init(101, 88)]],
            far: [[.init(69, 64), .init(82, 69), .init(79, 86)]],
            apparatus: [[.init(15, 65), .init(47, 65)], [.init(22, 65), .init(22, 91)], [.init(41, 65), .init(41, 91)]],
            grips: [[.init(62, 57), .init(77, 57)]]),
        "Leg press": .init(head: .init(29, 54), torso: [.init(39, 64), .init(58, 77)],
            near: [[.init(42, 64), .init(47, 73), .init(56, 70)], [.init(58, 77), .init(72, 52), .init(91, 56), .init(95, 49)]],
            far: [[.init(57, 75), .init(73, 60), .init(89, 59)]],
            apparatus: [[.init(21, 59), .init(45, 83), .init(64, 83)], [.init(31, 91), .init(101, 91), .init(109, 42), .init(72, 82)], [.init(89, 65), .init(100, 46)]]),
        "Dead bug": .init(head: .init(30, 77), torso: [.init(43, 83), .init(66, 82)],
            near: [[.init(45, 82), .init(50, 61), .init(51, 48)], [.init(67, 81), .init(76, 56), .init(92, 57), .init(93, 53)]],
            far: [[.init(45, 82), .init(29, 68), .init(19, 62)], [.init(64, 82), .init(88, 74), .init(106, 75)]],
            apparatus: [[.init(17, 91), .init(113, 91)]]),
        "Side plank": .init(head: .init(37, 48), torso: [.init(44, 58), .init(69, 72)],
            near: [[.init(45, 59), .init(38, 86), .init(23, 86)], [.init(68, 72), .init(88, 80), .init(105, 87)]],
            far: [[.init(44, 58), .init(55, 38), .init(63, 23)], [.init(68, 73), .init(89, 83), .init(103, 89)]],
            apparatus: [[.init(15, 92), .init(113, 92)]]),
        "Dumbbell bench press": .init(head: .init(29, 56), torso: [.init(41, 61), .init(69, 62)],
            near: [[.init(43, 61), .init(51, 41), .init(53, 28)], [.init(68, 62), .init(87, 65), .init(86, 85), .init(98, 88)]],
            far: [[.init(42, 61), .init(38, 41), .init(36, 30)], [.init(68, 63), .init(78, 69), .init(76, 87)]],
            apparatus: [[.init(19, 68), .init(75, 68)], [.init(27, 69), .init(27, 91)], [.init(69, 69), .init(69, 91)]],
            grips: [[.init(46, 26), .init(61, 26)], [.init(30, 28), .init(42, 28)]]),
        "Lat pulldown": .init(head: .init(65, 35), torso: [.init(64, 47), .init(64, 71)],
            near: [[.init(57, 47), .init(44, 48), .init(42, 31)], [.init(71, 47), .init(84, 48), .init(86, 31)],
                   [.init(60, 71), .init(53, 77), .init(48, 89)], [.init(68, 71), .init(75, 77), .init(80, 89)]],
            apparatus: [[.init(28, 91), .init(28, 13), .init(100, 13), .init(100, 91)], [.init(64, 13), .init(64, 29)], [.init(50, 76), .init(77, 76)]],
            grips: [[.init(37, 29), .init(91, 29)]]),
        "Cable row": .init(head: .init(42, 39), torso: [.init(43, 52), .init(47, 78)],
            near: [[.init(43, 53), .init(53, 65), .init(65, 63)], [.init(48, 77), .init(73, 72), .init(90, 83)]],
            far: [[.init(42, 55), .init(52, 66), .init(64, 64)], [.init(47, 79), .init(71, 77), .init(87, 86)]],
            apparatus: [[.init(36, 83), .init(61, 83)], [.init(46, 83), .init(46, 92)], [.init(97, 92), .init(97, 42), .init(108, 42), .init(108, 92)], [.init(66, 63), .init(98, 64)], [.init(85, 90), .init(93, 75)]]),
        "Brisk walk": .init(head: .init(66, 20), torso: [.init(62, 34), .init(58, 58)],
            near: [[.init(63, 36), .init(52, 51), .init(42, 49)], [.init(59, 58), .init(74, 71), .init(91, 86), .init(101, 86)]],
            far: [[.init(62, 36), .init(72, 49), .init(82, 40)], [.init(57, 58), .init(45, 74), .init(31, 86), .init(39, 89)]]),
        "Stationary bike": .init(head: .init(69, 26), torso: [.init(63, 39), .init(50, 59)],
            near: [[.init(64, 39), .init(76, 51), .init(86, 48)], [.init(51, 59), .init(67, 70), .init(60, 83)]],
            far: [[.init(50, 60), .init(52, 76), .init(65, 79)]],
            apparatus: [[.init(29, 91), .init(98, 91)], [.init(42, 89), .init(52, 64)], [.init(42, 63), .init(58, 63)], [.init(41, 88), .init(62, 74), .init(84, 90), .init(89, 48), .init(81, 48)]]),
        "90/90 hip switches": .init(head: .init(60, 31), torso: [.init(60, 45), .init(61, 72)],
            near: [[.init(60, 48), .init(73, 62), .init(83, 77)], [.init(61, 72), .init(78, 86), .init(97, 85)]],
            far: [[.init(61, 50), .init(47, 65), .init(38, 83)], [.init(60, 72), .init(43, 73), .init(33, 85), .init(47, 86)]],
            apparatus: [[.init(21, 91), .init(109, 91)]]),
        "Open book rotation": .init(head: .init(31, 72), torso: [.init(44, 77), .init(67, 79)],
            near: [[.init(43, 77), .init(51, 55), .init(67, 40)], [.init(68, 79), .init(88, 66), .init(91, 86)]],
            far: [[.init(44, 79), .init(32, 87), .init(14, 86)], [.init(67, 81), .init(88, 73), .init(92, 88)]],
            apparatus: [[.init(17, 92), .init(111, 92)]]),
        "Cable fly": .init(head: .init(64, 25), torso: [.init(64, 39), .init(64, 61)],
            near: [[.init(58, 41), .init(44, 49), .init(52, 59)], [.init(70, 41), .init(84, 49), .init(76, 59)],
                   [.init(61, 61), .init(53, 76), .init(50, 89)], [.init(67, 61), .init(77, 73), .init(82, 89)]],
            apparatus: [[.init(19, 91), .init(19, 33), .init(51, 58)], [.init(109, 91), .init(109, 33), .init(77, 58)]]),
        "Low-to-high cable fly": .init(head: .init(64, 24), torso: [.init(64, 38), .init(64, 59)],
            near: [[.init(58, 41), .init(45, 48), .init(54, 31)], [.init(70, 41), .init(83, 48), .init(74, 31)],
                   [.init(61, 59), .init(51, 73), .init(48, 89)], [.init(67, 59), .init(78, 71), .init(80, 89)]],
            apparatus: [[.init(19, 91), .init(19, 83), .init(54, 32)], [.init(109, 91), .init(109, 83), .init(74, 32)]]),
        "High-to-low cable fly": .init(head: .init(64, 22), torso: [.init(64, 37), .init(64, 60)],
            near: [[.init(58, 40), .init(44, 53), .init(56, 65)], [.init(70, 40), .init(84, 53), .init(72, 65)],
                   [.init(61, 60), .init(53, 75), .init(48, 90)], [.init(67, 60), .init(77, 75), .init(81, 90)]],
            apparatus: [[.init(19, 91), .init(19, 16), .init(56, 65)], [.init(109, 91), .init(109, 16), .init(72, 65)]]),
        "Pec deck fly": .init(head: .init(64, 28), torso: [.init(64, 42), .init(64, 67)],
            near: [[.init(58, 43), .init(43, 47), .init(46, 35)], [.init(70, 43), .init(85, 47), .init(82, 35)],
                   [.init(62, 68), .init(50, 77), .init(48, 89)], [.init(66, 68), .init(78, 77), .init(80, 89)]],
            apparatus: [[.init(33, 91), .init(33, 40), .init(45, 40)], [.init(95, 91), .init(95, 40), .init(83, 40)],
                        [.init(47, 72), .init(81, 72)], [.init(64, 72), .init(64, 91)]]),
        "Side-lying hip adduction": .init(head: .init(27, 79), torso: [.init(41, 83), .init(66, 84)],
            near: [[.init(42, 83), .init(48, 89), .init(34, 89)], [.init(66, 84), .init(87, 77), .init(107, 71)]],
            far: [[.init(66, 84), .init(78, 66), .init(87, 89), .init(96, 89)]]),
        "Machine chest press": .init(head: .init(48, 31), torso: [.init(50, 45), .init(54, 69)],
            near: [[.init(52, 46), .init(68, 51), .init(85, 47)], [.init(55, 70), .init(75, 72), .init(78, 90)]],
            far: [[.init(53, 47), .init(67, 44), .init(83, 42)], [.init(55, 71), .init(71, 76), .init(69, 91)]],
            apparatus: [[.init(39, 42), .init(47, 76), .init(70, 76)], [.init(49, 76), .init(49, 91)], [.init(93, 91), .init(93, 24), .init(84, 24), .init(84, 48)]],
            grips: [[.init(82, 45), .init(90, 45)]]),
        "Leg extension": .init(head: .init(43, 31), torso: [.init(47, 44), .init(50, 68)],
            near: [[.init(47, 47), .init(52, 61), .init(63, 66)], [.init(51, 69), .init(74, 70), .init(94, 55), .init(99, 60)]],
            far: [[.init(51, 70), .init(70, 73), .init(89, 61)]],
            apparatus: [[.init(35, 44), .init(42, 74), .init(75, 74)], [.init(48, 74), .init(48, 92)], [.init(75, 74), .init(75, 92)], [.init(76, 75), .init(94, 65)]],
            grips: [[.init(94, 63), .init(99, 68)]]),
        "Kettlebell deadlift": .init(head: .init(77, 30), torso: [.init(66, 40), .init(45, 56)],
            near: [[.init(66, 41), .init(71, 58), .init(70, 75)], [.init(45, 56), .init(55, 72), .init(52, 87), .init(64, 88)]],
            far: [[.init(45, 57), .init(48, 75), .init(44, 88)]],
            apparatus: [[.init(67, 78), .init(64, 86), .init(68, 90), .init(76, 90), .init(79, 86), .init(75, 78), .init(67, 78)]]),
        "Band pull-apart": .init(head: .init(64, 22), torso: [.init(64, 37), .init(64, 60)],
            near: [[.init(58, 39), .init(42, 44), .init(26, 42)], [.init(70, 39), .init(86, 44), .init(102, 42)],
                   [.init(61, 60), .init(54, 74), .init(53, 89)], [.init(67, 60), .init(74, 74), .init(75, 89)]],
            grips: [[.init(25, 42), .init(103, 42)]]),
        "Elliptical": .init(head: .init(65, 22), torso: [.init(61, 36), .init(58, 58)],
            near: [[.init(62, 37), .init(76, 43), .init(85, 34)], [.init(59, 58), .init(74, 67), .init(87, 77)]],
            far: [[.init(61, 39), .init(69, 51), .init(79, 47)], [.init(58, 58), .init(47, 72), .init(32, 80)]],
            apparatus: [[.init(24, 89), .init(101, 89)], [.init(29, 81), .init(88, 78), .init(90, 41), .init(85, 32)], [.init(95, 90), .init(99, 48), .init(92, 39)]])
    ].reduce(into: [:]) { output, item in
        output[ExerciseSuggestion.key(item.key)] = item.value
    }
}
