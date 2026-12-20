import SwiftUI

extension BookLocale {
    func spokenText(_ text: String) -> AttributedString {
        var value = AttributedString(text)
        value.languageIdentifier = speechLang ?? lang
        return value
    }
}

struct ReadingSheet: View {
    @Environment(\.dismiss) private var dismiss
    let edition: BookContent.Edition
    let open: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    let page = edition.page
                    lines(page.closed)
                    if open {
                        Divider()
                        lines(page.open + [page.sound] + edition.ending)
                    }
                }
                .font(.custom(BookTheme.fontName(bold: false), size: 26, relativeTo: .title2))
                .foregroundStyle(BookTheme.story)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
            }
            .background(BookTheme.background)
            .navigationTitle("Read text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
            }
        }
    }

    private func lines(_ strings: [String]) -> some View {
        ForEach(strings.indices, id: \.self) { index in
            Text(edition.locale.spokenText(strings[index]))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
