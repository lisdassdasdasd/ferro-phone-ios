import Foundation

enum APIError: LocalizedError {
    case badURL
    case http(Int, String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .badURL:
            return "路由器地址无效"
        case .http(let code, let msg):
            if code == 401 { return "密码错误或登录已过期" }
            if code == 0 { return "连不上路由器：\(msg)" }
            let brief = msg.count > 120 ? String(msg.prefix(120)) : msg
            return "HTTP \(code) \(brief)"
        case .decoding(let msg):
            return "数据解析失败：\(msg)"
        }
    }
}

@MainActor
final class FerroAPI: ObservableObject {
    static let shared = FerroAPI()

    private static let baseKey = "ferro.base"
    private static let csrfKey = "ferro.csrf"

    @Published var baseURL: String
    @Published var loggedIn: Bool = false
    @Published var csrfToken: String = ""

    private lazy var session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 8
        cfg.timeoutIntervalForResource = 12
        cfg.httpCookieStorage = HTTPCookieStorage.shared
        cfg.httpCookieAcceptPolicy = .always
        cfg.httpShouldSetCookies = true
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: cfg)
    }()

    private init() {
        baseURL = UserDefaults.standard.string(forKey: FerroAPI.baseKey) ?? "http://10.10.10.1"
        csrfToken = UserDefaults.standard.string(forKey: FerroAPI.csrfKey) ?? ""
    }

    func saveBase(_ raw: String) {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { s = "http://10.10.10.1" }
        let low = s.lowercased()
        if !low.hasPrefix("http://") && !low.hasPrefix("https://") { s = "http://" + s }
        while s.hasSuffix("/") { s.removeLast() }
        baseURL = s
        UserDefaults.standard.set(s, forKey: FerroAPI.baseKey)
    }

    private func url(_ path: String) throws -> URL {
        guard let u = URL(string: baseURL + path) else { throw APIError.badURL }
        return u
    }

    @discardableResult
    func raw(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> (Data, Int) {
        var req = URLRequest(url: try url(path))
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body = body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        if method != "GET", !csrfToken.isEmpty {
            req.setValue(csrfToken, forHTTPHeaderField: "X-Ferro-CSRF")
        }
        do {
            let (data, resp) = try await session.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if code == 401, path != "/api/auth/login" { loggedIn = false }
            return (data, code)
        } catch {
            throw APIError.http(0, error.localizedDescription)
        }
    }

    func get<T: Decodable>(_ path: String, as type: T.Type) async throws -> T {
        let (data, code) = try await raw(path)
        guard (200..<300).contains(code) else {
            throw APIError.http(code, String(data: data.prefix(200), encoding: .utf8) ?? "")
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decoding("\(error)")
        }
    }

    func status() async throws -> AuthStatus { try await get("/api/auth/status", as: AuthStatus.self) }

    @discardableResult
    func login(password: String) async throws -> LoginResult {
        let (data, code) = try await raw("/api/auth/login", method: "POST",
                                        body: ["username": "root", "password": password])
        guard (200..<300).contains(code) else {
            throw APIError.http(code, code == 401 ? "密码错误" : "登录失败")
        }
        let res = try JSONDecoder().decode(LoginResult.self, from: data)
        csrfToken = res.csrf_token ?? ""
        UserDefaults.standard.set(csrfToken, forKey: FerroAPI.csrfKey)
        loggedIn = res.authenticated
        return res
    }

    func probeSession() async {
        if let st = try? await status() { loggedIn = (st.authenticated ?? false) }
    }

    func logout() async {
        _ = try? await raw("/api/auth/logout", method: "POST", body: [:])
        csrfToken = ""
        UserDefaults.standard.removeObject(forKey: FerroAPI.csrfKey)
        loggedIn = false
        let storage = HTTPCookieStorage.shared
        for cookie in storage.cookies ?? [] where cookie.name == "ferro_session" {
            storage.deleteCookie(cookie)
        }
    }

    func reboot() async throws {
        let (data, code) = try await raw("/api/system/reboot", method: "POST", body: [:])
        guard (200..<300).contains(code) else {
            throw APIError.http(code, String(data: data.prefix(200), encoding: .utf8) ?? "")
        }
    }

    func fetchHealth() async throws -> Health { try await get("/api/healthz", as: Health.self) }
    func fetchGeneral() async throws -> General { try await get("/api/system/general", as: General.self) }
    func fetchClients() async throws -> ClientList { try await get("/api/clients/list", as: ClientList.self) }
    func fetchSSIDs() async throws -> SSIDList { try await get("/api/wireless/ssids", as: SSIDList.self) }
    func fetchRadios() async throws -> RadioList { try await get("/api/wireless/radios", as: RadioList.self) }
    func fetchServices() async throws -> ServiceList { try await get("/api/system/services", as: ServiceList.self) }
}
