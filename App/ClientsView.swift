import SwiftUI

struct ClientsView: View {
    @StateObject private var api = FerroAPI.shared

    @State private var data: ClientList?
    @State private var query = ""
    @State private var errorText: String?

    private var items: [ClientItem] {
        let all = data?.clients ?? []
        let key = nb(query)
        let filtered: [ClientItem]
        if let key = key {
            filtered = all.filter {
                $0.name.localizedCaseInsensitiveContains(key)
                    || ($0.ip ?? "").contains(key)
                    || $0.mac.localizedCaseInsensitiveContains(key)
            }
        } else {
            filtered = all
        }
        return filtered.sorted { a, b in
            if (a.online ?? false) != (b.online ?? false) { return a.online ?? false }
            return a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Background()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        summaryRow
                        searchField
                        if let errorText = errorText {
                            Text(errorText).font(.caption).foregroundStyle(.orange)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        ForEach(items) { c in clientRow(c) }
                        if items.isEmpty && errorText == nil {
                            Text("没有终端").font(.caption).foregroundStyle(.secondary).padding(.top, 40)
                        }
                    }
                    .padding(16)
                }
                .refreshable { await load() }
            }
            .navigationTitle("终端")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task { await load() }
    }

    private var summaryRow: some View {
        HStack(spacing: 8) {
            chip("在线 \(data?.counts?.online ?? 0)", .green)
            chip("无线 \(data?.counts?.wireless ?? 0)", .cyan)
            chip("有线 \(data?.counts?.wired ?? 0)", .blue)
            Spacer(minLength: 0)
        }
    }

    private func chip(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.12)))
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.caption).foregroundStyle(.secondary)
            TextField("搜主机名 / IP / MAC", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func clientRow(_ c: ClientItem) -> some View {
        Card {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(((c.online ?? false) ? Color.cyan : Color.gray).opacity(0.14))
                        .frame(width: 38, height: 38)
                    Image(systemName: (c.kind ?? "wired") == "wireless" ? "wifi" : "cable.connector")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle((c.online ?? false) ? Color.cyan : Color.gray)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(c.name)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text(c.ip ?? "—")
                        Text("·")
                        Text(c.mac)
                    }
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 3) {
                        Image(systemName: "arrow.down").font(.system(size: 8, weight: .bold))
                        Text(formatBps(c.rx_bit_s ?? 0).0)
                        Image(systemName: "arrow.up").font(.system(size: 8, weight: .bold))
                        Text(formatBps(c.tx_bit_s ?? 0).0)
                    }
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        if let sig = c.signal_dbm { signalBars(sig) }
                        if let port = nb(c.port_label) {
                            Text(port).font(.system(size: 9, weight: .medium)).foregroundStyle(.secondary)
                        }
                        if let std = nb(c.wifi_standard) {
                            Text(std.uppercased())
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(Color.cyan.opacity(0.8))
                        }
                    }
                }
            }
        }
    }

    private func signalBars(_ dbm: Int) -> some View {
        let level = dbm >= -55 ? 4 : (dbm >= -65 ? 3 : (dbm >= -75 ? 2 : 1))
        let color: Color = level >= 3 ? .green : (level == 2 ? .yellow : .red)
        return HStack(alignment: .bottom, spacing: 1.5) {
            ForEach(0..<4, id: \.self) { i in
                RoundedRectangle(cornerRadius: 0.5)
                    .fill(i < level ? color : Color.white.opacity(0.15))
                    .frame(width: 2.5, height: CGFloat(3 + i * 2))
            }
        }
        .frame(height: 10, alignment: .bottom)
    }

    private func load() async {
        do {
            data = try await api.fetchClients()
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }
}
