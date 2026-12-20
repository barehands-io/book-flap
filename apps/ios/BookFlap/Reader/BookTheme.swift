import SwiftUI

enum BookTheme {
    static let moonlight = Color(red: 1, green: 241/255, blue: 189/255)
    static let background = Color(red: 250/255, green: 245/255, blue: 233/255)
    static let ink = Color(red: 78/255, green: 75/255, blue: 50/255)
    static let accent = Color(red: 82/255, green: 101/255, blue: 62/255)
    static let story = Color(red: 88/255, green: 50/255, blue: 19/255)

    static func fontName(bold: Bool) -> String {
        bold ? "Literata-Regular_Bold" : "Literata-Regular_Medium"
    }
}

struct SceneLayout {
    let size: CGSize
    var safeAreaInsets = EdgeInsets()
    var storyPageId: String?
    var needsRotation: Bool { size.width <= 650 && size.height > size.width }
    var compact: Bool { size.width > size.height && size.height <= 500 }
    var buttonSize: CGFloat { compact ? 60 : 84 }

    // Keep the response and final-page ending inside the story area. The
    // controls float on a decorative extension, never on the flap itself.
    var controlsFrame: CGRect {
        let height: CGFloat = compact ? 84 : 120
        let inset: CGFloat = compact ? 12 : 24
        return CGRect(x: safeAreaInsets.leading + inset,
                      y: size.height - safeAreaInsets.bottom - height,
                      width: max(0, size.width - safeAreaInsets.leading - safeAreaInsets.trailing - 2 * inset),
                      height: height)
    }

    var contentFrame: CGRect {
        let availableHeight = max(1, controlsFrame.minY)
        let width = min(size.width, availableHeight * (compact ? 2.1 : 1.95))
        let height = min(availableHeight, width / 1.55)
        return CGRect(x: (size.width - width) / 2,
                      y: (availableHeight - height) / 2,
                      width: width, height: height)
    }

    var menuFrame: CGRect {
        let side: CGFloat = 48
        var rect = CGRect(x: size.width - safeAreaInsets.trailing - (compact ? 12 : 20) - side,
                          y: max(safeAreaInsets.top, compact ? 10 : 16),
                          width: side, height: side)
        // In wide tablet scenes, leave the sun, clouds and eight stars clear.
        // On a phone the menu is already outside the centered story picture.
        let clearance: CGFloat
        switch storyPageId {
        case "tree": clearance = 0.28
        case "basket": clearance = 0.18
        case "pen": clearance = 0.14
        default: clearance = 0
        }
        if clearance > 0, rect.intersects(contentFrame) {
            rect.origin.y = max(rect.minY, contentFrame.minY + contentFrame.height * clearance)
        }
        return rect
    }

    static func rect(_ bounds: [Double], in viewport: CGSize) -> CGRect {
        CGRect(x: bounds[0] * viewport.width, y: bounds[1] * viewport.height,
               width: bounds[2] * viewport.width, height: bounds[3] * viewport.height)
    }
}
