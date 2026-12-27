import SwiftUI

struct ServicesView: View {
    @StateObject private var api = FerroAPI.shared

    @State private var services: [ServiceItem] = []
    @State private var onlyRunning = false
    @State private var query = ""
    @State private var errorText: String?

    private var filtered: [ServiceItem] {
        var list = services
        if onlyRunning { list = list.filter { $0.running ?? false } }
        if let key = nb(query) {
            list = list.filter { $0.name.localizedCaseInsensitiveContains(key) }
        }
        return list.sorted { a, b in
            if (a.running ?? false) != (b.running ?? false) { return a.running ?? false }
            return a.name < b.name
        }
    }

    private var runningCount: Int { services.filter { $0.running ?? false }.count }

    var body: some View {
        NavigationStack {
            ZStack {
                Background()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            Text("运行中 \(runningCount) / 共 \(services.count)")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Toggle("只看运行", isOn: $onlyRunning)
                                .font(.system(size: 11))
                                .toggleStyle(.switch)
                                .tint(.cyan)
                                .fixedSize()
                        }

                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass").font(.caption).foregroundStyle(.secondary)
                            TextField("搜服务名（smartdns / zerotier …）", text: $query)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .font(.system(size: 13, design: .monospaced))
                        }
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        if let errorText = errorText {
                            Text(errorText).font(.caption).foregroundStyle(.orange)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        ForEach(filtered) { s in serviceRow(s) }
                    }
                    .padding(16)
                }
                .refreshable { await load() }
            }
            .navigationTitle("服务")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task { await load() }
    }

    private func serviceRow(_ s: ServiceItem) -> some View {
        let running = s.running ?? false
        let enabled = s.enabled ?? false
        let color: Color = running ? .green : (enabled ? .orange : Color.gray.opacity(0.5))
        return HStack(spacing: 10) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(s.name).font(.system(size: 13, design: .monospaced))
            if s.protected_core ?? false {
                Text("CORE")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.purple)
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .background(Capsule().fill(Color.purple.opacity(0.14)))
            }
            Spacer(minLength: 6)
            if let rss = s.rss_kb, rss > 0 {
                Text(rss >= 1024 ? "\(rss / 1024)MB" : "\(rss)KB")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            Text(running ? "运行" : (enabled ? "已启用" : "停用"))
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(color)
                .frame(width: 42, alignment: .trailing)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func load() async {
        do {
            services = (try await api.fetchServices()).services ?? []
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }
}
