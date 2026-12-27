import SwiftUI

struct Background: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.04, green: 0.05, blue: 0.09),
                Color(red: 0.06, green: 0.09, blue: 0.16),
                Color(red: 0.02, green: 0.03, blue: 0.06)
            ],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        .overlay(
            RadialGradient(
                colors: [Color.cyan.opacity(0.16), .clear],
                center: .topTrailing, startRadius: 8, endRadius: 420
            ).ignoresSafeArea()
        )
    }
}

struct Card<Content: View>: View {
    private let cardTitle: String?
    private let content: Content

    init(_ cardTitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.cardTitle = cardTitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let t = cardTitle {
                Text(t).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

struct MetricCard: View {
    let label: String
    let value: String
    let unit: String?
    let icon: String
    let tint: Color

    init(_ label: String, value: String, unit: String? = nil, icon: String, tint: Color = .cyan) {
        self.label = label
        self.value = value
        self.unit = unit
        self.icon = icon
        self.tint = tint
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.caption2.weight(.bold)).foregroundStyle(tint)
                Text(label).font(.caption2).foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                if let unit = unit {
                    Text(unit).font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(tint.opacity(0.18), lineWidth: 1)
        )
    }
}

/// 去掉首尾空白；空串 / 纯空白：nil
func nb(_ s: String?) -> String? {
    guard let t = s?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
    return t
}

func formatBps(_ v: Double) -> (String, String) {
    if v >= 1_000_000 { return (String(format: "%.1f", v / 1_000_000), "Mbps") }
    if v >= 1_000 { return (String(format: "%.0f", v / 1_000), "Kbps") }
    return (String(format: "%.0f", v), "bps")
}

func formatUptime(_ sec: Int) -> String {
    let d = sec / 86400
    let h = (sec % 86400) / 3600
    let m = (sec % 3600) / 60
    if d > 0 { return "\(d)天\(h)小时" }
    if h > 0 { return "\(h)小时\(m)分" }
    return "\(m)分钟"
}
