import SwiftUI

/// Free Dictionary API ашигласан англи толь.
struct DictionaryView: View {
    var embedded = false
    @State private var word = ""
    @State private var entries: [DictionaryEntry] = []
    @State private var error: String?
    @State private var loading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if embedded {
                    BigTitle(text: "Англи толь")
                } else {
                    SubScreenHeader(title: "Англи\nтоль")
                }
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
                    TextField("Англи үг (ж: algorithm)", text: $word)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .onSubmit { Task { await lookup() } }
                    if loading { ProgressView() }
                }
                .padding(14)
                .background(Theme.card, in: Capsule())

                Button("Хайх") { Task { await lookup() } }
                    .buttonStyle(PillButtonStyle())
                    .disabled(word.trimmingCharacters(in: .whitespaces).isEmpty || loading)

                if let error {
                    PastelCard(color: Theme.pink) { Text(error).font(.system(size: 14, design: .rounded)) }
                }

                ForEach(entries) { entry in
                    PastelCard(color: Theme.sky) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(entry.word).font(Theme.title(24))
                                if let p = entry.phonetic { Text(p).foregroundStyle(Theme.ink.opacity(0.6)) }
                            }
                            ForEach(entry.meanings) { m in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(m.partOfSpeech)
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .padding(.horizontal, 10).padding(.vertical, 4)
                                        .background(.white, in: Capsule())
                                    ForEach(Array(m.definitions.prefix(3).enumerated()), id: \.offset) { i, d in
                                        Text("\(i + 1). \(d.definition)").font(.system(size: 14, design: .rounded))
                                        if let ex = d.example {
                                            Text("“\(ex)”").font(.system(size: 13, design: .rounded).italic())
                                                .foregroundStyle(Theme.ink.opacity(0.6))
                                        }
                                    }
                                    if let syn = m.synonyms, !syn.isEmpty {
                                        Text("Ойролцоо: " + syn.prefix(5).joined(separator: ", "))
                                            .font(.system(size: 12, design: .rounded))
                                            .foregroundStyle(Theme.ink.opacity(0.6))
                                    }
                                }
                            }
                        }
                        .foregroundStyle(Theme.ink)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(embedded ? .visible : .hidden, for: .navigationBar)
    }

    private func lookup() async {
        guard !word.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        loading = true
        defer { loading = false }
        do {
            entries = try await DictionaryAPI.lookup(word)
            error = nil
            AnalyticsService.log("dictionary_lookup")
        } catch {
            entries = []
            self.error = error.localizedDescription
        }
    }
}
