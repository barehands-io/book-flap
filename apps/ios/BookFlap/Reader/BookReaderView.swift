import AVFoundation
import SwiftUI

struct BookReaderView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var showingText = false
    @State private var model: BookReaderModel
    private var book: BookContent { model.book }
    private var locale: BookLocale { model.edition.locale }

    init(book: BookContent, edition: BookContent.Edition) {
        _model = State(initialValue: BookReaderModel(book: book, edition: edition, output: DevicePlayback()))
    }

    var body: some View {
        GeometryReader { proxy in
            // Capture the real safe area before expanding the painted canvas.
            // Ignoring it on this reader would zero the insets on notched phones.
            let insets = proxy.safeAreaInsets
            let size = CGSize(width: proxy.size.width + insets.leading + insets.trailing,
                              height: proxy.size.height + insets.top + insets.bottom)
            let layout = SceneLayout(size: size, safeAreaInsets: insets, storyPageId: book.scene.storyPageId)
            Group {
                if layout.needsRotation {
                    ContentUnavailableView("Turn your device sideways", systemImage: "rotate.right")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .onAppear { model.suspend() }
                } else {
                    ZStack(alignment: .topLeading) {
                        PaintedBackdrop(book: book, panels: model.edition.panels, layout: layout)
                        scene(compact: layout.compact)
                            .frame(width: layout.contentFrame.width, height: layout.contentFrame.height)
                            .position(x: layout.contentFrame.midX, y: layout.contentFrame.midY)
                            .accessibilityElement(children: .contain)
                            .accessibilityLabel("\(book.index + 1) / \(book.pages.count)")
                            .accessibilityIdentifier("book-artwork")
                        options
                            .frame(width: layout.menuFrame.width, height: layout.menuFrame.height)
                            .position(x: layout.menuFrame.midX, y: layout.menuFrame.midY)
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        controls(layout: layout)
                            .frame(width: layout.controlsFrame.width, height: layout.controlsFrame.height)
                            .position(x: layout.controlsFrame.midX, y: layout.controlsFrame.midY)
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    }
                    .clipped()
                }
            }
            .frame(width: size.width, height: size.height)
            .offset(x: -insets.leading, y: -insets.top)
        }
        .background(BookTheme.background.ignoresSafeArea())
        .foregroundStyle(BookTheme.ink)
        .tint(BookTheme.accent)
        .preferredColorScheme(.light)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showingText) {
            ReadingSheet(edition: model.edition, open: model.phase == .open)
        }
        .onChange(of: model.phase) { _, phase in
            guard phase == .open, voiceOver, scenePhase == .active, !showingText,
                  !model.audio.isReading else { return }
            let page = model.edition.page
            let reveal = (page.open + [page.sound] + model.edition.ending).joined(separator: " ")
            AccessibilityNotification.Announcement(locale.spokenText(reveal)).post()
        }
        .task(id: model.generation) { [token = model.generation] in
            guard model.phase.moving else { return }
            do {
                try await Task.sleep(until: model.started.advanced(by: .seconds(model.duration)), clock: .continuous)
                model.finish(token)
            } catch is CancellationError {
                return
            } catch {
                model.finish(token)
                assertionFailure(error.localizedDescription)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { model.suspend() }
        }
        .onChange(of: reduceMotion) { _, enabled in
            if enabled { model.settle() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { event in
            model.handleInterruption(event)
        }
        .onDisappear { model.suspend() }
    }

    private var options: some View {
        Menu {
            Section("Language") {
                ForEach(book.manifest.locales, id: \.id) { item in
                    Button {
                        model.select(item.id)
                    } label: {
                        let name = book.editions[item.id]?.locale.name ?? item.id
                        if locale.lang == item.id {
                            Label(name, systemImage: "checkmark")
                        } else {
                            Text(name)
                        }
                    }
                    .accessibilityAddTraits(locale.lang == item.id ? .isSelected : [])
                }
            }
            Button("Read text", systemImage: "text.book.closed", action: showReadingSheet)
                .keyboardShortcut("t", modifiers: .command)
            if model.phase.revealsAnswer {
                Button(locale.ui["again"] ?? "Again", systemImage: "arrow.counterclockwise") {
                    model.toggle(reduceMotion: reduceMotion)
                }
                .disabled(model.phase.moving)
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .frame(width: 48, height: 48)
                .background(BookTheme.background.opacity(0.95), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.65), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 5, y: 2)
                .contentShape(Circle())
        }
        .menuStyle(.borderlessButton)
        .tint(BookTheme.accent)
        .accessibilityLabel("Book options")
        .accessibilityIdentifier("reader-menu")
    }

    private func controls(layout: SceneLayout) -> some View {
        HStack(spacing: 16) {
            Button { model.go(to: book.index - 1) } label: {
                pageArrow("chevron.left", size: layout.buttonSize)
            }
            .buttonStyle(.plain)
            .opacity(book.index == 0 ? 0.35 : 1)
            .accessibilityLabel(locale.ui["back"] ?? "Back")
            .accessibilityIdentifier("page-back")
            .keyboardShortcut(.leftArrow, modifiers: [])
            .disabled(book.index == 0)

            VStack(spacing: layout.compact ? 4 : 7) {
                HStack(spacing: 8) {
                    ForEach(book.manifest.scenes, id: \.id) { entry in
                        Circle()
                            .fill(entry.id == book.scene.id ? BookTheme.accent : BookTheme.background)
                            .frame(width: 8, height: 8)
                            .overlay(Circle().strokeBorder(BookTheme.accent.opacity(0.3), lineWidth: 1))
                    }
                }
                .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                .accessibilityHidden(true)

                let reading = model.audio.isReading
                let stop = locale.lang == "ig" ? "Kwụsị" : "Stop reading"
                let label = reading ? stop : (locale.ui["read"] ?? "Read to me")
                Button(action: model.readOrStop) {
                    Label(label, systemImage: reading ? "stop.fill" : "speaker.wave.2.fill")
                        .font(.system(size: layout.compact ? 16 : 18, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, layout.compact ? 16 : 22)
                        .frame(minHeight: 44)
                        .background(BookTheme.background.opacity(0.95), in: Capsule())
                        .overlay(Capsule().strokeBorder(.white.opacity(0.7), lineWidth: 1))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label)
                .accessibilityIdentifier("read-aloud")

                if let notice = model.audio.notice {
                    Text(notice)
                        .font(.system(size: layout.compact ? 10 : 12))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(BookTheme.background.opacity(0.95), in: Capsule())
                }
            }
            .frame(maxWidth: .infinity)

            let restart = book.isLast && model.phase.revealsAnswer
            Button { model.next(reduceMotion: reduceMotion) } label: {
                pageArrow(restart ? "arrow.clockwise" : "chevron.right", size: layout.buttonSize)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(restart ? (locale.ui["restart"] ?? "Read it again") : (locale.ui["next"] ?? "Next"))
            .accessibilityIdentifier("page-next")
            .keyboardShortcut(.rightArrow, modifiers: [])
            .disabled(book.isLast && model.phase.moving)
        }
    }

    private func pageArrow(_ symbol: String, size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(BookTheme.accent, in: Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
            .contentShape(Rectangle())
    }

    private func showReadingSheet() {
        model.suspend()
        showingText = true
    }

    private func scene(compact: Bool) -> some View {
        TimelineView(.animation(paused: !model.phase.moving)) { _ in
            let time = model.started.duration(to: .now).components
            let elapsed = Double(time.seconds) + Double(time.attoseconds) / 1e18
            let frame = FlapFrame(phase: model.phase, elapsed: elapsed, duration: model.duration,
                                  door: book.scene.flap.motion.kind == "swing-left")
            PaintedSceneView(book: book, edition: model.edition, frame: frame, compact: compact)
        }
        .overlay {
            GeometryReader { proxy in
                let layout = book.scene.layout
                let open = model.phase.revealsAnswer
                let rect = SceneLayout.rect(open ? layout.openHotspot : layout.closedHotspot, in: proxy.size)
                let door = book.scene.flap.motion.kind == "swing-left"
                if model.phase == .closed {
                    Image(systemName: door ? "arrow.left" : "arrow.down")
                        .font(.system(size: proxy.size.width * 0.016, weight: .semibold))
                        .foregroundStyle(BookTheme.ink)
                        .padding(4)
                        .background(door ? BookTheme.background : .clear, in: Circle())
                        .position(x: rect.minX + rect.width * (door ? 0.82 : 0.53),
                                  y: rect.minY + rect.height * (door ? 0.59 : 0.01) + proxy.size.width * 0.019)
                        .accessibilityHidden(true)
                }
                Button {
                    model.toggle(reduceMotion: reduceMotion)
                } label: {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(width: max(44, rect.width), height: max(44, rect.height))
                .position(x: rect.midX, y: rect.midY)
                .disabled(model.phase.moving)
                .accessibilityLabel(open ? (locale.lang == "ig" ? "Mechie mkpuchi ahụ" : "Close the flap")
                                         : (locale.ui["lift"] ?? "Lift the flap!"))
                .accessibilityValue(open ? "Expanded" : "Collapsed")
                .accessibilityHint(open ? (locale.ui["again"] ?? "Again") : (locale.ui["tap"] ?? "Tap to look"))
                .accessibilitySortPriority(1)
                .accessibilityIdentifier("flap")
                if model.phase == .open {
                    ForEach(model.edition.soundTargets.indices, id: \.self) { index in
                        let target = model.edition.soundTargets[index]
                        let area = SceneLayout.rect(target.bounds, in: proxy.size)
                        Button { model.playSound(target) } label: {
                            Color.clear.contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .frame(width: max(44, area.width), height: max(44, area.height))
                        .position(x: area.midX, y: area.midY)
                        .accessibilityLabel(Text(locale.spokenText(target.label)))
                        .accessibilityIdentifier("animal-sound-\(index)")
                    }
                }
            }
            .accessibilityElement(children: .contain)
        }
    }
}

private struct PaintedBackdrop: View {
    let book: BookContent
    let panels: BookContent.Panels
    let layout: SceneLayout

    var body: some View {
        let image = panels.closed
        let extensionHeight = layout.size.height - layout.contentFrame.maxY
        ZStack(alignment: .topLeading) {
            Image(decorative: image, scale: 1)
                .resizable()
                .scaledToFill()
                .frame(width: layout.size.width, height: layout.size.height)
                .blur(radius: 28)
                .scaleEffect(1.12)
            Group {
                if let ground = book.readerGround {
                    Image(decorative: ground, scale: 1)
                        .resizable()
                        .scaledToFill()
                } else {
                    BookTheme.accent
                }
            }
                .colorMultiply(book.scene.night ? Color(red: 0.6, green: 0.7, blue: 0.85)
                               : book.scene.storyPageId == "basket" ? Color(red: 1, green: 0.86, blue: 0.72) : .white)
                .overlay(book.scene.night ? Color(red: 0.04, green: 0.13, blue: 0.22).opacity(0.35) : .clear)
                .frame(width: layout.size.width, height: extensionHeight + 32)
                .clipped()
                .position(x: layout.size.width / 2,
                          y: layout.contentFrame.maxY + extensionHeight / 2 - 8)
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
