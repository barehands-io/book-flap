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
    var needsRotation: Bool { size.width <= 650 && size.height > size.width }
    var compact: Bool { size.width > size.height && size.height <= 500 }
    var ratio: CGFloat { compact ? 2.1 : 1.95 }

    static func rect(_ bounds: [Double], in viewport: CGSize) -> CGRect {
        CGRect(x: bounds[0] * viewport.width, y: bounds[1] * viewport.height,
               width: bounds[2] * viewport.width, height: bounds[3] * viewport.height)
    }
}
