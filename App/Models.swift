import Foundation

struct AuthStatus: Decodable {
    let require_auth: Bool?
    let password_empty: Bool?
    let authenticated: Bool?
    let username: String?
}

struct LoginResult: Decodable {
    let authenticated: Bool
    let username: String?
    let csrf_token: String?
    let expires_at_sec: Int?
    let password_empty: Bool?
}

struct Health: Decodable {
    let status: String?
    let ok: Bool?
    let uptime_ms: Int?
    let board_id: String?
    let compatible: String?
    let control_plane_ready: Bool?
}

struct General: Decodable {
    let hostname: String?
    let uptime_sec: Int?
    let loadavg: String?
    let mem_total_kib: Int?
    let mem_available_kib: Int?
    let mem_physical_kib: Int?
    let cpu_cur_mhz: Int?
    let cpu_opp_max_mhz: Int?
    let board_id: String?
    let zonename: String?
}

struct ClientCounts: Decodable {
    let total: Int?
    let online: Int?
    let wired: Int?
    let wireless: Int?
    let blocked: Int?
}

struct ClientItem: Decodable, Identifiable {
    let mac: String
    let ip: String?
    let hostname: String?
    let nickname: String?
    let kind: String?
    let online: Bool?
    let signal_dbm: Int?
    let rx_bit_s: Double?
    let tx_bit_s: Double?
    let port_label: String?
    let wifi_standard: String?
    let band: String?
    let via_mesh: Bool?
    let interface: String?

    var id: String { mac }

    var name: String {
        if let n = nb(nickname) { return n }
        if let h = nb(hostname) { return h }
        if let i = nb(ip) { return i }
        return mac
    }
}

struct ClientList: Decodable {
    let counts: ClientCounts?
    let clients: [ClientItem]?
}

struct SSIDItem: Decodable, Identifiable {
    let name: String
    let ssid: String?
    let device: String?
    let ifname: String?
    let mode: String?
    let encryption: String?
    let has_key: Bool?
    let hidden: Bool?
    let disabled: Bool?
    let ap_enabled: Bool?
    let ready_state: String?
    let is_primary: Bool?

    var id: String { name }

    var bandLabel: String {
        switch device ?? "" {
        case "radio0": return "2.4G"
        case "radio1": return "5G"
        case "radio2": return "6G"
        default: return device ?? "射频"
        }
    }
}

struct SSIDList: Decodable {
    let ssids: [SSIDItem]?
}

struct RadioInfo: Decodable {
    let name: String?
    let band: String?
    let channel: Int?
    let channel_width: Int?
    let htmode: String?
    let txpower: Int?
    let up: Bool?
    let disabled: Bool?
}

struct RadioList: Decodable {
    let radios: [RadioInfo]?
}

struct ServiceItem: Decodable, Identifiable {
    let name: String
    let enabled: Bool?
    let running: Bool?
    let rss_kb: Int?
    let protected_core: Bool?

    var id: String { name }
}

struct ServiceList: Decodable {
    let services: [ServiceItem]?
}
