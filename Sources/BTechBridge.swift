import Foundation
import IOBluetooth

class ChannelDelegate: NSObject, IOBluetoothRFCOMMChannelDelegate {
    var onData: ((String) -> Void)?

    func rfcommChannelData(_ rfcommChannel: IOBluetoothRFCOMMChannel!,
                           data dataPointer: UnsafeMutableRawPointer!,
                           length dataLength: Int) {
        let data = Data(bytes: dataPointer, count: dataLength)
        let str = String(data: data, encoding: .utf8) ?? data.map { String(format: "%02x", $0) }.joined()
        let clean = str.trimmingCharacters(in: .whitespacesAndNewlines)
        print("<< \(clean)")
        onData?(clean)
    }

    func rfcommChannelOpenComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!,
                                    status error: IOReturn) {
        print("RFCOMM channel opened: \(error == kIOReturnSuccess ? "OK" : "error \(error)")")
    }

    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        print("RFCOMM channel closed")
    }
}

func send(_ channel: IOBluetoothRFCOMMChannel, _ cmd: String) {
    let full = cmd + "\r"
    print(">> \(cmd)")
    if let data = full.data(using: .utf8) {
        let _ = data.withUnsafeBytes { ptr in
            channel.writeSync(UnsafeMutableRawPointer(mutating: ptr.baseAddress!),
                            length: UInt16(data.count))
        }
    }
    Thread.sleep(forTimeInterval: 0.5)
}

// MARK: - Main

let address = "38:D2:00:01:8E:18"
guard let device = IOBluetoothDevice(addressString: address) else {
    print("ERROR: device not found")
    exit(1)
}

print("BTECH GMRS-PRO Bridge")
print("======================")
print("Device: \(device.name ?? address)")
print("Paired: \(device.isPaired()), Connected: \(device.isConnected())")

// Register SDP service record from plist
let plistPath = "/Users/rayhe/btech-bluetooth-mac/hfp-hf.plist"
if let dict = NSDictionary(contentsOfFile: plistPath) as? [AnyHashable: Any] {
    if let record = IOBluetoothSDPServiceRecord.publishedServiceRecord(with: dict) {
        print("Published HFP HF SDP record!")
        var chID: UInt8 = 0
        record.getRFCOMMChannelID(&chID)
        print("  RFCOMM channel: \(chID)")
    } else {
        print("WARNING: Failed to publish SDP record")
    }
} else {
    print("WARNING: Could not read plist")
}

// Connect
if !device.isConnected() {
    print("\nConnecting...")
    device.openConnection()
    Thread.sleep(forTimeInterval: 3)
}
print("Connected: \(device.isConnected())")

// Try all RFCOMM channels
let delegate = ChannelDelegate()
var activeChannel: IOBluetoothRFCOMMChannel? = nil

for chID: UInt8 in [1, 2, 3, 4, 5] {
    var ch: IOBluetoothRFCOMMChannel? = nil
    let r = device.openRFCOMMChannelSync(&ch, withChannelID: chID, delegate: delegate)
    if r == kIOReturnSuccess, let c = ch {
        print("RFCOMM ch \(chID) OPEN!")
        activeChannel = c
        break
    }
}

if let ch = activeChannel {
    // HFP handshake
    print("\n--- HFP Handshake ---")
    send(ch, "AT+BRSF=63")
    send(ch, "AT+CIND=?")
    send(ch, "AT+CIND?")
    send(ch, "AT+CMER=3,0,0,1")

    // Try audio
    print("\n--- Audio ---")
    send(ch, "AT+BCC")
    send(ch, "AT+CHUP")

    // Try PTT via vendor commands
    print("\n--- PTT Test ---")
    send(ch, "AT+PTT=1")
    Thread.sleep(forTimeInterval: 2)
    send(ch, "AT+PTT=0")

    // Listen
    print("\n--- Listening 120s (transmit on radio) ---")
    delegate.onData = { str in
        print("[EVENT] \(str)")
    }

    let runLoop = RunLoop.current
    let deadline = Date(timeIntervalSinceNow: 30)
    while Date() < deadline {
        runLoop.run(mode: .default, before: Date(timeIntervalSinceNow: 1))
    }
    ch.close()
} else {
    print("\nCould not open RFCOMM — waiting for incoming connection (120s)...")
    print("Try connecting from the radio's Bluetooth menu to this Mac")

    let runLoop = RunLoop.current
    let deadline = Date(timeIntervalSinceNow: 30)
    while Date() < deadline {
        runLoop.run(mode: .default, before: Date(timeIntervalSinceNow: 1))
    }
}

print("Done")
