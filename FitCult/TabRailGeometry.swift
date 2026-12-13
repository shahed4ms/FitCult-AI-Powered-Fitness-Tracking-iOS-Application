import Foundation

struct TabRailGeometry {
    let width: CGFloat
    let count: Int
    let inset: CGFloat = 5

    var slotWidth: CGFloat { max(0, width - 2 * inset) / CGFloat(max(1, count)) }

    func center(for index: Int) -> CGFloat {
        inset + (CGFloat(index) + 0.5) * slotWidth
    }

    func nearest(to position: CGFloat) -> Int {
        guard slotWidth > 0, count > 0 else { return 0 }
        return Int(((bounded(position) - center(for: 0)) / slotWidth).rounded())
    }

    func centerForDrag(start: CGFloat, position: CGFloat, selected: Int) -> CGFloat {
        let anchor = center(for: selected)
        let grabbedLens = abs(start - anchor) <= slotWidth / 2
        return bounded(grabbedLens ? anchor + position - start : position)
    }

    private func bounded(_ position: CGFloat) -> CGFloat {
        min(max(position, center(for: 0)), center(for: max(0, count - 1)))
    }
}
