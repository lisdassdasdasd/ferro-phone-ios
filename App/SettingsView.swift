import SwiftUI

struct SettingsView: View {
    @StateObject private var api = FerroAPI.shared

    @State private var address = FerroAPI.shared.baseURL
    @State private var showReboot = false
    @State private var showLogout = false
    @State private var toast: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Background()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        Card("路由器地址") {
                            VStack(alignment: .leading, spacing: 8) {
                                TextField("http://10.10.10.1", text: $address)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .keyboardType(.URL)
                                    .font(.system(size: 13, design: .monospaced))
                                HStack {
                                    Text("支持填 Tailscale / ZeroTier 的内网 IP")
                                        .font(.caption2).foregroundStyle(.secondary)
                                    Spacer()
                                    Button("保存") {
                                        api.saveBase(address)
                                        address = api.baseURL
                                        toast = "已保存；重新登录后生效"
                                    }
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.cyan)
                                }
                            }
                        }

                        Card("设备") {
                            VStack(spacing: 8) {
                                infoRow("型号", "G100P · g100s-17n3")
                                Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1)
                                infoRow("固件", "FerroOS 6.1.0")
                                Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1)
                                infoRow("App", "Ferro 控制台 1.0.0")
                            }
                        }

                        Card("操作") {
                            VStack(spacing: 0) {
                                Button {
                                    showReboot = true
                                } label: {
                                    HStack {
                                        Image(systemName: "power")
                                        Text("重启路由器")
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption2).foregroundStyle(.secondary)
                                    }
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(.orange)
                                    .padding(.vertical, 11)
                                }
                                Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1)
                                Button {
                                    showLogout = true
                                } label: {
                                    HStack {
                                        Image(systemName: "rectangle.portrait.and.arrow.right")
                                        Text("退出登录")
                                        Spacer()
                                    }
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Color.red.opacity(0.85))
                                    .padding(.vertical, 11)
                                }
                            }
                        }

                        if let toast = toast {
                            Text(toast).font(.caption).foregroundStyle(.cyan)
                        }

                        Text("API：/api/auth/login · /api/system/general · /api/clients/list · /api/wireless/ssids · /api/system/services · /api/system/reboot")
                            .font(.caption2).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 4)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
        }
        .alert("重启路由器？", isPresented: $showReboot) {
            Button("取消", role: .cancel) {}
            Button("重启", role: .destructive) { Task { await doReboot() } }
        } message: {
            Text("全屋网络会中断约 40 秒。")
        }
        .alert("退出登录？", isPresented: $showLogout) {
            Button("取消", role: .cancel) {}
            Button("退出", role: .destructive) { Task { await api.logout() } }
        }
    }

    private func infoRow(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.system(size: 11, design: .monospaced))
        }
    }

    private func doReboot() async {
        do {
            try await api.reboot()
            toast = "已下发重启，大约 40 秒后回来"
        } catch {
            toast = error.localizedDescription
        }
    }
}
