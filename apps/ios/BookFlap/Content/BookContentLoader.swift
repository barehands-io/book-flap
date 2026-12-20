import UIKit

struct BookContentLoader {
    struct InvalidContent: LocalizedError {
        let detail: String
        init(_ detail: String) { self.detail = detail }
        var errorDescription: String? { detail }
    }

    let root: URL

    static func bundled() throws -> BookContent {
        guard let root = Bundle.main.url(forResource: "BookContent", withExtension: nil) else {
            throw InvalidContent("BookContent is missing from the app.")
        }
        return try BookContentLoader(root: root).load()
    }

    private func url(_ path: String) throws -> URL {
        let components = path.split(separator: "/", omittingEmptySubsequences: false)
        guard !components.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }) else {
            throw InvalidContent("Invalid book path: \(path)")
        }
        return root.appendingPathComponent(path)
    }

    private func decode<T: Decodable>(_ path: String) throws -> T {
        let data = try Data(contentsOf: url(path))
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch let error as DecodingError {
            throw InvalidContent("Invalid \(path): \(error.localizedDescription)")
        }
    }

    func load() throws -> BookContent {
        let manifest: BookManifest = try decode("manifest.json")
        guard manifest.schemaVersion == 1, !manifest.id.isEmpty,
              let entry = manifest.scenes.first(where: { $0.storyPageId == "bush" }),
              entry.id == "scene-bush-morning" else {
            throw InvalidContent("Unsupported manifest or missing bush scene.")
        }
        let scene: BookScene = try decode(entry.file)
        guard scene.schemaVersion == 1, scene.id == entry.id, scene.storyPageId == entry.storyPageId,
              scene.rendering.activeMode == "painted-panels" else {
            throw InvalidContent("Invalid painted scene: \(entry.file)")
        }
        try validateGeometry(scene)
        let catalog: AssetCatalog = try decode(manifest.assetCatalog)
        guard catalog.schemaVersion == 1, catalog.pathBase == "bundle-root",
              Set(catalog.assets.map(\.id)).count == catalog.assets.count else {
            throw InvalidContent("Invalid asset catalog.")
        }
        func assetURL(_ id: String, type: String) throws -> URL? {
            guard !id.isEmpty, let asset = catalog.assets.first(where: { $0.id == id }),
                  asset.type == type else { throw InvalidContent("Unknown \(type) asset: \(id)") }
            guard asset.available, let path = asset.path else { return nil }
            let file = try url(path)
            return FileManager.default.isReadableFile(atPath: file.path) ? file : nil
        }

        let rendering = scene.rendering
        guard let file = try assetURL(rendering.panelAssetId, type: "scene-panels"),
              let image = UIImage(contentsOfFile: file.path), image.imageOrientation == .up,
              let sheet = image.cgImage, sheet.width == rendering.sourceCanvas.width,
              sheet.height == rendering.sourceCanvas.height else {
            throw InvalidContent("Missing or invalid artwork: \(rendering.panelAssetId)")
        }
        func crop(_ values: [Int]) throws -> CGImage {
            guard values.count == 4, values[0] >= 0, values[1] >= 0,
                  values[2] > 0, values[3] > 0,
                  values[0] <= sheet.width - values[2], values[1] <= sheet.height - values[3],
                  let panel = sheet.cropping(to: CGRect(x: values[0], y: values[1], width: values[2], height: values[3]))
            else { throw InvalidContent("Invalid panel crop in \(scene.id).") }
            return panel
        }

        func resolve(_ step: BookLocale.Step) throws -> BookContent.AudioSource {
            switch (step.recordingId, step.say, step.effect) {
            case let (id?, nil, nil):
                if let file = try assetURL(id, type: "narration") { return .file(file) }
                if let text = step.fallbackText, !text.isEmpty { return .speech(text) }
                return .unavailable(id)
            case let (nil, text?, nil) where !text.isEmpty:
                return .speech(text)
            case let (nil, nil, effect?) where effect == "primary" || effect == "secondary":
                let id = effect == "primary" ? scene.audio.primaryEffectId : scene.audio.secondaryEffectId
                guard let id, let file = try assetURL(id, type: "sound-effect") else {
                    throw InvalidContent("Missing \(effect) effect in \(scene.id).")
                }
                return .file(file)
            default:
                throw InvalidContent("Invalid audio instruction in \(scene.id).")
            }
        }

        var editions: [String: BookContent.Edition] = [:]
        for item in manifest.locales {
            let locale: BookLocale = try decode(item.file)
            guard locale.schemaVersion == 1, locale.lang == item.id, editions[item.id] == nil,
                  let page = locale.pages.first(where: { $0.id == scene.storyPageId }),
                  !page.closed.isEmpty, !page.open.isEmpty else {
                throw InvalidContent("Invalid bush page in \(item.file).")
            }
            let dialogue = page.showDialogue ? (page.audio.dialogue ?? []) : []
            let reveal = page.audio.open + dialogue + (page.audio.ending ?? [])
            editions[item.id] = try BookContent.Edition(
                locale: locale, page: page, closedAudio: page.audio.closed.map(resolve),
                openAudio: reveal.map(resolve)
            )
        }
        guard editions[manifest.defaultLocale] != nil else { throw InvalidContent("Missing default language.") }
        return try BookContent(manifest: manifest, scene: scene, editions: editions,
                               closedPanel: crop(rendering.panels.closed), openPanel: crop(rendering.panels.open))
    }

    private func validateGeometry(_ scene: BookScene) throws {
        let layout = scene.layout
        let flap = scene.flap
        let rectangles = [layout.closedHotspot, layout.openHotspot, layout.answerBounds]
        let points = flap.prototypeClipPolygon + [flap.hinge.point]
        guard layout.coordinates == "normalized-top-left",
              rectangles.allSatisfy({ r in
                  r.count == 4 && r[0] >= 0 && r[1] >= 0 && r[2] > 0 && r[3] > 0
                      && r[0] + r[2] <= 1.000001 && r[1] + r[3] <= 1.000001
              }),
              flap.prototypeClipPolygon.count >= 3,
              points.allSatisfy({ $0.count == 2 && $0.allSatisfy { (0...1).contains($0) } }),
              flap.hinge.edge == "bottom", flap.motion.kind == "fold-down", flap.motion.durationMs > 0
        else { throw InvalidContent("Invalid flap geometry in \(scene.id).") }
    }
}
