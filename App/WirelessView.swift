import SwiftUI

struct WirelessView: View {
    @StateObject private var api = FerroAPI.shared

    @State private var ssids: [SSIDItem] = []
    @State private var radios: [RadioInfo] = []
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Background()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        if let errorText = errorText {
                            Text(errorText).font(.caption).foregroundStyle(.orange)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        if !radios.isEmpty { radioCard }
                        ForEach(ssids) { s in ssidCard(s) }
                        Text("当前仅展示。修改 SSID / 密码请在网页后台的「无线」页操作。")
                            .font(.caption2).foregroundStyle(.secondary).padding(.top, 6)
                    }
                    .padding(16)
                }
                .refreshable { await load() }
            }
            .navigationTitle("Wi-Fi")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task { await load() }
    }

    private var radioCard: some View {
        Card("射频") {
            VStack(spacing: 8) {
                ForEach(radios.indices, id: \.self) { i in
                    HStack {
                        Text(nb(radios[i].name) ?? "—")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                        Spacer()
                        Text(radioDetail(radios[i]))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func ssidCard(_ s: SSIDItem) -> some View {
        let on = (s.ap_enabled ?? false) && !(s.disabled ?? false)
        let band = s.bandLabel
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill((on ? Color.cyan : Color.gray).opacity(0.14))
                            .frame(width: 34, height: 34)
                        Image(systemName: "wifi")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(on ? Color.cyan : Color.gray)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(nb(s.ssid) ?? "（未命名）")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                        Text("\(band) · \(nb(s.ifname) ?? nb(s.device) ?? "") · \(nb(s.mode) ?? "ap")")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Text(on ? "已开" : "已关")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(on ? Color.green : Color.secondary)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill((on ? Color.green : Color.gray).opacity(0.12)))
                }
                HStack(spacing: 6) {
                    tag(encryptionLabel(s.encryption))
                    if s.hidden ?? false { tag("隐藏") }
                    if s.has_key ?? false { tag("加密") }
                    if s.is_primary ?? false { tag("主 SSID") }
                    if let st = nb(s.ready_state), st != "AP-ENABLED" { tag(st) }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func tag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(Capsule().fill(Color.white.opacity(0.07)))
    }

    private func encryptionLabel(_ raw: String?) -> String {
        switch (raw ?? "").lowercased() {
        case "sae-mixed": return "WPA2/WPA3"
        case "sae": return "WPA3"
        case "psk2", "psk-mixed": return "WPA2"
        case "none", "": return "开放"
        default: return raw ?? "—"
        }
    }

    private func radioDetail(_ r: RadioInfo) -> String {
        var parts: [String] = []
        if let band = nb(r.band) { parts.append(band) }
        if let ch = r.channel { parts.append("ch\(ch)") }
        if let w = r.channel_width { parts.append("\(w) MHz") }
        if let mode = nb(r.htmode) { parts.append(mode.uppercased()) }
        return parts.joined(separator: " · ")
    }

    private func load() async {
        do {
            async let s = api.fetchSSIDs()
            async let r = api.fetchRadios()
            ssids = (try await s).ssids ?? []
            radios = (try? await r)?.radios ?? []
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }
}
