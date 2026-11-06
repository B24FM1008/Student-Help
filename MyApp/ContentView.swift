import SwiftUI

struct ContentView: View {
    @StateObject private var model = AppModel()

    var body: some View {
        TabView(selection: $model.selection) {
            NavigationStack {
                List {
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("API Explorer", systemImage: "network")
                                .font(.largeTitle.bold())
                            Text("5 өөр API • Цаг агаар, валют, бүтээгдэхүүн, ном, Pokémon.")
                                .foregroundStyle(.secondary)
                            HStack {
                                Label("2 public", systemImage: "globe")
                                Spacer()
                                Label("8 private", systemImage: "lock.shield")
                            }.font(.caption.bold()).foregroundStyle(.indigo)
                        }.padding(.vertical, 12)
                    }
                    Section("Нээлттэй үйлчилгээ") {
                        ForEach(Endpoint.publicRoutes) { route in
                            NavigationLink { ResourceView(endpoint: route, model: model) } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Label(route.title, systemImage: route.symbol)
                                    Text(route.provider).font(.caption).foregroundStyle(.secondary)
                                }.padding(.vertical, 6)
                            }
                        }
                    }
                    Section {
                        Button("Хувийн үйлчилгээнд нэвтрэх") { model.selection = 1 }
                    } footer: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Open-Meteo • Frankfurter • DummyJSON • Open Library • PokéAPI")
                            Link("Weather data by Open-Meteo • CC BY 4.0", destination: URL(string: "https://open-meteo.com/")!)
                        }
                    }
                }.navigationTitle("Нээлттэй")
            }.tabItem { Label("Public", systemImage: "globe") }.tag(0)

            NavigationStack {
                if model.session != nil {
                    List {
                        Section {
                            Label("Сайн уу, \(model.session?.firstName ?? "хэрэглэгч")!", systemImage: "person.crop.circle.fill")
                                .font(.title2.bold()).padding(.vertical, 8)
                        }
                        Section("Нэвтрэлт шаарддаг 8 үйлчилгээ") {
                            ForEach(Endpoint.privateRoutes) { route in
                                NavigationLink { ResourceView(endpoint: route, model: model) } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                    Label(route.title, systemImage: route.symbol)
                                    Text(route.provider).font(.caption).foregroundStyle(.secondary)
                                }.padding(.vertical, 6)
                                }
                            }
                        }
                        Section { Button("Гарах", role: .destructive) { model.logout() } }
                    }.navigationTitle("Миний хэсэг")
                } else {
                    loginForm
                }
            }.tabItem { Label("Хувийн", systemImage: "lock.shield") }.tag(1)
        }.tint(.indigo)
    }

    private var loginForm: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: "lock.shield.fill").font(.system(size: 44)).foregroundStyle(.indigo)
                    Text("Тавтай морил").font(.largeTitle.bold())
                    Text("Нэвтэрч 8 хувийн үйлчилгээг ашиглаарай.").foregroundStyle(.secondary)
                }.padding(.vertical, 16)
                TextField("Хэрэглэгчийн нэр", text: $model.username)
                    .autocorrectionDisabled()
                SecureField("Нууц үг", text: $model.password)
                    .onSubmit { Task { await model.login() } }
                if let error = model.loginError {
                    Label(error, systemImage: "exclamationmark.circle").foregroundStyle(.red)
                }
                Button { Task { await model.login() } } label: {
                    HStack {
                        Spacer()
                        if model.isLoggingIn { ProgressView() } else { Text("Нэвтрэх").bold() }
                        Spacer()
                    }.padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.isLoggingIn || model.username.isEmpty || model.password.isEmpty)
            }
            .disabled(model.isLoggingIn)
            Section("Demo хэрэглэгч") {
                Text("Хэрэглэгч: emilys\nНууц үг: emilyspass").textSelection(.enabled)
                Button("Demo мэдээллийг бөглөх") {
                    model.username = "emilys"
                    model.password = "emilyspass"
                }
                Text("Зөвхөн туршилтын хэрэглэгч ашиглана уу. Нууц үг болон token төхөөрөмжид хадгалагдахгүй.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("Нэвтрэх")
    }
}

struct ResourceView: View {
    let endpoint: Endpoint
    @ObservedObject var model: AppModel
    @StateObject private var state = ResourceState()

    var body: some View {
        Group {
            if endpoint.requiresLogin && model.session == nil {
                ContentUnavailableView("Нэвтрэх шаардлагатай", systemImage: "lock", description: Text("Хувийн хэсгээс дахин нэвтэрнэ үү."))
            } else if state.loading && state.rows.isEmpty {
                ProgressView("Өгөгдөл ачаалж байна…")
            } else if let error = state.error {
                ContentUnavailableView {
                    Label("Ачаалж чадсангүй", systemImage: "wifi.exclamationmark")
                } description: { Text(error) } actions: {
                    Button("Дахин оролдох") { Task { await load() } }
                }
            } else {
                List {
                    Section {
                        Text(endpoint.provider).font(.caption.bold()).foregroundStyle(.indigo)
                        Label(endpoint.requiresLogin ? "Нэвтэрсэн хэрэглэгч" : "Нээлттэй хандалт", systemImage: endpoint.requiresLogin ? "lock.shield" : "globe")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(state.rows) { row in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(row.title).font(.headline)
                            if !row.detail.isEmpty { Text(row.detail).font(.subheadline).foregroundStyle(.secondary) }
                        }.padding(.vertical, 8)
                    }
                    if state.rows.isEmpty { Text("Өгөгдөл алга.").foregroundStyle(.secondary) }
                }.refreshable { await load() }
            }
        }
        .navigationTitle(endpoint.title)
        .toolbar {
            Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }
                .disabled(state.loading || (endpoint.requiresLogin && model.session == nil))
        }
        .task { await load() }
        .onChange(of: model.session?.accessToken == nil) { _, loggedOut in
            if loggedOut && endpoint.requiresLogin { state.rows = [] }
        }
    }

    @MainActor private func load() async {
        guard !state.loading else { return }
        state.loading = true
        state.error = nil
        defer { state.loading = false }
        do { state.rows = try await model.load(endpoint) }
        catch is CancellationError { }
        catch { state.error = error.localizedDescription }
    }
}
