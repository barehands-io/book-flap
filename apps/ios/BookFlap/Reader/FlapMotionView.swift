import SwiftUI

struct FlapFrame {
    let disclosed: Bool
    var closedOpacity = 1.0
    var foldOpacity = 0.0
    var angle = 0.0
    var answerOpacity = 0.0

    init(phase: BookReaderModel.Phase, elapsed: Double = 0, duration: Double = 1, door: Bool = false) {
        disclosed = phase == .open
        switch phase {
        case .closed: break
        case .open:
            closedOpacity = 0
            answerOpacity = 1
        case .opening, .closing:
            let fade = UnitCurve.easeInOut.value(at: min(1, elapsed / BookReaderModel.fade))
            closedOpacity = phase == .opening ? 1 - fade : fade
            guard phase == .opening else { return }
            let progress = min(1, elapsed / duration)
            let curve = UnitCurve.bezier(startControlPoint: .init(x: 0.4, y: 0.05),
                                         endControlPoint: .init(x: 0.25, y: 1))
            angle = (door ? -122 : -112) * curve.value(at: max(0, (progress - 0.12) / 0.88))
            foldOpacity = progress < 0.75
                ? 1 - 0.2 * curve.value(at: max(0, (progress - 0.12) / 0.63))
                : 0.8 * (1 - curve.value(at: (progress - 0.75) / 0.25))
            answerOpacity = UnitCurve.easeInOut.value(at: min(1, max(0, (elapsed - BookReaderModel.fade) / 0.3)))
        }
    }
}

struct FlapMotionView: View {
    let book: BookContent
    let panels: BookContent.Panels
    let frame: FlapFrame
    let size: CGSize

    var body: some View {
        let flap = book.scene.flap
        let hinge = flap.hinge.point
        let door = flap.motion.kind == "swing-left"
        let closed = Image(decorative: panels.closed, scale: 1)
            .resizable().frame(width: size.width, height: size.height)
        Image(decorative: panels.open, scale: 1)
            .resizable().frame(width: size.width, height: size.height)
        closed.opacity(frame.closedOpacity)
        if frame.foldOpacity > 0 {
            closed
                .clipShape(FlapMask(points: flap.prototypeClipPolygon))
                .rotation3DEffect(.degrees(frame.angle), axis: door ? (0, 1, 0) : (1, 0, 0),
                                  anchor: UnitPoint(x: hinge[0], y: hinge[1]),
                                  perspective: size.width / 1800)
                .opacity(frame.angle <= -90 ? 0 : frame.foldOpacity)
        }
    }
}

private struct FlapMask: Shape {
    let points: [[Double]]

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0[0] * rect.width, y: $0[1] * rect.height) })
            path.closeSubpath()
        }
    }
}
