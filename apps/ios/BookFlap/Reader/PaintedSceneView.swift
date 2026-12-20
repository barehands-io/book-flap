import SwiftUI

struct PaintedSceneView: View {
    let book: BookContent
    let edition: BookContent.Edition
    let frame: FlapFrame
    let compact: Bool

    private var igbo: Bool { edition.locale.lang == "ig" }
    private var page: BookLocale.Page { edition.page }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let width = size.width
            let question = width * (igbo ? 0.031 : 0.0355)
            FlapMotionView(book: book, panels: edition.panels, frame: frame, size: size)
            VStack(spacing: question * 0.86 * 0.18) {
                ForEach(page.closed.indices, id: \.self) { index in
                    line(page.closed[index], size: question * (index == 0 ? 1 : 0.86),
                         height: index == 0 ? 1.25 : 1.3)
                }
            }
            .frame(width: width * 0.43)
            .offset(x: width * 0.055, y: size.height * 0.075)
            .accessibilitySortPriority(2)
            if frame.answerOpacity > 0 {
                let rect = SceneLayout.rect(book.scene.layout.answerBounds, in: size)
                VStack(spacing: width * 0.0045) {
                    ForEach(page.open.indices, id: \.self) { index in
                        if index == 0 {
                            line(page.open[index], size: width * (igbo ? 0.0185 : 0.0225), height: 1.25)
                        } else {
                            line(page.open[index], size: width * (igbo ? 0.035 : 0.042), height: 1.2, bold: true)
                        }
                    }
                    line(page.sound, size: width * (igbo ? 0.027 : 0.030), height: 1.3)
                }
                .padding(.horizontal, width * 0.015)
                .padding(.vertical, width * 0.005)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .opacity(frame.answerOpacity)
                .offset(y: 4 * (1 - frame.answerOpacity))
                .accessibilityHidden(!frame.disclosed)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(BookTheme.story)
        .environment(\.locale, Locale(identifier: edition.locale.lang))
        .clipShape(RoundedRectangle(cornerRadius: compact ? 12 : 18))
    }

    private func line(_ text: String, size: CGFloat, height: CGFloat, bold: Bool = false) -> some View {
        Text(edition.locale.spokenText(text))
            .font(.custom(BookTheme.fontName(bold: bold), fixedSize: size))
            .fixedSize(horizontal: false, vertical: true)
            .frame(height: size * height)
    }
}
