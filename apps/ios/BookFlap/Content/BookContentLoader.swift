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
              !manifest.scenes.isEmpty,
              Set(manifest.scenes.map(\.id)).count == manifest.scenes.count,
              Set(manifest.scenes.compactMap(\.storyPageId)).count == manifest.scenes.count else {
            throw InvalidContent("Unsupported manifest or invalid scene list.")
        }
        let catalog: AssetCatalog = try decode(manifest.assetCatalog)
        guard catalog.schemaVersion == 1, catalog.pathBase == "bundle-root",
              Set(catalog.assets.map(\.id)).count == catalog.assets.count else {
            throw InvalidContent("Invalid asset catalog.")
        }
        var locales: [BookLocale] = []
        for item in manifest.locales {
            let locale: BookLocale = try decode(item.file)
            guard locale.schemaVersion == 1, locale.lang == item.id,
                  !locales.contains(where: { $0.lang == item.id }) else {
                throw InvalidContent("Invalid locale: \(item.file)")
            }
            locales.append(locale)
        }
        guard locales.contains(where: { $0.lang == manifest.defaultLocale }) else {
            throw InvalidContent("Missing default language.")
        }
        let pages = try manifest.scenes.map { try loadPage($0, catalog: catalog, locales: locales) }
        // Presentation art is optional so older portable bundles still open.
        // Resolve its canonical ID exactly like every other bundled image.
        var ground: CGImage?
        if let asset = catalog.assets.first(where: { $0.id == "environment-reader-meadow-extension" }),
           asset.type == "environment", asset.available, let path = asset.path,
           let image = UIImage(contentsOfFile: try url(path).path), image.imageOrientation == .up {
            ground = image.cgImage
        }
        return BookContent(manifest: manifest, pages: pages, readerGround: ground)
    }

    private func loadPage(_ entry: BookManifest.Entry, catalog: AssetCatalog,
                          locales: [BookLocale]) throws -> BookContent.Page {
        let scene: BookScene = try decode(entry.file)
        guard scene.schemaVersion == 1, !scene.id.isEmpty, scene.id == entry.id,
              !scene.storyPageId.isEmpty, scene.storyPageId == entry.storyPageId,
              scene.rendering.activeMode == "painted-panels" else {
            throw InvalidContent("Invalid painted scene: \(entry.file)")
        }
        try validateGeometry(scene)
        func assetURL(_ id: String, type: String) throws -> URL? {
            guard !id.isEmpty, let asset = catalog.assets.first(where: { $0.id == id }),
                  asset.type == type else { throw InvalidContent("Unknown \(type) asset: \(id)") }
            guard asset.available, let path = asset.path else { return nil }
            let file = try url(path)
            return FileManager.default.isReadableFile(atPath: file.path) ? file : nil
        }

        let rendering = scene.rendering
        func crop(_ values: [Int], from sheet: CGImage) throws -> CGImage {
            guard values.count == 4, values[0] >= 0, values[1] >= 0,
                  values[2] > 0, values[3] > 0,
                  values[0] <= sheet.width - values[2], values[1] <= sheet.height - values[3],
                  let panel = sheet.cropping(to: CGRect(x: values[0], y: values[1], width: values[2], height: values[3]))
            else { throw InvalidContent("Invalid panel crop in \(scene.id).") }
            return panel
        }
        var panels: [String: BookContent.Panels] = [:]
        for id in Set(rendering.languagePanelVariants.values).union([rendering.panelAssetId]) {
            guard let file = try assetURL(id, type: "scene-panels"),
                  let image = UIImage(contentsOfFile: file.path), image.imageOrientation == .up,
                  let sheet = image.cgImage, sheet.width == rendering.sourceCanvas.width,
                  sheet.height == rendering.sourceCanvas.height else {
                throw InvalidContent("Missing or invalid artwork: \(id)")
            }
            panels[id] = try BookContent.Panels(closed: crop(rendering.panels.closed, from: sheet),
                                                open: crop(rendering.panels.open, from: sheet))
        }

        func effectSource(_ id: String?) throws -> BookContent.AudioSource {
            guard let id, let file = try assetURL(id, type: "sound-effect") else {
                throw InvalidContent("Missing sound effect in \(scene.id).")
            }
            return .file(file)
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
                return try effectSource(id)
            default:
                throw InvalidContent("Invalid audio instruction in \(scene.id).")
            }
        }

        var editions: [String: BookContent.Edition] = [:]
        for locale in locales {
            let id = rendering.languagePanelVariants[locale.lang] ?? rendering.panelAssetId
            guard let artwork = panels[id],
                  let page = locale.pages.first(where: { $0.id == scene.storyPageId }),
                  !page.closed.isEmpty, !page.open.isEmpty else {
                throw InvalidContent("Invalid \(scene.storyPageId) page in \(locale.lang).")
            }
            let dialogue = page.showDialogue ? (page.audio.dialogue ?? []) : []
            let reveal = page.audio.open + dialogue + (page.audio.ending ?? [])
            var targets: [BookContent.Edition.SoundTarget] = []
            if let bounds = scene.layout.animalHotspot {
                let effect = scene.audio.languagePrimaryEffectIds?[locale.lang] ?? scene.audio.primaryEffectId
                targets.append(.init(id: targets.count, bounds: bounds, label: page.sound,
                                     source: try effectSource(effect)))
            }
            for bounds in scene.layout.chickHotspots ?? [] {
                targets.append(.init(id: targets.count, bounds: bounds, label: page.reply,
                                     source: try effectSource(scene.audio.secondaryEffectId)))
            }
            editions[locale.lang] = try BookContent.Edition(
                panels: artwork, locale: locale, page: page, closedAudio: page.audio.closed.map(resolve),
                openAudio: reveal.map(resolve), soundTargets: targets
            )
        }
        return BookContent.Page(scene: scene, editions: editions)
    }

    private func validateGeometry(_ scene: BookScene) throws {
        let layout = scene.layout
        let flap = scene.flap
        var rectangles = [layout.closedHotspot, layout.openHotspot, layout.answerBounds]
        if let animal = layout.animalHotspot { rectangles.append(animal) }
        rectangles += layout.chickHotspots ?? []
        let points = flap.prototypeClipPolygon + [flap.hinge.point]
        guard layout.coordinates == "normalized-top-left",
              rectangles.allSatisfy({ r in
                  r.count == 4 && r[0] >= 0 && r[1] >= 0 && r[2] > 0 && r[3] > 0
                      && r[0] + r[2] <= 1.000001 && r[1] + r[3] <= 1.000001
              }),
              flap.prototypeClipPolygon.count >= 3,
              points.allSatisfy({ $0.count == 2 && $0.allSatisfy { (0...1).contains($0) } }),
              (flap.hinge.edge == "bottom" && flap.motion.kind == "fold-down")
                || (flap.hinge.edge == "left" && flap.motion.kind == "swing-left"),
              flap.motion.durationMs > 0
        else { throw InvalidContent("Invalid flap geometry in \(scene.id).") }
    }
}
