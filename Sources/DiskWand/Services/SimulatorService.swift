import Foundation

struct SimulatorDevice: Equatable {
    let udid: String
    let name: String
    /// Es. "iOS 18.2", ricavato dall'identificatore del runtime.
    let runtime: String
    let isShutdown: Bool
    /// Falso se il runtime non è più installato: il simulatore non si può avviare.
    let isAvailable: Bool
}

/// Elenca ed elimina i simulatori con `simctl`, l'unico modo supportato: cancellare a
/// mano le cartelle in `CoreSimulator/Devices` lascerebbe l'elenco di Xcode incoerente.
enum SimulatorService {
    /// `nil` se `simctl` non c'è (serve Xcode completo: le Command Line Tools non bastano).
    static func list() async -> [SimulatorDevice]? {
        // Senza strumenti di sviluppo `xcrun` aprirebbe la finestra che propone di
        // installarli; `xcode-select -p` invece si limita a uscire con un errore.
        guard await ProcessRunner.successfulOutput("/usr/bin/xcode-select", ["-p"], timeout: 10) != nil,
              let output = await ProcessRunner.successfulOutput("/usr/bin/xcrun", ["simctl", "list", "devices", "-j"], timeout: 60)
        else { return nil }
        return parse(Data(output.utf8))
    }

    static func delete(udid: String) async -> Bool {
        // Solo UDID: `simctl delete` accetta anche "all" e "unavailable".
        guard UUID(uuidString: udid) != nil else { return false }
        return await ProcessRunner.successfulOutput("/usr/bin/xcrun", ["simctl", "delete", udid], timeout: nil, cancellable: false) != nil
    }

    static func parse(_ json: Data) -> [SimulatorDevice]? {
        struct Listing: Decodable {
            struct Device: Decodable {
                let udid: String
                let name: String
                let state: String
                let isAvailable: Bool?
            }
            let devices: [String: [Device]]
        }
        guard let listing = try? JSONDecoder().decode(Listing.self, from: json) else { return nil }
        return listing.devices.flatMap { runtime, devices in
            devices.filter { UUID(uuidString: $0.udid) != nil }.map {
                SimulatorDevice(
                    udid: $0.udid,
                    name: $0.name,
                    runtime: runtimeName(runtime),
                    isShutdown: $0.state == "Shutdown",
                    isAvailable: $0.isAvailable ?? true
                )
            }
        }
    }

    /// "com.apple.CoreSimulator.SimRuntime.iOS-18-2" diventa "iOS 18.2".
    static func runtimeName(_ identifier: String) -> String {
        let last = identifier.split(separator: ".").last.map(String.init) ?? identifier
        let parts = last.split(separator: "-")
        guard parts.count > 1 else { return last }
        return "\(parts[0]) \(parts.dropFirst().joined(separator: "."))"
    }
}
