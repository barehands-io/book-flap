import SwiftUI

@main
struct BookFlapApp: App {
    var body: some Scene {
        WindowGroup { ContentPreview() }
    }
}

private struct ContentPreview: View {
    @State private var result: Result<BookContent, Error>?

    var body: some View {
        Group {
            switch result {
            case .success(let book):
                if let edition = book.editions[book.manifest.defaultLocale] {
                    BookReaderView(book: book, edition: edition)
                }
            case .failure(let error):
                ContentUnavailableView {
                    Label("Could not load the book", systemImage: "book.closed")
                } description: {
                    Text(error.localizedDescription)
                } actions: {
                    Button("Try again", action: load)
                }
            case nil:
                ProgressView().onAppear(perform: load)
            }
        }
    }

    private func load() {
        result = Result { try BookContentLoader.bundled() }
    }
}
