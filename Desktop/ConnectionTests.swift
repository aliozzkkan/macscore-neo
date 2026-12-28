import CoreWLAN
import SwiftUI

struct ConnectionReading {
    var label: String
    var usbIDs: Set<UInt64>?

    private static func tree(_ arguments: [String]) -> Any? {
        guard let data = Scanner.execute("/usr/sbin/ioreg", arguments, 2) else { return nil }
        return try? PropertyListSerialization.propertyList(from: data, format: nil)
    }

    static func read(_ step: PhysicalStep) -> ConnectionReading {
        typealias Object = [String: Any]
        switch step {
        case .usb:
            guard let root = tree(["-p", "IOUSB", "-a"]) as? Object else { break }
            func ids(_ node: Object) -> Set<UInt64> {
                var entries = Set<UInt64>()
                for child in node["IORegistryEntryChildren"] as? [Object] ?? [] {
                    if let id = child["IORegistryEntryID"] as? UInt64 { entries.insert(id) }
                    entries.formUnion(ids(child))
                }
                return entries
            }
            return Self(label: L("Bir USB aygıtı takın. Her bağlantı noktasını ayrı deneyin."), usbIDs: ids(root))
        case .charge:
            guard let battery = (tree(["-arc", "AppleSmartBattery"]) as? [Object])?.first,
                let connected = battery["ExternalConnected"] as? Bool
            else { break }
            let watts = (battery["AdapterDetails"] as? Object)?["Watts"] as? Int
            let state = battery["IsCharging"] as? Bool == true ? L("Şarj oluyor") : L("Adaptör bağlı · Şarj beklemede")
            return Self(
                label: connected
                    ? state + (watts.map { " · \($0) W" } ?? "") : L("Pil kullanılıyor · Adaptörü bağlayın."))
        case .wifi:
            guard let wifi = CWWiFiClient.shared().interface() else { break }
            guard wifi.powerOn() else { return Self(label: L("Wi-Fi kapalı.")) }
            let dbm = wifi.rssiValue()
            return Self(
                label: (-120 ... -1).contains(dbm)
                    ? L("Wi-Fi bağlı · Sinyal {0} dBm", dbm) : L("Wi-Fi açık · Bağlantı veya sinyal doğrulanamadı."))
        case .bluetooth:
            guard
                let data = Scanner.execute(
                    "/usr/sbin/system_profiler", ["-json", "-timeout", "4", "SPBluetoothDataType"], 6),
                let top = try? JSONSerialization.jsonObject(with: data) as? Object,
                let status = (top["SPBluetoothDataType"] as? [Object])?.first,
                let controller = status["controller_properties"] as? Object
            else { break }
            let count = (status["device_connected"] as? [Object])?.count ?? 0
            switch controller["controller_state"] as? String {
            case "attrib_on":
                return Self(
                    label: count > 0
                        ? L("Bluetooth açık · {0} bağlantı algılandı", count)
                        : L("Bluetooth açık · Bağlı aygıt görülmedi."))
            case "attrib_off": return Self(label: L("Bluetooth kapalı."))
            default: break
            }
        default: break
        }
        return Self(label: L("Bilgi okunamadı. Elle deneyin veya adımı atlayın."))
    }
}

struct ConnectionTest: View {
    let step: PhysicalStep
    @State private var message = L("Kontrol ediliyor…")
    @State private var initial: Set<UInt64>?
    @State private var added = Set<UInt64>()
    @State private var revision = 0
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(message, systemImage: step.icon).roundText(15).foregroundStyle(Art.mint)
            Button(L("Yenile")) { revision += 1 }
        }.padding(16).frame(maxWidth: .infinity, alignment: .leading).glass(16, dark: true)
            .task(id: revision) {
                let selected = step
                while !Task.isCancelled {
                    let reading = await Task.detached(priority: .utility) { ConnectionReading.read(selected) }
                        .value
                    guard !Task.isCancelled else { return }
                    if let ids = reading.usbIDs {
                        if initial == nil { initial = ids }
                        added.formUnion(ids.subtracting(initial ?? []))
                        message =
                            added.isEmpty
                            ? reading.label : L("Yeni USB bağlantısı algılandı · {0} yeni aygıt kaydı", added.count)
                    } else {
                        message = reading.label
                    }
                    if selected == .bluetooth { return }
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                }
            }
    }
}
