import SwiftUI

struct DashboardView: View {
    @StateObject private var api = FerroAPI.shared

    @State private var general: General?
    @State private var health: Health?
    @State private var clients: ClientList?
    @State private var refreshing = false
    @State private var errorText: String?
    @State private var lastUpdate: Date?

    private var rxRate: Double { (clients?.clients ?? []).reduce(0) { $0 + ($1.rx_bit_s ?? 0) } }
    private var txRate: Double { (clients?.clients ?? []).reduce(0) { $0 + ($1.tx_bit_s ?? 0) } }

    private var memPercent: Double {
        guard let total = general?.mem_total_kib, total > 0,
              let avail = general?.mem_available_kib else { return 0 }
        return max(0, min(1, Double(total - avail) / Double(total)))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Background()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        heroCard
                        if let errorText = errorText {
                            Text(errorText)
                                .font(.caption).foregroundStyle(.orange)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 4)
                        }
                        HStack(spacing: 10) {
                            speedCard("下载", rxRate, "arrow.down.circle.fill", .cyan)
                            speedCard("上传", txRate, "arrow.up.circle.fill", .mint)
                        }
                        HStack(spacing: 10) {
                            MetricCard("在线终端",
                                       value: "\(clients?.counts?.online ?? 0)",
                                       unit: "/ \(clients?.counts?.total ?? 0)",
                                       icon: "person.2.fill", tint: .cyan)
                            MetricCard("运行时长",
                                       value: general.map { formatUptime($0.uptime_sec ?? 0) } ?? "—",
                                       icon: "clock.fill", tint: .purple)
                        }
                        memoryCard
                        systemCard
                        refreshRow
                    }
                    .padding(16)
                    .padding(.bottom, 8)
                }
                .refreshable { await refresh() }
            }
            .navigationTitle("概览")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task { await poll() }
    }

    private var heroCard: some View {
        Card {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Color.cyan.opacity(0.14)).frame(width: 52, height: 52)
                    Image(systemName: "wifi.router.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.cyan)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(nb(general?.hostname) ?? "FerroOS")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                    Text(api.baseURL)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 3) {
                    statusPill
                    if let ts = lastUpdate {
                        Text(ts, style: .time)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var statusPill: some View {
        let ok = health?.ok ?? false
        return HStack(spacing: 4) {
            Circle().fill(ok ? Color.green : Color.orange).frame(width: 6, height: 6)
            Text(ok ? "在线" : "异常")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ok ? Color.green : Color.orange)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Capsule().fill((ok ? Color.green : Color.orange).opacity(0.12)))
    }

    private func speedCard(_ label: String, _ bps: Double, _ icon: String, _ tint: Color) -> some View {
        let pair = formatBps(bps)
        return MetricCard(label, value: pair.0, unit: pair.1, icon: icon, tint: tint)
    }

    private var memoryCard: some View {
        Card("内存") {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("已用 \(Int(memPercent * 100))%")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Spacer()
                    Text(memText)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.08)).frame(height: 6)
                        Capsule()
                            .fill(memPercent > 0.85
                                  ? LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing)
                                  : LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(6, geo.size.width * memPercent), height: 6)
                    }
                }
                .frame(height: 6)
            }
        }
    }

    private var memText: String {
        guard let g = general, let total = g.mem_total_kib, let avail = g.mem_available_kib else { return "—" }
        return "可用 \(avail / 1024) MB / 共 \(total / 1024) MB"
    }

    private var systemCard: some View {
        Card("系统") {
            VStack(spacing: 8) {
                row("型号", health?.board_id ?? general?.board_id ?? "—")
                divider
                row("CPU", cpuText)
                divider
                row("负载", general?.loadavg ?? "—")
            }
        }
    }

    private var cpuText: String {
        guard let g = general, let cur = g.cpu_cur_mhz else { return "—" }
        return "\(cur) MHz / \(g.cpu_opp_max_mhz ?? cur) MHz"
    }

    private func row(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key).font(.caption).foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1)
    }

    private var refreshRow: some View {
        HStack {
            Spacer()
            Button {
                Task { await refresh() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text(refreshing ? "刷新中" : "刷新")
                }
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private func poll() async {
        while !Task.isCancelled {
            await refresh()
            try? await Task.sleep(nanoseconds: 3_000_000_000)
        }
    }

    private func refresh() async {
        refreshing = true
        do {
            async let g = api.fetchGeneral()
            async let h = api.fetchHealth()
            async let c = api.fetchClients()
            general = try await g
            health = try await h
            clients = try await c
            lastUpdate = Date()
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
        refreshing = false
    }
}
