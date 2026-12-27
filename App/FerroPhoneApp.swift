import SwiftUI

@main
struct FerroApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView().preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @StateObject private var api = FerroAPI.shared
    @State private var password = ""
    @State private var address = FerroAPI.shared.baseURL
    @State private var busy = false
    @State private var errorText: String?

    var body: some View {
        ZStack {
            Background()
            if api.loggedIn {
                RootView()
            } else {
                loginPanel
            }
        }
        .animation(.easeInOut(duration: 0.25), value: api.loggedIn)
        .task {
            await api.probeSession()
            address = api.baseURL
        }
    }

    private var loginPanel: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Image(systemName: "wifi.router.fill")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundStyle(LinearGradient(colors: [.cyan, .blue],
                                                       startPoint: .top, endPoint: .bottom))
                    Text("Ferro 控制台")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                    Text("FerroOS 6.x · 路由器管理")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.top, 56)
                .padding(.bottom, 8)

                Card("路由器地址") {
                    HStack(spacing: 8) {
                        Image(systemName: "link").font(.caption).foregroundStyle(.secondary)
                        TextField("http://10.10.10.1", text: $address)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .font(.system(.body, design: .monospaced))
                    }
                }

                Card("管理密码") {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill").font(.caption).foregroundStyle(.secondary)
                        SecureField("root 的密码", text: $password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }

                if let errorText = errorText {
                    Text(errorText)
                        .font(.caption).foregroundStyle(Color.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }

                Button {
                    Task { await doLogin() }
                } label: {
                    HStack(spacing: 8) {
                        if busy { ProgressView().tint(.black) }
                        Text(busy ? "连接中" : "连 接")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        LinearGradient(colors: [.cyan, Color(red: 0.25, green: 0.72, blue: 1.0)],
                                       startPoint: .leading, endPoint: .trailing),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                    .foregroundStyle(.black)
                }
                .disabled(busy || password.isEmpty)

                Text("账号固定 root；需与路由器在同一局域网。密码仅用于换取 session。")
                    .font(.caption2).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(20)
        }
    }

    private func doLogin() async {
        busy = true
        errorText = nil
        api.saveBase(address)
        address = api.baseURL
        do {
            try await api.login(password: password)
            if api.loggedIn { password = "" } else { errorText = "路由器未返回授权状态" }
        } catch {
            errorText = error.localizedDescription
        }
        busy = false
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            DashboardView().tabItem { Label("概览", systemImage: "gauge.with.needle") }
            ClientsView().tabItem { Label("终端", systemImage: "laptopcomputer.and.iphone") }
            WirelessView().tabItem { Label("Wi-Fi", systemImage: "wifi") }
            ServicesView().tabItem { Label("服务", systemImage: "square.stack.3d.up") }
            SettingsView().tabItem { Label("设置", systemImage: "gearshape") }
        }
        .tint(.cyan)
    }
}
