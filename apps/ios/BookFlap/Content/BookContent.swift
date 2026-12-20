import UIKit

struct BookContent {
    let manifest: BookManifest
    let pages: [Page]
    let readerGround: CGImage?
    private(set) var index = 0
    var scene: BookScene { pages[index].scene }
    var editions: [String: Edition] { pages[index].editions }
    var isLast: Bool { index == pages.count - 1 }

    mutating func move(to destination: Int) {
        precondition(pages.indices.contains(destination))
        index = destination
    }

    struct Page {
        let scene: BookScene
        let editions: [String: Edition]
    }

    struct Panels {
        let closed: CGImage
        let open: CGImage
    }

    struct Edition {
        struct SoundTarget: Identifiable {
            let id: Int
            let bounds: [Double]
            let label: String
            let source: AudioSource
        }

        let panels: Panels
        let locale: BookLocale
        let page: BookLocale.Page
        let closedAudio: [AudioSource]
        let openAudio: [AudioSource]
        let soundTargets: [SoundTarget]

        var ending: [String] {
            var lines = page.showDialogue ? [page.ask, page.reply].filter { !$0.isEmpty } : []
            if page.audio.ending?.isEmpty == false, let end = locale.ui["theEnd"] {
                lines.append(end)
            }
            return lines
        }
    }

    enum AudioSource: Equatable {
        case file(URL)
        case speech(String)
        case unavailable(String)
    }
}

struct BookManifest: Decodable {
    struct Entry: Decodable {
        let id: String
        let file: String
        let storyPageId: String?
    }

    let schemaVersion: Int
    let contentVersion: String
    let id: String
    let defaultLocale: String
    let assetCatalog: String
    let scenes: [Entry]
    let locales: [Entry]
}

struct AssetCatalog: Decodable {
    struct Asset: Decodable {
        let id: String
        let type: String
        let available: Bool
        let path: String?
    }

    let schemaVersion: Int
    let pathBase: String
    let assets: [Asset]
}

struct BookScene: Decodable {
    struct Rendering: Decodable {
        struct Canvas: Decodable {
            let width: Int
            let height: Int
        }
        struct Panels: Decodable {
            let closed: [Int]
            let open: [Int]
        }
        let activeMode: String
        let panelAssetId: String
        let languagePanelVariants: [String: String]
        let sourceCanvas: Canvas
        let panels: Panels
    }

    struct Layout: Decodable {
        let coordinates: String
        let closedHotspot: [Double]
        let openHotspot: [Double]
        let animalHotspot: [Double]?
        let chickHotspots: [[Double]]?
        let answerBounds: [Double]
    }

    struct Flap: Decodable {
        struct Hinge: Decodable {
            let edge: String
            let point: [Double]
        }
        struct Motion: Decodable {
            let kind: String
            let durationMs: Int
        }
        let hinge: Hinge
        let motion: Motion
        let prototypeClipPolygon: [[Double]]
    }

    struct Audio: Decodable {
        let primaryEffectId: String
        let secondaryEffectId: String?
        let languagePrimaryEffectIds: [String: String]?
    }

    let schemaVersion: Int
    let id: String
    let storyPageId: String
    let night: Bool
    let rendering: Rendering
    let layout: Layout
    let flap: Flap
    let audio: Audio
}

struct BookLocale: Decodable {
    struct Page: Decodable {
        struct Audio: Decodable {
            let closed: [Step]
            let open: [Step]
            let dialogue: [Step]?
            let ending: [Step]?
        }
        let id: String
        let closed: [String]
        let open: [String]
        let sound: String
        let ask: String
        let reply: String
        let showDialogue: Bool
        let audio: Audio
    }

    struct Step: Decodable {
        let recordingId: String?
        let fallbackText: String?
        let say: String?
        let effect: String?
    }

    let schemaVersion: Int
    let lang: String
    let name: String
    let title: String
    let speechLang: String?
    let ui: [String: String]
    let pages: [Page]
}
