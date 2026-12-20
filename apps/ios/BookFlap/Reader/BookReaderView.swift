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
            let layout = SceneLayout(size: proxy.size)
            if layout.needsRotation {
                ContentUnavailableView("Turn your device sideways", systemImage: "rotate.right")
                    .onAppear { model.suspend() }
            } else {
                VStack(spacing: layout.compact ? 4 : 12) {
                    header.dynamicTypeSize(...DynamicTypeSize.xLarge)
                    scene(compact: layout.compact)
                        .aspectRatio(layout.ratio, contentMode: .fit)
                        .shadow(color: .brown.opacity(0.14), radius: 12, y: 6)
                    footer(buttonSize: layout.compact ? 60 : 84)
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                }
                .padding(layout.compact ? 6 : 18)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(BookTheme.background.ignoresSafeArea())
        .foregroundStyle(BookTheme.ink)
        .tint(BookTheme.accent)
        .preferredColorScheme(.light)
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

    private var header: some View {
        HStack {
            Text(locale.spokenText(locale.title)).font(.headline)
            Text("\(book.index + 1) / \(book.pages.count)").font(.caption)
            Spacer()
            ForEach(book.manifest.locales, id: \.id) { item in
                Button {
                    model.select(item.id)
                } label: {
                    Text(book.editions[item.id]?.locale.name ?? item.id)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                    .fontWeight(locale.lang == item.id ? .bold : .regular)
                    .accessibilityAddTraits(locale.lang == item.id ? .isSelected : [])
            }
        }
    }

    private func footer(buttonSize: CGFloat) -> some View {
        ViewThatFits(in: .horizontal) {
            controls(buttonSize: buttonSize).labelStyle(.titleAndIcon)
            controls(buttonSize: buttonSize).labelStyle(.iconOnly)
        }
        .frame(maxWidth: .infinity)
    }

    private func controls(buttonSize: CGFloat) -> some View {
        HStack(spacing: 12) {
            Button { model.go(to: book.index - 1) } label: {
                pageArrow("chevron.left", size: buttonSize)
            }
            .buttonStyle(.plain)
            .opacity(book.index == 0 ? 0.35 : 1)
            .accessibilityLabel(locale.ui["back"] ?? "Back")
            .keyboardShortcut(.leftArrow, modifiers: [])
            .disabled(book.index == 0)
            ForEach(book.manifest.scenes, id: \.id) { entry in
                Circle().fill(BookTheme.accent.opacity(entry.id == book.scene.id ? 1 : 0.25))
                    .frame(width: 8, height: 8)
            }
            Spacer()
            if let notice = model.audio.notice {
                Text(notice).font(.caption).lineLimit(3).minimumScaleFactor(0.85)
            }
            Button {
                model.audio.stop()
                showingText = true
            } label: {
                Label("Read text", systemImage: "text.book.closed")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .keyboardShortcut("t", modifiers: .command)
            let reading = model.audio.isReading
            let stop = locale.lang == "ig" ? "Kwụsị" : "Stop reading"
            Button(action: model.readOrStop) {
                Label(reading ? stop : (locale.ui["read"] ?? "Read to me"),
                      systemImage: reading ? "stop.fill" : "speaker.wave.2.fill")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .layoutPriority(1)
            if model.phase.revealsAnswer {
                Button {
                    model.toggle(reduceMotion: reduceMotion)
                } label: {
                    Label(locale.ui["again"] ?? "Again", systemImage: "arrow.counterclockwise")
                        .frame(minWidth: 44, minHeight: 44)
                }
                .disabled(model.phase.moving)
            }
            Spacer()
            let restart = book.isLast && model.phase.revealsAnswer
            Button { model.next(reduceMotion: reduceMotion) } label: {
                pageArrow(restart ? "arrow.clockwise" : "chevron.right", size: buttonSize)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(restart ? (locale.ui["restart"] ?? "Read it again") : (locale.ui["next"] ?? "Next"))
            .keyboardShortcut(.rightArrow, modifiers: [])
            .disabled(book.isLast && model.phase.moving)
        }
        .frame(height: buttonSize)
    }

    private func pageArrow(_ symbol: String, size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(BookTheme.accent, in: Circle())
            .contentShape(Rectangle())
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
            }
            .accessibilityElement(children: .contain)
        }
    }
}
