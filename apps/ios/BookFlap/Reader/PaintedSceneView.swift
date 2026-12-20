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
            let night = book.scene.night
            let question = width * (igbo ? 0.031 : night ? 0.0335 : 0.0355)
            let detail = question * (night ? 0.91 : 0.86)
            FlapMotionView(book: book, panels: edition.panels, frame: frame, size: size)
                // Exclude the panel sheet's pale lower edge when joining the
                // illustration to its painted background extension.
                .mask(Rectangle().padding(.bottom, size.height * 4 / CGFloat(edition.panels.open.height)))
                .accessibilityElement(children: .ignore)
                .accessibilityHidden(true)
            VStack(spacing: detail * 0.18) {
                ForEach(page.closed.indices, id: \.self) { index in
                    line(page.closed[index], size: index == 0 ? question : detail,
                         height: index == 0 ? 1.25 : 1.3)
                }
            }
            .foregroundStyle(night ? BookTheme.moonlight : BookTheme.story)
            .frame(width: width * (night ? 0.44 : 0.43))
            .offset(x: width * (night ? 0.035 : 0.055), y: size.height * (night ? 0.05 : 0.075))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("story-question")
            .accessibilitySortPriority(2)
            if frame.answerOpacity > 0 {
                let rect = SceneLayout.rect(book.scene.layout.answerBounds, in: size)
                VStack(spacing: width * (night ? 0.008 : 0.0045)) {
                    ForEach(page.open.indices, id: \.self) { index in
                        if index == 0 {
                            line(page.open[index], size: width * (night ? 0.0305 : igbo ? 0.0185 : 0.0225), height: 1.25)
                        } else {
                            let scale = night ? (igbo ? 0.028 : 0.0325) : (igbo ? 0.035 : 0.042)
                            line(page.open[index], size: width * scale, height: 1.2, bold: true)
                        }
                    }
                    line(page.sound, size: width * (night ? 0.0245 : igbo ? 0.027 : 0.030), height: 1.3)
                }
                .padding(.horizontal, width * (night ? 0.008 : 0.015))
                .padding(.vertical, width * 0.005)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .opacity(frame.answerOpacity)
                .offset(y: 4 * (1 - frame.answerOpacity))
                .accessibilityHidden(!frame.disclosed)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("story-answer")
                if frame.disclosed && !edition.ending.isEmpty {
                    VStack(spacing: width * 0.004) {
                        ForEach(edition.ending.indices, id: \.self) { index in
                            let end = edition.ending[index] == edition.locale.ui["theEnd"]
                            line(edition.ending[index], size: width * (end ? 0.0325 : 0.0215),
                                 height: 1.35, bold: end)
                        }
                    }
                    .foregroundStyle(BookTheme.moonlight)
                    .frame(width: width * 0.33)
                    .offset(x: width * 0.03, y: size.height * 0.73)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("story-ending")
                }
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(BookTheme.story)
        .environment(\.locale, Locale(identifier: edition.locale.lang))
        .clipped()
    }

    private func line(_ text: String, size: CGFloat, height: CGFloat, bold: Bool = false) -> some View {
        let label = Text(edition.locale.spokenText(text))
            .font(.custom(BookTheme.fontName(bold: bold), fixedSize: size))
        return ViewThatFits(in: .horizontal) {
            label.fixedSize().frame(height: size * height)
            label.fixedSize(horizontal: false, vertical: true)
        }
    }
}
