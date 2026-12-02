import Cocoa
import FlutterMacOS
import desktop_multi_window
import window_manager
import IOBluetooth
import Speech
import AVFoundation
import CoreAudio
import AudioToolbox

// MARK: - Bluetooth Classic Handler

/// Handler for Bluetooth Classic operations on macOS
/// Uses IOBluetooth framework for RFCOMM (Serial Port Profile) connections
class BluetoothClassicHandler: NSObject, FlutterPlugin, IOBluetoothRFCOMMChannelDelegate {
    deinit {
        for worker in audioConnections.values { worker.shutdown() }
        for connection in connections.values {
            connection.channel.setDelegate(nil)
            connection.channel.close()
        }
    }
    
    private var methodChannel: FlutterMethodChannel?
    private var dataChannel: FlutterEventChannel?
    private var dataSink: FlutterEventSink?

    // Separate event channel/sink for the audio (Generic Audio) RFCOMM channel
    private var audioChannel: FlutterEventChannel?
    fileprivate var audioSink: FlutterEventSink?
    private let audioStreamHandler = AudioEventStreamHandler()
    
    // Active RFCOMM connections for the SPP data channel: deviceAddress -> RFCOMMConnection
    private var connections: [String: RFCOMMConnection] = [:]

    // Standard Serial Port Profile service (0x1101). The control/data RFCOMM
    // channel is resolved from the radio's SDP record by this UUID when
    // available, since the advertised channel number varies by model/firmware.
    private let sppServiceUUID = IOBluetoothSDPUUID(uuid16: 0x1101)
    // Legacy fallback RFCOMM channels tried first when SDP resolution is
    // unavailable: the control channel on these radios has been observed on
    // channel 4 or 1. A wider 1...12 probe (see buildControlChannelPlan) covers
    // radios whose control channel is elsewhere.
    private let controlChannelCandidates: [BluetoothRFCOMMChannelID] = [4, 1]
    // Ordered list of RFCOMM channels to try for the control connect, keyed by
    // device address. Built once per connect() from the SDP-resolved channel
    // plus the fallback candidates and a 1...12 probe.
    private var controlChannelPlan: [String: [BluetoothRFCOMMChannelID]] = [:]
    // Connection retry tuning: each attempt waits this long for the open to
    // complete before being torn down and the next channel in the plan tried.
    // This mirrors the C# client's connection retry, which is far more reliable
    // than a single long attempt.
    private let controlConnectTimeout: TimeInterval = 5.0

    // Audio channels are created, written and closed on their worker's run loop.
    private var audioConnections: [String: AudioRFCOMMWorker] = [:]
    // Some radios alias the audio service to their existing control endpoint.
    // Keep that channel on the main run loop for legacy streaming only.
    private var sharedAudioConnections: [String: RFCOMMConnection] = [:]

    // Timestamp of the most recent audio-channel open/close per device address.
    // Opening OR closing the audio RFCOMM channel can trigger a spurious
    // rfcommChannelClosed on the still-alive DATA channel; this lets the data
    // close handler verify (rather than immediately report) a disconnect for a
    // short window around any audio-channel change.
    private var lastAudioActivity: [String: Date] = [:]

    // Whether audio frames should currently be forwarded to Dart for each device.
    // On macOS, CLOSING the audio RFCOMM channel also tears down the control/data
    // RFCOMM channel (both channels to the device share link state). To let the
    // user enable/disable audio repeatedly WITHOUT dropping the control channel,
    // we keep the audio channel OPEN once connected and simply gate delivery with
    // this flag: disabling audio sets it false (channel stays open, frames are
    // dropped natively); enabling sets it true again. The channel is only really
    // closed on a full radio disconnect.
    private var audioForwardingEnabled: [String: Bool] = [:]
    
    // Vendor "BS AOC" service that carries the SBC audio stream on these radios.
    // Custom 128-bit UUID 39144315-32FA-40DB-85ED-FBFEBA2D86E6. Audio does NOT
    // come on the advertised Generic Audio service (0x1203); see
    // docs/radio-bluetooth.md.
    fileprivate static let audioVendorUUID = IOBluetoothSDPUUID(data: Data([
        0x39, 0x14, 0x43, 0x15, 0x32, 0xFA, 0x40, 0xDB,
        0x85, 0xED, 0xFB, 0xFE, 0xBA, 0x2D, 0x86, 0xE6
    ]))

    // Canonical lowercase 128-bit string form of `audioVendorUUID`, shared with
    // the Dart side and the other platforms as the radio's unique identifier.
    fileprivate static let radioServiceUuidString = "39144315-32fa-40db-85ed-fbfeba2d86e6"

    static func register(with registrar: FlutterPluginRegistrar) {
        let instance = BluetoothClassicHandler()
        
        // Method channel for commands
        let channel = FlutterMethodChannel(
            name: "com.htcommander/bluetooth_classic",
            binaryMessenger: registrar.messenger
        )
        instance.methodChannel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)
        
        // Event channel for data reception
        let eventChannel = FlutterEventChannel(
            name: "com.htcommander/bluetooth_classic_data",
            binaryMessenger: registrar.messenger
        )
        eventChannel.setStreamHandler(instance)
        instance.dataChannel = eventChannel

        // Event channel for audio (Generic Audio RFCOMM) reception
        let audioEventChannel = FlutterEventChannel(
            name: "com.htcommander/bluetooth_classic_audio",
            binaryMessenger: registrar.messenger
        )
        instance.audioStreamHandler.owner = instance
        audioEventChannel.setStreamHandler(instance.audioStreamHandler)
        instance.audioChannel = audioEventChannel
    }
    
    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "isAvailable":
            result(isBluetoothAvailable())
            
        case "getPairedDevices":
            result(getPairedDevices())
            
        case "findCompatibleDevices":
            result(findCompatibleDevices())
            
        case "connect":
            guard let args = call.arguments as? [String: Any],
                  let address = args["address"] as? String else {
                result(FlutterError(code: "INVALID_ARGS", message: "Missing address", details: nil))
                return
            }
            connect(address: address, result: result)
            
        case "disconnect":
            guard let args = call.arguments as? [String: Any],
                  let address = args["address"] as? String else {
                result(FlutterError(code: "INVALID_ARGS", message: "Missing address", details: nil))
                return
            }
            disconnect(address: address)
            result(true)
            
        case "send":
            guard let args = call.arguments as? [String: Any],
                  let address = args["address"] as? String,
                  let data = args["data"] as? FlutterStandardTypedData else {
                result(FlutterError(code: "INVALID_ARGS", message: "Missing address or data", details: nil))
                return
            }
            let success = send(address: address, data: data.data)
            result(success)

        case "connectAudio":
            guard let args = call.arguments as? [String: Any],
                  let address = args["address"] as? String else {
                result(FlutterError(code: "INVALID_ARGS", message: "Missing address", details: nil))
                return
            }
            connectAudio(address: address, result: result)

        case "disconnectAudio":
            guard let args = call.arguments as? [String: Any],
                  let address = args["address"] as? String else {
                result(FlutterError(code: "INVALID_ARGS", message: "Missing address", details: nil))
                return
            }
            disconnectAudio(address: address)
            result(true)

        case "sendAudio":
            guard let args = call.arguments as? [String: Any],
                  let address = args["address"] as? String,
                  let data = args["data"] as? FlutterStandardTypedData else {
                result(FlutterError(code: "INVALID_ARGS", message: "Missing address or data", details: nil))
                return
            }
            let key = address.uppercased().replacingOccurrences(of: ":", with: "-")
            if let shared = sharedAudioConnections[key] {
                result(sendSharedAudio(shared, data: data.data))
                return
            }
            guard let worker = audioConnections[key] else {
                result(false)
                return
            }
            worker.sendStreaming(data.data, result: result)

        case "sendPreparedAudio":
            guard let args = call.arguments as? [String: Any],
                  let address = args["address"] as? String,
                  let job = PreparedAudioJob(arguments: args, result: result) else {
                result(FlutterError(code: "INVALID_ARGS", message: "Invalid prepared audio job", details: nil))
                return
            }
            let key = address.uppercased().replacingOccurrences(of: ":", with: "-")
            if sharedAudioConnections[key] != nil {
                result(FlutterError(code: "UNSUPPORTED_CONNECTION", message: "Prepared audio requires a separate audio endpoint; streaming remains available", details: nil))
                return
            }
            guard let worker = audioConnections[key] else {
                result(FlutterError(code: "DISCONNECTED", message: "Audio is not connected", details: nil))
                return
            }
            worker.submit(job)

        case "cancelPreparedAudio":
            guard let args = call.arguments as? [String: Any],
                  let address = args["address"] as? String,
                  let jobID = PreparedAudioJob.integer(args["jobId"]), jobID > 0 else {
                result(FlutterError(code: "INVALID_ARGS", message: "Missing address or positive int64 jobId", details: nil))
                return
            }
            let key = address.uppercased().replacingOccurrences(of: ":", with: "-")
            result(audioConnections[key]?.cancel(jobID: jobID) ?? false)
            
        case "getDeviceNames":
            result(getDeviceNames())
            
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    // MARK: - Bluetooth Operations
    
    private func isBluetoothAvailable() -> Bool {
        // Check if Bluetooth is available and powered on
        guard let controller = IOBluetoothHostController.default() else {
            return false
        }
        return controller.powerState == kBluetoothHCIPowerStateON
    }
    
    private func getPairedDevices() -> [[String: Any]] {
        var devices: [[String: Any]] = []
        var seenAddresses: Set<String> = []
        
        guard let pairedDevices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else {
            return devices
        }
        
        for device in pairedDevices {
            guard let name = device.name, let address = device.addressString else {
                continue
            }
            
            let normalizedAddress = address.uppercased().replacingOccurrences(of: "-", with: ":")
            
            // Skip duplicates (same MAC can appear for multiple profiles)
            if seenAddresses.contains(normalizedAddress) {
                continue
            }
            seenAddresses.insert(normalizedAddress)
            
            devices.append([
                "name": name,
                "address": normalizedAddress,
                "isPaired": true,
                "isConnected": device.isConnected(),
                "serviceUuids": radioServiceUuids(for: device)
            ])
        }
        
        return devices
    }
    
    /// Returns the radio's unique service UUID(s) if the device exposes the
    /// vendor "BS AOC" SDP service, otherwise an empty array. Devices are
    /// identified by this stable UUID rather than by their (rebrandable) name.
    private func radioServiceUuids(for device: IOBluetoothDevice) -> [String] {
        if device.getServiceRecord(for: Self.audioVendorUUID) != nil {
            return [Self.radioServiceUuidString]
        }
        return []
    }

    // Known compatible radio device-name keywords. Used as a FALLBACK when the
    // vendor "BS AOC" SDP service record is not present in the OS's cached SDP
    // database for a paired device. macOS does not always keep that vendor
    // record cached (it may never have been queried, or the cache is stale),
    // which otherwise makes an already-paired, fully working radio invisible.
    // See GitHub issue #35.
    private static let targetDeviceNames = [
        "UV-PRO", "UV-50PRO", "GA-5WB", "VR-N75", "VR-N76", "VR-N7500", "VR-N7600", "DB50-B",
        "AP-2", "ZASTONE",
        "WP-C1", "HT-CH1", "QUANSHENG", "VR-N", "SA-888S", "HG-UV98", "UV-98",
        "HAM-AIO", "VR-6600PRO", "TH-UV88", "3B01B", "E1WPR", "PNI-HP98WP"
    ]

    private func nameMatchesKnownRadio(_ name: String) -> Bool {
        return Self.targetDeviceNames.contains { pattern in
            name.localizedCaseInsensitiveContains(pattern)
        }
    }

    private func findCompatibleDevices() -> [[String: Any]] {
        var compatibleDevices: [[String: Any]] = []
        var seenAddresses: Set<String> = []
        
        guard let pairedDevices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else {
            NSLog("[BT-Classic] findCompatibleDevices: IOBluetoothDevice.pairedDevices() returned nil")
            return compatibleDevices
        }

        NSLog("[BT-Classic] findCompatibleDevices: \(pairedDevices.count) paired device(s) reported by OS")
        
        for device in pairedDevices {
            guard let name = device.name, let address = device.addressString else {
                NSLog("[BT-Classic] skipping paired device with missing name/address")
                continue
            }
            
            let normalizedAddress = address.uppercased().replacingOccurrences(of: "-", with: ":")
            
            // Skip duplicates (same MAC can appear for multiple profiles like control + audio)
            if seenAddresses.contains(normalizedAddress) {
                continue
            }
            
            // Identify the radio primarily by its unique vendor SDP service
            // UUID. Fall back to a known product-name match when that SDP record
            // is not cached by the OS, so already-paired radios are not lost
            // (see GitHub issue #35).
            let radioUuids = radioServiceUuids(for: device)
            let nameMatch = nameMatchesKnownRadio(name)

            NSLog("[BT-Classic] paired \"\(name)\" (\(normalizedAddress)) connected=\(device.isConnected()) sdpMatch=\(!radioUuids.isEmpty) nameMatch=\(nameMatch)")

            if !radioUuids.isEmpty || nameMatch {
                seenAddresses.insert(normalizedAddress)
                compatibleDevices.append([
                    "name": name,
                    "address": normalizedAddress,
                    "isPaired": true,
                    "isConnected": device.isConnected(),
                    // Always advertise the canonical radio UUID so the rest of
                    // the app treats this as a compatible radio even when it was
                    // matched by name only (missing SDP record).
                    "serviceUuids": radioUuids.isEmpty ? [Self.radioServiceUuidString] : radioUuids
                ])
            }
        }

        NSLog("[BT-Classic] findCompatibleDevices: \(compatibleDevices.count) compatible radio(s) identified")
        
        return compatibleDevices
    }
    
    private func getDeviceNames() -> [String] {
        var names: [String] = []
        
        guard let pairedDevices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else {
            return names
        }
        
        for device in pairedDevices {
            if let name = device.name, !names.contains(name) {
                names.append(name)
            }
        }
        
        names.sort()
        return names
    }
    
    private func connect(address: String, result: @escaping FlutterResult) {
        // Normalize address format
        let normalizedAddress = address.uppercased().replacingOccurrences(of: ":", with: "-")
        
        
        // Check if already connected
        if let existingConnection = connections[normalizedAddress] {
            if existingConnection.isConnected {
                result(true)
                return
            } else {
                // Clean up stale connection
                existingConnection.channel.close()
                connections.removeValue(forKey: normalizedAddress)
                Thread.sleep(forTimeInterval: 0.3)
            }
        }
        
        // Find the device by address
        guard let device = IOBluetoothDevice(addressString: normalizedAddress) else {
            result(FlutterError(code: "DEVICE_NOT_FOUND", message: "Device not found: \(address)", details: nil))
            return
        }
        
        
        // If device shows as connected but we don't have a connection, close it
        if device.isConnected() {
            device.closeConnection()
            Thread.sleep(forTimeInterval: 0.5)
        }

        // Build the ordered list of RFCOMM channels to try: the SDP-resolved
        // control channel first (when the radio advertises SPP), then the known
        // fallback channels and a wider 1...12 probe. Each channel is attempted
        // in turn with a short per-attempt timeout, which is far more reliable
        // than a single long attempt. See docs/Bluetooth.md.
        let plan = buildControlChannelPlan(for: device)
        controlChannelPlan[normalizedAddress] = plan
        NSLog("[BT-Classic] connect \(normalizedAddress): control channel plan \(plan)")
        attemptControlConnect(device: device, address: normalizedAddress, attempt: 1, result: result)
    }

    /// Build the ordered list of RFCOMM channels to try for the control (SPP)
    /// connection. Prefers the channel resolved from the radio's SDP record via
    /// the SPP UUID (0x1101), then the known fallback channels, then a 1...12
    /// probe. Duplicates and channel 0 are removed while preserving order.
    private func buildControlChannelPlan(for device: IOBluetoothDevice) -> [BluetoothRFCOMMChannelID] {
        var ordered: [BluetoothRFCOMMChannelID] = []

        // 1. SDP-resolved SPP channel. Try the cached records first; only issue
        //    an SDP query if the SPP service is not already known, since a query
        //    adds latency. Nothing is open yet, so the query is safe here.
        var sdpChannel = rfcommChannel(on: device, for: sppServiceUUID)
        if sdpChannel == 0 {
            _ = device.performSDPQuery(nil)
            sdpChannel = rfcommChannel(on: device, for: sppServiceUUID)
        }
        if sdpChannel != 0 {
            ordered.append(sdpChannel)
        }

        // 2. Known fallback channels first, then a wider probe.
        ordered.append(contentsOf: controlChannelCandidates)
        ordered.append(contentsOf: (1...12).map { BluetoothRFCOMMChannelID($0) })

        // Dedup preserving order, drop channel 0.
        var seen = Set<BluetoothRFCOMMChannelID>()
        return ordered.filter { $0 != 0 && seen.insert($0).inserted }
    }

    /// Open the control RFCOMM channel for a single attempt, using the next
    /// channel from the device's control-channel plan. If the open does not
    /// complete within `controlConnectTimeout`, or fails, the attempt is torn
    /// down and the next channel in the plan is tried.
    private func attemptControlConnect(device: IOBluetoothDevice, address: String, attempt: Int, result: @escaping FlutterResult) {
        let plan = controlChannelPlan[address] ?? controlChannelCandidates
        let controlChannelID = plan[(attempt - 1) % plan.count]

        var rfcommChannel: IOBluetoothRFCOMMChannel?
        let openResult = device.openRFCOMMChannelAsync(&rfcommChannel, withChannelID: controlChannelID, delegate: self)
        NSLog("[BT-Classic] connect \(address): attempt \(attempt)/\(plan.count) ch=\(controlChannelID) openAsync=\(openResult)")

        if openResult != kIOReturnSuccess || rfcommChannel == nil {
            device.closeConnection()
            retryOrFailControlConnect(device: device, address: address, attempt: attempt, result: result)
            return
        }

        let channel = rfcommChannel!
        channel.setDelegate(self)

        let connection = RFCOMMConnection(device: device, channel: channel, address: address)
        connection.connectResult = result
        connection.connectAttempt = attempt
        connections[address] = connection

        // Per-attempt timeout: if the open has not completed, tear it down and
        // retry (or fail after the final attempt). The attempt check ensures a
        // stale timeout cannot tear down a newer attempt's connection.
        DispatchQueue.main.asyncAfter(deadline: .now() + controlConnectTimeout) { [weak self] in
            guard let self = self else { return }
            guard let conn = self.connections[address],
                  !conn.isConnected,
                  conn.connectAttempt == attempt else { return }
            NSLog("[BT-Classic] connect \(address): attempt \(attempt) ch=\(controlChannelID) timed out after \(self.controlConnectTimeout)s")
            conn.channel.setDelegate(nil)
            conn.channel.close()
            self.connections.removeValue(forKey: address)
            self.retryOrFailControlConnect(device: device, address: address, attempt: attempt, result: result)
        }
    }

    /// Schedule the next control-connect attempt (the next channel in the plan),
    /// or report failure once every channel in the plan has been tried.
    private func retryOrFailControlConnect(device: IOBluetoothDevice, address: String, attempt: Int, result: @escaping FlutterResult) {
        let planCount = controlChannelPlan[address]?.count ?? controlChannelCandidates.count
        if attempt >= planCount {
            NSLog("[BT-Classic] connect \(address): failed after \(planCount) attempt(s)")
            controlChannelPlan.removeValue(forKey: address)
            result(FlutterError(
                code: "CONNECTION_FAILED",
                message: "Failed to connect after \(planCount) attempts",
                details: nil
            ))
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.attemptControlConnect(device: device, address: address, attempt: attempt + 1, result: result)
        }
    }
    
    private func disconnect(address: String) {
        let normalizedAddress = address.uppercased().replacingOccurrences(of: ":", with: "-")

        // Full radio disconnect: tear down BOTH the data and audio RFCOMM
        // channels. The audio owner detaches its delegate and closes on its own
        // run loop; removing it here also drops any already-queued main events.
        audioForwardingEnabled.removeValue(forKey: normalizedAddress)
        lastAudioActivity.removeValue(forKey: normalizedAddress)
        controlChannelPlan.removeValue(forKey: normalizedAddress)

        let audioConnection = audioConnections.removeValue(forKey: normalizedAddress)
        sharedAudioConnections.removeValue(forKey: normalizedAddress)
        let dataConnection = connections.removeValue(forKey: normalizedAddress)

        audioConnection?.shutdown()

        if let dataChannel = dataConnection?.channel {
            dataChannel.setDelegate(nil)
            dataChannel.close()
        }
    }

    // MARK: - Audio (BS AOC vendor RFCOMM) Operations

    /// Resolve the RFCOMM channel number advertised by a service UUID on a device.
    /// Returns 0 if the device does not advertise that service (or it has no
    /// RFCOMM channel). Uses the cached SDP records — call performSDPQuery first
    /// if the records may be stale.
    private func rfcommChannel(on device: IOBluetoothDevice, for uuid: IOBluetoothSDPUUID?) -> BluetoothRFCOMMChannelID {
        guard let uuid = uuid, let record = device.getServiceRecord(for: uuid) else { return 0 }
        var ch: BluetoothRFCOMMChannelID = 0
        return record.getRFCOMMChannelID(&ch) == kIOReturnSuccess ? ch : 0
    }

    /// Connect to the audio RFCOMM channel of a device. Audio is carried by the
    /// vendor "BS AOC" service (128-bit UUID 39144315-32FA-40DB-85ED-FBFEBA2D86E6),
    /// resolved by UUID since channel numbers are unstable. This is a second,
    /// independent RFCOMM channel alongside the SPP/control channel.
    private func connectAudio(address: String, result: @escaping FlutterResult) {
        let normalizedAddress = address.uppercased().replacingOccurrences(of: ":", with: "-")

        if let shared = sharedAudioConnections[normalizedAddress],
           connections[normalizedAddress] === shared, shared.isConnected {
            audioForwardingEnabled[normalizedAddress] = true
            lastAudioActivity[normalizedAddress] = Date()
            result(true)
            return
        }
        sharedAudioConnections.removeValue(forKey: normalizedAddress)

        // Check if already connected to the audio channel
        if let existingConnection = audioConnections[normalizedAddress] {
            if existingConnection.isConnected {
                // The audio channel is kept open across enable/disable cycles to
                // avoid tearing down the control channel (see audioForwardingEnabled).
                // Re-enabling simply resumes forwarding on the already-open channel.
                audioForwardingEnabled[normalizedAddress] = true
                lastAudioActivity[normalizedAddress] = Date()
                result(true)
                return
            } else {
                // Do not race a second open against a channel whose owner is
                // still opening/closing it: IOBluetooth can reuse that object.
                result(FlutterError(code: "BUSY", message: "Audio connection is opening or closing", details: nil))
                return
            }
        }

        // Reuse the IOBluetoothDevice from the existing data connection if we
        // have one. Creating a brand-new IOBluetoothDevice(addressString:) and
        // running an SDP query can make IOBluetooth renegotiate the baseband/ACL
        // link, which tears down the already-open data RFCOMM channel (the radio
        // then shows as disconnected). Opening the audio channel on the SAME
        // device object adds a second RFCOMM channel without disturbing the data
        // channel.
        let device: IOBluetoothDevice
        if let dataDevice = connections[normalizedAddress]?.device {
            device = dataDevice
        } else if let freshDevice = IOBluetoothDevice(addressString: normalizedAddress) {
            device = freshDevice
        } else {
            result(FlutterError(code: "DEVICE_NOT_FOUND", message: "Device not found: \(address)", details: nil))
            return
        }

        // Audio is carried by the vendor "BS AOC" RFCOMM service, identified by
        // the custom 128-bit UUID 39144315-32FA-40DB-85ED-FBFEBA2D86E6 — NOT by
        // the advertised Generic Audio service (0x1203). On these radios 0x1203
        // resolves to a control endpoint (it answers GAIA traffic) and carries
        // no audio; the SBC audio stream only appears on the BS AOC channel.
        // See docs/radio-bluetooth.md for the hardware-verified details.
        //
        // RFCOMM channel numbers are unstable across SDP queries, so always
        // resolve the channel from the service record by UUID, never a hardcoded
        // number.
        let audioUUID = BluetoothClassicHandler.audioVendorUUID
        // Generic Audio (0x1203) is kept only as a fallback for radio models that
        // do not advertise the BS AOC vendor service.
        let fallbackAudioUUID = IOBluetoothSDPUUID(uuid16: 0x1203)
        var audioChannelID: BluetoothRFCOMMChannelID = 0

        // Try the cached service records first; only fall back to an SDP query if
        // the audio service record is not already known. Running an SDP query
        // while the data channel is open can drop that channel, so we avoid it
        // whenever possible.
        audioChannelID = rfcommChannel(on: device, for: audioUUID)

        if audioChannelID == 0 {
            _ = device.performSDPQuery(nil)
            audioChannelID = rfcommChannel(on: device, for: audioUUID)
        }

        // Fall back to the Generic Audio (0x1203) service for non-BS-AOC radios.
        if audioChannelID == 0 {
            audioChannelID = rfcommChannel(on: device, for: fallbackAudioUUID)
        }

        if audioChannelID == 0 {
            result(FlutterError(code: "AUDIO_NOT_FOUND", message: "No audio RFCOMM channel found", details: nil))
            return
        }

        // Never steal the control channel's delegate or move an existing
        // channel's run-loop sources to a different thread.
        if let shared = connections[normalizedAddress], shared.channel.getID() == audioChannelID {
            guard shared.isConnected else {
                result(FlutterError(code: "BUSY", message: "Control endpoint is still connecting", details: nil))
                return
            }
            sharedAudioConnections[normalizedAddress] = shared
            audioForwardingEnabled[normalizedAddress] = true
            lastAudioActivity[normalizedAddress] = Date()
            result(true)
            audioSink?(["event": "connected", "address": normalizedAddress.replacingOccurrences(of: "-", with: ":")])
            return
        }
        let worker = AudioRFCOMMWorker(device: device, channelID: audioChannelID, result: result)
        worker.onEvent = { [weak self, weak worker] event, data in
            guard let self = self, let worker = worker,
                  self.audioConnections[normalizedAddress] === worker else { return }
            if event == "connected" {
                self.audioForwardingEnabled[normalizedAddress] = true
            } else if event == "disconnected" || event == "failed" {
                self.audioConnections.removeValue(forKey: normalizedAddress)
                if event == "failed" { return }
            } else if self.audioForwardingEnabled[normalizedAddress] != true {
                return
            }
            self.lastAudioActivity[normalizedAddress] = Date()
            var payload: [String: Any] = [
                "event": event,
                "address": normalizedAddress.replacingOccurrences(of: "-", with: ":")
            ]
            if let data = data { payload["data"] = FlutterStandardTypedData(bytes: data) }
            self.audioSink?(payload)
        }
        audioConnections[normalizedAddress] = worker
        audioForwardingEnabled[normalizedAddress] = true
        lastAudioActivity[normalizedAddress] = Date()
        worker.start()
    }

    /// "Disable audio" from the user's perspective. IMPORTANT: this does NOT
    /// close the audio RFCOMM channel. On macOS, closing the audio channel also
    /// tears down the control/data RFCOMM channel (both channels to the device
    /// share link state), which would disconnect the radio. Instead we keep the
    /// audio channel OPEN and simply stop forwarding audio frames to Dart. The
    /// channel is only closed on a full radio disconnect (disconnect(address:)).
    private func disconnectAudio(address: String) {
        let normalizedAddress = address.uppercased().replacingOccurrences(of: ":", with: "-")
        lastAudioActivity[normalizedAddress] = Date()
        audioForwardingEnabled[normalizedAddress] = false
        audioConnections[normalizedAddress]?.cancelCurrent()
    }

    private func sendSharedAudio(_ connection: RFCOMMConnection, data: Data) -> Bool {
        guard connections[connection.address] === connection, connection.isConnected,
              !connection.sharedAudioWriting, !data.isEmpty, data.count <= 16 * 1024 * 1024 else { return false }
        let mtu = min(Int(connection.channel.getMTU()), Int(UInt16.max))
        guard mtu > 0 else { return false }
        connection.sharedAudioWriting = true
        defer { connection.sharedAudioWriting = false }
        var owned = data
        // This legacy-only endpoint is owned by the main run loop. Synchronous
        // writes preserve buffer lifetime without moving its delegate/sources;
        // prepared jobs reject this endpoint rather than blocking main for a job.
        return owned.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) in
            guard let base = buffer.baseAddress else { return false }
            var offset = 0
            while offset < buffer.count {
                guard connections[connection.address] === connection, connection.isConnected else { return false }
                let count = min(mtu, buffer.count - offset)
                guard connection.channel.writeSync(base.advanced(by: offset), length: UInt16(count)) == kIOReturnSuccess else { return false }
                offset += count
            }
            return true
        }
    }

    private func send(address: String, data: Data) -> Bool {
        guard !data.isEmpty, data.count <= Int(UInt16.max) else { return false }
        let normalizedAddress = address.uppercased().replacingOccurrences(of: ":", with: "-")
        
        guard let connection = connections[normalizedAddress], !connection.sharedAudioWriting else {
            return false
        }
        
        var mutableData = data
        let result = mutableData.withUnsafeMutableBytes { (ptr: UnsafeMutableRawBufferPointer) -> IOReturn in
            guard let baseAddress = ptr.baseAddress else { return kIOReturnError }
            return connection.channel.writeAsync(baseAddress, length: UInt16(data.count), refcon: nil)
        }
        
        return result == kIOReturnSuccess
    }
    
    // MARK: - IOBluetoothRFCOMMChannelDelegate

    /// Audio delegates belong exclusively to AudioRFCOMMWorker.
    private func routeFor(channel: IOBluetoothRFCOMMChannel) -> (connection: RFCOMMConnection, sink: FlutterEventSink?)? {
        for (_, conn) in connections where conn.channel === channel {
            return (conn, dataSink)
        }
        return nil
    }
    
    func rfcommChannelOpenComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!, status error: IOReturn) {
        guard let channel = rfcommChannel,
              let device = channel.getDevice(),
              let address = device.addressString?.uppercased().replacingOccurrences(of: ":", with: "-") else {
            return
        }

        guard let route = routeFor(channel: channel) else {
            return
        }


        let connection = route.connection
        if error == kIOReturnSuccess {
            connection.isConnected = true
            connection.didNotifyConnected = true
            connection.connectResult?(true)
            connection.connectResult = nil
            NSLog("[BT-Classic] connect \(address): control channel open complete (success)")
            controlChannelPlan.removeValue(forKey: address)

            route.sink?([
                "event": "connected",
                "address": address.replacingOccurrences(of: "-", with: ":")
            ])
        } else {
            NSLog("[BT-Classic] connect \(address): control channel open failed (IOReturn \(error)) on attempt \(connection.connectAttempt)")
            // Explicit open failures use the same retry path as timeouts.
            connections.removeValue(forKey: address)
            let pendingResult = connection.connectResult
            connection.connectResult = nil
            if let pendingResult = pendingResult {
                retryOrFailControlConnect(
                    device: connection.device,
                    address: address,
                    attempt: connection.connectAttempt,
                    result: pendingResult
                )
            }
        }
    }
    
    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        guard let channel = rfcommChannel,
              let device = channel.getDevice(),
              let address = device.addressString?.uppercased().replacingOccurrences(of: ":", with: "-") else {
            return
        }

        guard let route = routeFor(channel: channel) else {
            // The channel is no longer tracked (it was closed as part of a
            // locally-initiated operation that already cleaned up, e.g. an audio
            // connection timeout or an intentional disconnect). There is nothing
            // to report and, crucially, we must NOT fall back to emitting a
            // disconnect on the data channel.
            return
        }

        let connection = route.connection

        // On macOS, opening OR closing the second (audio) RFCOMM channel to a
        // device can trigger a spurious rfcommChannelClosed callback on the
        // already-open DATA channel even though the OS-level link stays alive and
        // data keeps flowing. If an audio channel is present for this device, or
        // one was opened/closed very recently, defer the decision: keep the
        // connection and check shortly afterward whether fresh data has arrived.
        // The radio streams status frames roughly once per second, so continued
        // data means the close was spurious and must NOT be reported as a radio
        // disconnect.
        let audioRecentlyActive: Bool = {
            if audioConnections[address] != nil { return true }
            if sharedAudioConnections[address] != nil { return true }
            if let last = lastAudioActivity[address], Date().timeIntervalSince(last) < 5.0 { return true }
            return false
        }()
        if audioRecentlyActive {
            let closeTime = Date()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                guard let self = self else { return }
                guard let conn = self.connections[address], conn === connection else { return }
                if conn.lastDataReceived > closeTime {
                    return
                }
                self.connections.removeValue(forKey: address)
                self.audioConnections.removeValue(forKey: address)?.shutdown()
                self.removeSharedAudio(address: address)
                self.audioForwardingEnabled.removeValue(forKey: address)
                if conn.didNotifyConnected {
                    self.dataSink?([
                        "event": "disconnected",
                        "address": address.replacingOccurrences(of: "-", with: ":")
                    ])
                }
            }
            return
        }

        connections.removeValue(forKey: address)
        removeSharedAudio(address: address)

        // Only report a disconnect if this channel had previously reported a
        // successful connection. This prevents a failed/timed-out connection
        // attempt from emitting a spurious "disconnected" event.
        if connection.didNotifyConnected {
            route.sink?([
                "event": "disconnected",
                "address": address.replacingOccurrences(of: "-", with: ":")
            ])
        }
    }
    
    func rfcommChannelData(_ rfcommChannel: IOBluetoothRFCOMMChannel!, data dataPointer: UnsafeMutableRawPointer!, length dataLength: Int) {
        guard let channel = rfcommChannel,
              let device = channel.getDevice(),
              let address = device.addressString?.uppercased().replacingOccurrences(of: ":", with: "-"),
              let ptr = dataPointer else {
            return
        }

        guard let route = routeFor(channel: channel) else {
            return
        }

        let data = Data(bytes: ptr, count: dataLength)

        route.connection.lastDataReceived = Date()

        if sharedAudioConnections[address] === route.connection, audioForwardingEnabled[address] == true {
            audioSink?([
                "event": "data",
                "address": address.replacingOccurrences(of: "-", with: ":"),
                "data": FlutterStandardTypedData(bytes: data)
            ])
        }

        if let sink = route.sink {
            sink([
                "event": "data",
                "address": address.replacingOccurrences(of: "-", with: ":"),
                "data": FlutterStandardTypedData(bytes: data)
            ])
        }
    }
    
    func rfcommChannelWriteComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!, refcon: UnsafeMutableRawPointer!, status error: IOReturn) {
    }
    
    func rfcommChannelQueueSpaceAvailable(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
    }

    private func removeSharedAudio(address: String) {
        if sharedAudioConnections.removeValue(forKey: address) != nil {
            audioSink?(["event": "disconnected", "address": address.replacingOccurrences(of: "-", with: ":")])
        }
    }
}

// MARK: - FlutterStreamHandler

extension BluetoothClassicHandler: FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        dataSink = events
        return nil
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        dataSink = nil
        return nil
    }
}

// MARK: - Audio Event Stream Handler

/// Separate stream handler for the audio (Generic Audio RFCOMM) event channel.
/// Forwards the event sink to its owning BluetoothClassicHandler.
private class AudioEventStreamHandler: NSObject, FlutterStreamHandler {
    weak var owner: BluetoothClassicHandler?

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        owner?.audioSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        owner?.audioSink = nil
        return nil
    }
}

// MARK: - Native audio transmission

private final class PreparedAudioJob {
    let id: Int64
    let data: Data
    let lengths: [Int]
    let samples: [Int]
    let lead: Double
    let result: FlutterResult
    var index = 0
    var offset = 0
    var samplesSent = 0
    var writes = 0
    var started: Double = 0
    var lastWrite: Double?
    var maxWrite: Double = 0
    var maxGap: Double = 0
    var maxBehind: Double = 0

    static func integer(_ value: Any?) -> Int64? {
        guard let number = value as? NSNumber,
              CFGetTypeID(number) != CFBooleanGetTypeID(),
              String(cString: number.objCType) != "f",
              String(cString: number.objCType) != "d" else { return nil }
        return Int64(number.stringValue)
    }

    init?(arguments: [String: Any], result: @escaping FlutterResult) {
        guard let id = Self.integer(arguments["jobId"]), id > 0,
              let lead = Self.integer(arguments["leadMs"]), (0...10000).contains(lead),
              let bytes = arguments["data"] as? FlutterStandardTypedData, bytes.type == .uInt8,
              bytes.data.count <= 16 * 1024 * 1024,
              let lengths = arguments["lengths"] as? FlutterStandardTypedData, lengths.type == .int32,
              let samples = arguments["samples"] as? FlutterStandardTypedData, samples.type == .int32,
              !lengths.data.isEmpty, lengths.data.count % 4 == 0,
              lengths.data.count <= 200000 * 4, samples.data.count == lengths.data.count else { return nil }
        // Copy into native-owned storage before queuing. Decode without assuming
        // the typed-data buffer has Int32 alignment.
        func decode(_ data: Data) -> [Int] {
            return data.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
                (0..<(buffer.count / 4)).map { index in
                    var value: Int32 = 0
                    withUnsafeMutableBytes(of: &value) { destination in
                        destination.copyMemory(from: UnsafeRawBufferPointer(rebasing: buffer[(index * 4)..<(index * 4 + 4)]))
                    }
                    return Int(value)
                }
            }
        }
        let nativeLengths = decode(lengths.data)
        let nativeSamples = decode(samples.data)
        guard nativeLengths.allSatisfy({ (1...4096).contains($0) }),
              nativeLengths.reduce(0, +) == bytes.data.count,
              nativeSamples.allSatisfy({ $0 > 0 && $0 <= 3072 && $0 % 128 == 0 }) else { return nil }
        self.id = id
        self.data = bytes.data.withUnsafeBytes { Data($0) }
        self.lengths = nativeLengths
        self.samples = nativeSamples
        self.lead = Double(lead) / 1000
        self.result = result
    }
}

/// Opens the channel and installs its delegate/run-loop sources on one persistent
/// thread. Merely dispatching writes from a main-thread-opened channel does NOT
/// move IOBluetooth's sources off the main run loop.
private final class AudioRFCOMMWorker: NSObject, IOBluetoothRFCOMMChannelDelegate {
    private let device: IOBluetoothDevice
    private let channelID: BluetoothRFCOMMChannelID
    private let lock = NSLock()
    private var loop: CFRunLoop?
    private var connected = false
    private var stopping = false
    private var job: PreparedAudioJob?
    private var cancelled = false
    private var streaming = false
    private var streamResult: FlutterResult?
    // The following state is accessed only on the owner thread.
    private var channel: IOBluetoothRFCOMMChannel?
    private var connectResult: FlutterResult?
    private var timer: Timer?
    private var openTimer: Timer?
    private var notified = false
    private var stepping = false
    var onEvent: ((String, Data?) -> Void)?

    init(device: IOBluetoothDevice, channelID: BluetoothRFCOMMChannelID, result: @escaping FlutterResult) {
        self.device = device
        self.channelID = channelID
        self.connectResult = result
    }

    var isConnected: Bool {
        lock.lock()
        defer { lock.unlock() }
        return connected && !stopping
    }

    private static var now: Double { ProcessInfo.processInfo.systemUptime }

    private func reply(_ result: @escaping FlutterResult, _ value: Any?) {
        DispatchQueue.main.async { result(value) }
    }

    private func event(_ name: String, data: Data? = nil) {
        DispatchQueue.main.async { [self] in onEvent?(name, data) }
    }

    func start() {
        let thread = Thread { [self] in
            autoreleasepool {
                let ownerLoop = CFRunLoopGetCurrent()!
                let port = Port()
                RunLoop.current.add(port, forMode: .default)
                lock.lock()
                loop = ownerLoop
                let shouldStop = stopping
                lock.unlock()
                if shouldStop {
                    closeOnOwner()
                } else {
                    open()
                    // A synchronous open failure queues closeOnOwner too.
                    // Always drain that block rather than abandoning its
                    // channel and retained result on an unstarted run loop.
                    CFRunLoopRun()
                }
                port.invalidate()
                lock.lock()
                loop = nil
                lock.unlock()
            }
        }
        thread.name = "HTCommander Bluetooth audio"
        thread.qualityOfService = .userInitiated
        thread.start()
    }

    // Call while holding lock; CFRunLoopPerformBlock never executes inline.
    private func enqueue(_ action: @escaping () -> Void) {
        if let loop = loop {
            CFRunLoopPerformBlock(loop, RunLoop.Mode.default.rawValue as CFString, action)
            CFRunLoopWakeUp(loop)
        }
    }

    private func open() {
        let status = device.openRFCOMMChannelAsync(&channel, withChannelID: channelID, delegate: self)
        guard status == kIOReturnSuccess, channel != nil else {
            failConnection("AUDIO_CONNECTION_FAILED", "Could not open audio channel: \(status)")
            return
        }
        if channel!.getMTU() > 0 {
            markConnected()
            return
        }
        if isConnected { return }
        let deadline = Self.now + 10
        openTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if (self.channel?.getMTU() ?? 0) > 0 {
                self.markConnected()
            } else if Self.now >= deadline {
                self.failConnection("AUDIO_CONNECTION_TIMEOUT", "Audio connection timed out")
            }
        }
    }

    private func markConnected() {
        lock.lock()
        guard !stopping, !connected else { lock.unlock(); return }
        connected = true
        lock.unlock()
        openTimer?.invalidate()
        openTimer = nil
        notified = true
        if let result = connectResult { reply(result, true) }
        connectResult = nil
        event("connected")
    }

    private func failConnection(_ code: String, _ message: String) {
        if let result = connectResult {
            reply(result, FlutterError(code: code, message: message, details: nil))
            connectResult = nil
        }
        event(notified ? "disconnected" : "failed")
        shutdown()
    }

    func submit(_ prepared: PreparedAudioJob) {
        lock.lock()
        guard connected, !stopping else {
            lock.unlock()
            reply(prepared.result, FlutterError(code: "DISCONNECTED", message: "Audio is not connected", details: nil))
            return
        }
        guard job == nil, !streaming else {
            lock.unlock()
            reply(prepared.result, FlutterError(code: "BUSY", message: "Audio transmitter is busy", details: nil))
            return
        }
        job = prepared
        cancelled = false
        enqueue { [self] in
            prepared.started = Self.now
            step(prepared)
        }
        lock.unlock()
    }

    func cancel(jobID: Int64) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !stopping, let job = job, job.id == jobID else { return false }
        cancelled = true
        enqueue { [self] in
            lock.lock()
            let current = self.job === job
            lock.unlock()
            guard current else { return }
            timer?.invalidate()
            timer = nil
            step(job)
        }
        return true
    }

    func cancelCurrent() {
        lock.lock()
        let id = job?.id
        lock.unlock()
        if let id = id { _ = cancel(jobID: id) }
    }

    func sendStreaming(_ bytes: Data, result: @escaping FlutterResult) {
        guard !bytes.isEmpty, bytes.count <= 16 * 1024 * 1024 else { reply(result, false); return }
        let owned = bytes.withUnsafeBytes { Data($0) }
        lock.lock()
        guard connected, !stopping, job == nil, !streaming else {
            lock.unlock()
            reply(result, false)
            return
        }
        streaming = true
        streamResult = result
        enqueue { [self] in
            let success = write(owned)
            lock.lock()
            let pending = streamResult
            streamResult = nil
            streaming = false
            lock.unlock()
            if let pending = pending { reply(pending, success) }
        }
        lock.unlock()
    }

    private func step(_ prepared: PreparedAudioJob) {
        // writeSync may service nested run-loop callbacks while flow-controlled.
        // A cancellation wake must not recursively write a terminal marker in
        // the middle of the batch currently being submitted.
        guard !stepping else { return }
        stepping = true
        defer { stepping = false }
        lock.lock()
        guard job === prepared else { lock.unlock(); return }
        let stop = stopping || !connected
        let cancel = cancelled
        lock.unlock()
        if stop {
            finish(prepared, error: "DISCONNECTED")
            return
        }
        if cancel || prepared.index == prepared.lengths.count {
            // One terminal marker, ordered after all completed audio batches.
            let marker = Data([0x7e, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0x7e])
            if write(marker) {
                finish(prepared, status: cancel ? "cancelled" : "submitted")
            } else {
                finish(prepared, error: "WRITE_FAILED")
            }
            return
        }
        let target = prepared.started + max(0, Double(prepared.samplesSent + prepared.samples[prepared.index]) / 32000 - prepared.lead)
        let delay = target - Self.now
        if delay > 0 {
            timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
                self?.step(prepared)
            }
            return
        }
        prepared.maxBehind = max(prepared.maxBehind, Self.now - target)
        let length = prepared.lengths[prepared.index]
        let batch = prepared.data.subdata(in: prepared.offset..<(prepared.offset + length))
        let start = Self.now
        if let previous = prepared.lastWrite {
            prepared.maxGap = max(prepared.maxGap, start - previous)
        }
        guard write(batch) else {
            finish(prepared, error: "WRITE_FAILED")
            return
        }
        let end = Self.now
        lock.lock()
        let current = job === prepared && !stopping
        lock.unlock()
        guard current else { return }
        prepared.maxWrite = max(prepared.maxWrite, end - start)
        prepared.lastWrite = end
        prepared.offset += length
        prepared.samplesSent += prepared.samples[prepared.index]
        prepared.writes += 1
        prepared.index += 1
        // Yield to the owner run loop even when behind, so receive/close events
        // and cancellation are serviced without a main-thread round trip.
        timer = Timer.scheduledTimer(withTimeInterval: 0.000001, repeats: false) { [weak self] _ in
            self?.step(prepared)
        }
    }

    private func write(_ data: Data) -> Bool {
        guard let channel = channel else { return false }
        let mtu = min(Int(channel.getMTU()), Int(UInt16.max))
        guard mtu > 0 else { return false }
        var owned = data
        return owned.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) in
            guard let base = buffer.baseAddress else { return false }
            var offset = 0
            while offset < buffer.count {
                if !isConnected { return false }
                let count = min(mtu, buffer.count - offset)
                // writeSync retains this buffer's lifetime through submission
                // and bounds outstanding writes to one. Cancellation cannot
                // interrupt OS flow-control blocking; it is checked between
                // complete batches (at most 4096 bytes) to avoid partial frames.
                let status = channel.writeSync(base.advanced(by: offset), length: UInt16(count))
                guard status == kIOReturnSuccess else { return false }
                offset += count
            }
            return true
        }
    }

    private func finish(_ prepared: PreparedAudioJob, status: String = "submitted", error: String? = nil) {
        lock.lock()
        guard job === prepared else { lock.unlock(); return }
        let terminalStatus = cancelled ? "cancelled" : status
        job = nil
        cancelled = false
        lock.unlock()
        timer?.invalidate()
        timer = nil
        if let error = error {
            reply(prepared.result, FlutterError(code: error, message: "Prepared audio did not complete", details: nil))
        } else {
            reply(prepared.result, [
                "status": terminalStatus, "samplesSent": prepared.samplesSent, "writes": prepared.writes,
                "elapsedMs": Int((Self.now - prepared.started) * 1000),
                "maxWriteMs": Int(prepared.maxWrite * 1000),
                "maxGapMs": Int(prepared.maxGap * 1000),
                "maxBehindMs": Int(prepared.maxBehind * 1000)
            ])
        }
    }

    func shutdown() {
        lock.lock()
        guard !stopping else { lock.unlock(); return }
        stopping = true
        connected = false
        // Claim replies under the same lock as finish(). A flow-controlled
        // writeSync may not return promptly, but disconnect must still resolve
        // Flutter requests once; the owner retains its buffer until it returns.
        let pending = job
        job = nil
        cancelled = false
        let pendingStream = streamResult
        streamResult = nil
        streaming = false
        enqueue { [self] in closeOnOwner() }
        lock.unlock()
        if let pending = pending {
            reply(pending.result, FlutterError(code: "DISCONNECTED", message: "Audio disconnected during transmission", details: nil))
        }
        if let pendingStream = pendingStream { reply(pendingStream, false) }
    }

    private func closeOnOwner() {
        timer?.invalidate()
        openTimer?.invalidate()
        lock.lock()
        let pending = job
        lock.unlock()
        if let pending = pending { finish(pending, error: "DISCONNECTED") }
        if let result = connectResult {
            reply(result, FlutterError(code: "DISCONNECTED", message: "Audio disconnected during open", details: nil))
            connectResult = nil
        }
        channel?.setDelegate(nil)
        channel?.close()
        channel = nil
        CFRunLoopStop(CFRunLoopGetCurrent())
    }

    func rfcommChannelOpenComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!, status error: IOReturn) {
        if error == kIOReturnSuccess {
            markConnected()
        } else {
            failConnection("AUDIO_CONNECTION_FAILED", "Audio open failed: \(error)")
        }
    }

    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        if notified { event("disconnected") } else { event("failed") }
        shutdown()
    }

    func rfcommChannelData(_ rfcommChannel: IOBluetoothRFCOMMChannel!, data dataPointer: UnsafeMutableRawPointer!, length dataLength: Int) {
        guard dataLength > 0, let pointer = dataPointer else { return }
        event("data", data: Data(bytes: pointer, count: dataLength))
    }
}

// MARK: - RFCOMMConnection

private class RFCOMMConnection {
    let device: IOBluetoothDevice
    let channel: IOBluetoothRFCOMMChannel
    let address: String
    var isConnected: Bool = false
    /// True once a "connected" event has been emitted for this channel. Used to
    /// ensure a matching "disconnected" event is only emitted for channels that
    /// actually completed their connection (avoids spurious disconnects from
    /// failed/timed-out connection attempts).
    var didNotifyConnected: Bool = false
    var connectResult: FlutterResult?
    /// The control-channel connect attempt number that created this connection.
    /// Used so a stale per-attempt timeout cannot tear down a newer attempt.
    var connectAttempt: Int = 0
    /// Timestamp of the most recent inbound data on this channel. Used to detect
    /// whether a data-channel "close" callback was spurious (data keeps flowing).
    var lastDataReceived: Date = Date()
    var sharedAudioWriting = false
    
    init(device: IOBluetoothDevice, channel: IOBluetoothRFCOMMChannel, address: String) {
        self.device = device
        self.channel = channel
        self.address = address
    }
}

// MARK: - Speech To Text Handler

/// Speech-to-text plugin backed by Apple's `SFSpeechRecognizer`. Unlike the
/// microphone-only speech_to_text Flutter package, this accepts raw PCM buffers
/// (16-bit signed little-endian mono) pushed from Dart via the data broker's
/// received-audio frames, so it can transcribe incoming radio voice. Partial
/// and final transcriptions are reported back over an event channel.
///
/// Channel contract (see lib/handlers/speech_to_text_engine.dart):
///   method  com.htcommander/speech_to_text
///     initialize({localeId}) -> Bool (available & authorized)
///     startSegment / appendAudio({data, sampleRate}) / completeSegment /
///     resetSegment / dispose
///   event   com.htcommander/speech_to_text_events
///     { event: "result", text: String, isFinal: Bool }
///     { event: "processing", active: Bool }
///     { event: "error", message: String }
class SpeechToTextHandler: NSObject, FlutterPlugin, FlutterStreamHandler {

    private var methodChannel: FlutterMethodChannel?
    private var eventChannel: FlutterEventChannel?
    private var eventSink: FlutterEventSink?

    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var authorized = false

    static func register(with registrar: FlutterPluginRegistrar) {
        let instance = SpeechToTextHandler()

        let channel = FlutterMethodChannel(
            name: "com.htcommander/speech_to_text",
            binaryMessenger: registrar.messenger
        )
        instance.methodChannel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)

        let eventChannel = FlutterEventChannel(
            name: "com.htcommander/speech_to_text_events",
            binaryMessenger: registrar.messenger
        )
        eventChannel.setStreamHandler(instance)
        instance.eventChannel = eventChannel
    }

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "initialize":
            let args = call.arguments as? [String: Any]
            let localeId = (args?["localeId"] as? String) ?? ""
            initialize(localeId: localeId, result: result)
        case "startSegment":
            startSegment()
            result(nil)
        case "appendAudio":
            let args = call.arguments as? [String: Any]
            if let typed = args?["data"] as? FlutterStandardTypedData {
                let sampleRate = (args?["sampleRate"] as? Int) ?? 32000
                appendAudio(typed.data, sampleRate: sampleRate)
            }
            result(nil)
        case "completeSegment":
            completeSegment()
            result(nil)
        case "resetSegment":
            resetSegment()
            result(nil)
        case "dispose":
            resetSegment()
            recognizer = nil
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func initialize(localeId: String, result: @escaping FlutterResult) {
        let locale = localeId.isEmpty ? Locale.current : Locale(identifier: localeId)
        recognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer()

        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self = self else { result(false); return }
                self.authorized = (status == .authorized)
                result(self.authorized && (self.recognizer != nil))
            }
        }
    }

    private func startSegment() {
        guard authorized, let recognizer = recognizer else { return }
        cancelTask()

        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        // Prefer fully offline recognition when the system supports it (avoids
        // network round-trips and keeps audio private); otherwise fall back to
        // server recognition, which requires the network.client entitlement.
        if recognizer.supportsOnDeviceRecognition {
            req.requiresOnDeviceRecognition = true
        }
        request = req

        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self = self, self.request === req else { return }
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    self.emitResult(text: text, isFinal: result.isFinal)
                    if result.isFinal { self.finishTask() }
                }
                if let error = error {
                    self.emitError(error.localizedDescription)
                    self.finishTask()
                }
            }
        }
    }

    private func appendAudio(_ data: Data, sampleRate: Int) {
        guard let request = request, sampleRate > 0, sampleRate <= 384000 else { return }
        let sampleCount = data.count / 2
        guard sampleCount > 0, sampleCount <= Int(UInt32.max), data.count % 2 == 0 else { return }

        guard let format = AVAudioFormat(
                commonFormat: .pcmFormatFloat32,
                sampleRate: Double(sampleRate),
                channels: 1,
                interleaved: false),
              let buffer = AVAudioPCMBuffer(
                pcmFormat: format,
                frameCapacity: AVAudioFrameCount(sampleCount)) else { return }

        buffer.frameLength = AVAudioFrameCount(sampleCount)
        if let channel = buffer.floatChannelData?[0] {
            data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
                for i in 0..<sampleCount {
                    let value = UInt16(raw[i * 2]) | (UInt16(raw[i * 2 + 1]) << 8)
                    channel[i] = Float(Int16(bitPattern: value)) / 32768.0
                }
            }
        }
        request.append(buffer)
        emitProcessing(true)
    }

    private func completeSegment() {
        request?.endAudio()
    }

    private func resetSegment() {
        cancelTask()
    }

    private func cancelTask() {
        task?.cancel()
        task = nil
        request = nil
    }

    private func finishTask() {
        task = nil
        request = nil
        emitProcessing(false)
    }

    // MARK: Event emission (always delivered on the main thread)

    private func emitResult(text: String, isFinal: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(["event": "result", "text": text, "isFinal": isFinal])
        }
    }

    private func emitError(_ message: String) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(["event": "error", "message": message])
        }
    }

    private func emitProcessing(_ active: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(["event": "processing", "active": active])
        }
    }

    // MARK: FlutterStreamHandler

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }
}

// MARK: - System Audio Handler

/// Handler for the host computer's default output device volume and mute,
/// using CoreAudio. Mirrors the "computer master volume" controls of the C#
/// RadioAudioForm (masterVolumeTrackBar / masterMuteButton), which on Windows
/// used NAudio's MMDevice.AudioEndpointVolume.
///
/// Channel contract (see lib/services/system_audio.dart):
///   method  com.htcommander/system_audio
///     getMasterVolume() -> Double? (0.0-1.0, null if unavailable)
///     setMasterVolume({volume: Double})
///     getMute() -> Bool? (null if unavailable)
///     setMute({mute: Bool})
class SystemAudioHandler: NSObject, FlutterPlugin {

    private var methodChannel: FlutterMethodChannel?

    static func register(with registrar: FlutterPluginRegistrar) {
        let instance = SystemAudioHandler()
        let channel = FlutterMethodChannel(
            name: "com.htcommander/system_audio",
            binaryMessenger: registrar.messenger
        )
        instance.methodChannel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getMasterVolume":
            result(getMasterVolume())
        case "setMasterVolume":
            let args = call.arguments as? [String: Any]
            let v = (args?["volume"] as? Double) ?? 0
            setMasterVolume(Float32(v))
            result(nil)
        case "getMute":
            result(getMute())
        case "setMute":
            let args = call.arguments as? [String: Any]
            let m = (args?["mute"] as? Bool) ?? false
            setMute(m)
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    /// The current default output device, or nil if none is available.
    private func defaultOutputDevice() -> AudioObjectID? {
        var deviceID = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &deviceID)
        if status != noErr || deviceID == kAudioObjectUnknown { return nil }
        return deviceID
    }

    private func getMasterVolume() -> Double? {
        guard let dev = defaultOutputDevice() else { return nil }
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectHasProperty(dev, &addr) else { return nil }
        var volume: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        let status = AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &volume)
        if status != noErr { return nil }
        return Double(max(0, min(1, volume)))
    }

    private func setMasterVolume(_ volume: Float32) {
        guard let dev = defaultOutputDevice() else { return }
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectHasProperty(dev, &addr) else { return }
        var settable: DarwinBoolean = false
        guard AudioObjectIsPropertySettable(dev, &addr, &settable) == noErr,
              settable.boolValue else { return }
        var v = max(0, min(1, volume))
        let size = UInt32(MemoryLayout<Float32>.size)
        AudioObjectSetPropertyData(dev, &addr, 0, nil, size, &v)
    }

    private func getMute() -> Bool? {
        guard let dev = defaultOutputDevice() else { return nil }
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectHasProperty(dev, &addr) else { return nil }
        var muted: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &muted)
        if status != noErr { return nil }
        return muted != 0
    }

    private func setMute(_ mute: Bool) {
        guard let dev = defaultOutputDevice() else { return }
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectHasProperty(dev, &addr) else { return }
        var settable: DarwinBoolean = false
        guard AudioObjectIsPropertySettable(dev, &addr, &settable) == noErr,
              settable.boolValue else { return }
        var val: UInt32 = mute ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        AudioObjectSetPropertyData(dev, &addr, 0, nil, size, &val)
    }
}

// MARK: - Text To Speech Handler

/// Text-to-speech plugin backed by Apple's `AVSpeechSynthesizer`. Synthesis is
/// rendered entirely in memory via `AVSpeechSynthesizer.write(_:)`, which hands
/// back raw `AVAudioPCMBuffer` chunks. The buffers are down-mixed to mono and
/// returned to Dart as 32-bit float samples plus the source sample rate; Dart
/// resamples them to the radio's 32 kHz / mono / signed-16-bit PCM format. No
/// temporary audio file is ever written, which avoids the file-flush timing and
/// format-detection failures of `flutter_tts`'s `synthesizeToFile`.
///
/// Channel contract (see lib/services/tts_service_io.dart):
///   method  com.htcommander/tts
///     getVoices() -> [[String: String]]  (name, locale, identifier, quality, gender)
///     synthesize({text, voiceIdentifier, locale, rate, pitch})
///         -> { samples: Float32List, sampleRate: Int }  (null if no audio)
class TextToSpeechHandler: NSObject, FlutterPlugin {

    private var methodChannel: FlutterMethodChannel?
    // In-flight synthesizers are retained here so ARC does not deallocate them
    // while `write(_:)` is still streaming buffers on a background queue.
    private var activeSynthesizers: [AVSpeechSynthesizer] = []
    // Dedicated synthesizer used for local "preview" playback in Settings.
    private let previewSynthesizer = AVSpeechSynthesizer()

    static func register(with registrar: FlutterPluginRegistrar) {
        let instance = TextToSpeechHandler()
        let channel = FlutterMethodChannel(
            name: "com.htcommander/tts",
            binaryMessenger: registrar.messenger
        )
        instance.methodChannel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getVoices":
            result(getVoices())
        case "synthesize":
            synthesize(args: call.arguments as? [String: Any] ?? [:], result: result)
        case "preview":
            preview(args: call.arguments as? [String: Any] ?? [:])
            result(nil)
        case "stopPreview":
            previewSynthesizer.stopSpeaking(at: .immediate)
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    /// Builds an utterance from the shared argument map (text, voiceIdentifier,
    /// locale, rate, pitch).
    private func makeUtterance(args: [String: Any]) -> AVSpeechUtterance {
        let text = (args["text"] as? String) ?? ""
        let utterance = AVSpeechUtterance(string: text)
        if let identifier = args["voiceIdentifier"] as? String, !identifier.isEmpty,
           let voice = AVSpeechSynthesisVoice(identifier: identifier) {
            utterance.voice = voice
        } else if let locale = args["locale"] as? String, !locale.isEmpty,
                  let voice = AVSpeechSynthesisVoice(language: locale) {
            utterance.voice = voice
        }
        if let rate = args["rate"] as? Double {
            utterance.rate = min(
                max(Float(rate), AVSpeechUtteranceMinimumSpeechRate),
                AVSpeechUtteranceMaximumSpeechRate)
        }
        if let pitch = args["pitch"] as? Double {
            utterance.pitchMultiplier = min(max(Float(pitch), 0.5), 2.0)
        }
        return utterance
    }

    /// Speaks [text] through the computer's speakers so the user can audition
    /// the selected voice / rate / pitch without transmitting.
    private func preview(args: [String: Any]) {
        let text = (args["text"] as? String) ?? ""
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return }
        previewSynthesizer.stopSpeaking(at: .immediate)
        previewSynthesizer.speak(makeUtterance(args: args))
    }

    private func getVoices() -> [[String: String]] {
        return AVSpeechSynthesisVoice.speechVoices().map { voice in
            let quality: String
            if #available(macOS 13.0, *), voice.quality == .premium {
                quality = "premium"
            } else if voice.quality == .enhanced {
                quality = "enhanced"
            } else {
                quality = "default"
            }
            var gender = "unspecified"
            if #available(macOS 12.0, *) {
                switch voice.gender {
                case .male: gender = "male"
                case .female: gender = "female"
                default: gender = "unspecified"
                }
            }
            return [
                "name": voice.name,
                "locale": voice.language,
                "identifier": voice.identifier,
                "quality": quality,
                "gender": gender,
            ]
        }
    }

    private func synthesize(args: [String: Any], result: @escaping FlutterResult) {
        let text = (args["text"] as? String) ?? ""
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            result(nil)
            return
        }

        let utterance = AVSpeechUtterance(string: text)
        if let identifier = args["voiceIdentifier"] as? String, !identifier.isEmpty,
           let voice = AVSpeechSynthesisVoice(identifier: identifier) {
            utterance.voice = voice
        } else if let locale = args["locale"] as? String, !locale.isEmpty,
                  let voice = AVSpeechSynthesisVoice(language: locale) {
            utterance.voice = voice
        }
        if let rate = args["rate"] as? Double {
            utterance.rate = min(
                max(Float(rate), AVSpeechUtteranceMinimumSpeechRate),
                AVSpeechUtteranceMaximumSpeechRate)
        }
        if let pitch = args["pitch"] as? Double {
            utterance.pitchMultiplier = min(max(Float(pitch), 0.5), 2.0)
        }

        let synthesizer = AVSpeechSynthesizer()
        activeSynthesizers.append(synthesizer)

        var monoSamples = [Float]()
        var sourceSampleRate: Double = 0
        var didReturn = false

        let deliver: (Bool) -> Void = { [weak self] success in
            if didReturn { return }
            didReturn = true
            let payload: Any?
            if success, !monoSamples.isEmpty, sourceSampleRate > 0 {
                let data = monoSamples.withUnsafeBufferPointer { Data(buffer: $0) }
                payload = [
                    "samples": FlutterStandardTypedData(float32: data),
                    "sampleRate": Int(sourceSampleRate),
                ]
            } else {
                payload = nil
            }
            DispatchQueue.main.async {
                if let self = self,
                   let index = self.activeSynthesizers.firstIndex(where: { $0 === synthesizer }) {
                    self.activeSynthesizers.remove(at: index)
                }
                result(payload)
            }
        }

        synthesizer.write(utterance) { (buffer: AVAudioBuffer) in
            guard let pcm = buffer as? AVAudioPCMBuffer else {
                deliver(false)
                return
            }
            let frames = Int(pcm.frameLength)
            // A trailing zero-length buffer signals the synthesizer is finished.
            if frames == 0 {
                deliver(true)
                return
            }
            sourceSampleRate = pcm.format.sampleRate
            let channels = Int(pcm.format.channelCount)
            if let floatChannels = pcm.floatChannelData {
                if channels <= 1 {
                    monoSamples.append(
                        contentsOf: UnsafeBufferPointer(start: floatChannels[0], count: frames))
                } else {
                    for i in 0..<frames {
                        var sum: Float = 0
                        for c in 0..<channels { sum += floatChannels[c][i] }
                        monoSamples.append(sum / Float(channels))
                    }
                }
            } else if let int16Channels = pcm.int16ChannelData {
                let channel = int16Channels[0]
                for i in 0..<frames {
                    monoSamples.append(Float(channel[i]) / 32768.0)
                }
            }
        }
    }
}

// MARK: - PCM Player Handler

/// Streaming 16-bit PCM playback plugin for macOS, backed by CoreAudio's
/// `AudioQueue`. `flutter_pcm_sound` (used on iOS/Android) always plays on the
/// operating-system default output device, so this native player is used on
/// macOS instead to let the user route radio audio to a specific output device
/// selected in the Audio tab. It mirrors the Windows/Linux native players and
/// exposes the same channel surface consumed by lib/radio/pcm_player.dart:
///
///   method  com.htcommander/pcm_player
///     setLogLevel / start                        -> null   (no-ops)
///     setup({sampleRate, channels, deviceId})    -> Bool   (opens the device)
///     listDevices()                              -> [[id, label]] output devices
///     setFeedThreshold({threshold})              -> null
///     feed({buffer})                             -> Bool   (queues PCM bytes)
///     release()                                  -> null
///   event   com.htcommander/pcm_player_feed
///     emits the number of PCM frames still buffered after each buffer drains
///
/// Playback uses a small ring of fixed-size `AudioQueueBuffer`s that are kept
/// PERPETUALLY enqueued. The output callback refills each drained buffer from an
/// internal PCM FIFO — with real audio when available, otherwise silence — and
/// immediately re-enqueues it, so the queue never fully drains. This mirrors the
/// always-running stream model of the Linux (PulseAudio) and Windows (waveOut)
/// players. The earlier design allocated one buffer per `feed` and let the queue
/// drain to empty between radio transmissions; on macOS a fully-drained
/// AudioQueue stops its hardware IO and does NOT resume when new buffers are
/// enqueued, so only the first burst was audible until the app was restarted.
class PcmPlayerHandler: NSObject, FlutterPlugin, FlutterStreamHandler {
    deinit { release() }

    private var methodChannel: FlutterMethodChannel?
    private var eventChannel: FlutterEventChannel?
    private var eventSink: FlutterEventSink?

    private var queue: AudioQueueRef?
    private var sampleRate: Int = 32000
    private var channels: Int = 1
    private var feedThreshold: Int = 0

    // Continuous-playback ring. A few small buffers stay enqueued at all times
    // and are refilled by the output callback from `fifo` (real audio when
    // present, silence otherwise), so the queue never drains to a stop — the
    // macOS AudioQueue failure mode that silenced every burst after the first.
    private let numBuffers = 3
    private var bufferCapacityBytes = 0
    // Pending PCM bytes waiting to be handed to the ring, with a read cursor so
    // consuming from the front is cheap (the prefix is compacted periodically).
    private var fifo: [UInt8] = []
    private var fifoHead = 0

    // Serializes access to queue/fifo between the platform thread and the
    // AudioQueue callback thread.
    private let lock = NSLock()

    static func register(with registrar: FlutterPluginRegistrar) {
        let instance = PcmPlayerHandler()
        let mc = FlutterMethodChannel(
            name: "com.htcommander/pcm_player",
            binaryMessenger: registrar.messenger)
        instance.methodChannel = mc
        registrar.addMethodCallDelegate(instance, channel: mc)

        let ec = FlutterEventChannel(
            name: "com.htcommander/pcm_player_feed",
            binaryMessenger: registrar.messenger)
        instance.eventChannel = ec
        ec.setStreamHandler(instance)
    }

    // MARK: FlutterStreamHandler

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }

    // MARK: Method dispatch

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any]
        switch call.method {
        case "setLogLevel", "start":
            // Playback starts as soon as the queue is created in setup; nothing
            // to do here.
            result(nil)
        case "setup":
            let rate = (args?["sampleRate"] as? Int) ?? 32000
            let chans = (args?["channels"] as? Int) ?? 1
            let deviceId = (args?["deviceId"] as? String) ?? ""
            result(setup(rate: rate, channels: chans, deviceId: deviceId))
        case "listDevices":
            result(listDevices())
        case "setFeedThreshold":
            feedThreshold = (args?["threshold"] as? Int) ?? 0
            result(nil)
        case "feed":
            if let data = (args?["buffer"] as? FlutterStandardTypedData)?.data {
                result(feed(data))
            } else {
                result(false)
            }
        case "release":
            release()
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: Playback

    // C-convention output callback: recovers the handler from inUserData and
    // hands the drained buffer back for accounting/recycling. Must not capture.
    private let outputCallback: AudioQueueOutputCallback = { inUserData, inAQ, inBuffer in
        guard let inUserData = inUserData else { return }
        let handler = Unmanaged<PcmPlayerHandler>.fromOpaque(inUserData).takeUnretainedValue()
        handler.onBufferDone(aq: inAQ, buffer: inBuffer)
    }

    private func setup(rate: Int, channels chans: Int, deviceId: String) -> Bool {
        release()
        lock.lock(); defer { lock.unlock() }

        sampleRate = rate > 0 ? rate : 32000
        channels = chans > 0 ? chans : 1
        // Bound all subsequent Int products and UInt32 AudioQueue sizes.
        guard sampleRate <= 384000, channels <= 32 else { return false }

        var format = AudioStreamBasicDescription(
            mSampleRate: Float64(sampleRate),
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
            mBytesPerPacket: UInt32(channels * 2),
            mFramesPerPacket: 1,
            mBytesPerFrame: UInt32(channels * 2),
            mChannelsPerFrame: UInt32(channels),
            mBitsPerChannel: 16,
            mReserved: 0)

        var newQueue: AudioQueueRef?
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let status = AudioQueueNewOutput(
            &format, outputCallback, selfPtr, nil, nil, 0, &newQueue)
        guard status == noErr, let q = newQueue else {
            queue = nil
            return false
        }

        // Route to the requested output device (its CoreAudio UID). An empty id
        // leaves the queue on the OS default device. The property value is a
        // CFStringRef, so we pass a pointer to the string's opaque reference.
        if !deviceId.isEmpty {
            let cfUid = deviceId as CFString
            var uidRef = Unmanaged.passUnretained(cfUid).toOpaque()
            _ = withUnsafePointer(to: &uidRef) { ptr in
                AudioQueueSetProperty(
                    q, kAudioQueueProperty_CurrentDevice, ptr,
                    UInt32(MemoryLayout<UnsafeMutableRawPointer>.size))
            }
        }

        queue = q
        fifo.removeAll(keepingCapacity: true)
        fifoHead = 0

        // ~25 ms per buffer; a small ring keeps the queue continuously running.
        let frameBytes = max(channels * 2, 2)
        bufferCapacityBytes = max(1, sampleRate / 40) * frameBytes

        // Prime the ring with silence and start. The output callback keeps every
        // buffer refilled and re-enqueued from here on, so the queue plays
        // continuously (silence between transmissions) and never drains to the
        // stopped state that macOS will not resume from.
        for _ in 0..<numBuffers {
            var bufRef: AudioQueueBufferRef?
            if AudioQueueAllocateBuffer(q, UInt32(bufferCapacityBytes), &bufRef) == noErr,
               let buf = bufRef {
                memset(buf.pointee.mAudioData, 0, bufferCapacityBytes)
                buf.pointee.mAudioDataByteSize = UInt32(bufferCapacityBytes)
                AudioQueueEnqueueBuffer(q, buf, 0, nil)
            }
        }
        AudioQueueStart(q, nil)
        return true
    }

    private func feed(_ data: Data) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard queue != nil, !data.isEmpty else { return false }

        // Append to the FIFO; the output callback drains it into the ring at the
        // real-time sample rate. Bound the backlog (~2 s) so a stalled consumer
        // cannot grow memory without limit; drop the oldest audio to catch up.
        // Reject oversized or partial-frame feeds before copying their bytes.
        let frameBytes = max(channels * 2, 2)
        let maxBacklogBytes = sampleRate * frameBytes * 2
        guard data.count % frameBytes == 0, data.count <= maxBacklogBytes else { return false }
        let retainedBytes = maxBacklogBytes - data.count
        if (fifo.count - fifoHead) > retainedBytes {
            fifoHead += (fifo.count - fifoHead) - retainedBytes
        }
        if fifoHead > 0 {
            fifo.removeFirst(fifoHead)
            fifoHead = 0
        }
        data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            fifo.append(contentsOf: raw.bindMemory(to: UInt8.self))
        }
        return true
    }

    private func onBufferDone(aq: AudioQueueRef, buffer: AudioQueueBufferRef) {
        lock.lock()
        // If the device was released (queue == nil) or reconfigured to a
        // different queue since this buffer was enqueued, this AudioQueueRef is
        // stale. release() disposes the queue (freeing every buffer itself), so
        // re-enqueuing this buffer would touch a disposed queue and race that
        // teardown. Bail out without re-enqueuing, mirroring the guards the
        // Windows and Linux players already have.
        guard let current = queue, current == aq else {
            lock.unlock()
            return
        }

        let cap = bufferCapacityBytes
        // Refill this buffer from the FIFO, zero-padding any shortfall with
        // silence so the buffer is always full and the queue keeps running.
        let available = fifo.count - fifoHead
        let copyBytes = min(cap, max(0, available))
        if copyBytes > 0 {
            fifo.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
                if let base = raw.baseAddress {
                    memcpy(buffer.pointee.mAudioData,
                           base.advanced(by: fifoHead), copyBytes)
                }
            }
            fifoHead += copyBytes
        }
        if copyBytes < cap {
            memset(buffer.pointee.mAudioData.advanced(by: copyBytes), 0, cap - copyBytes)
        }
        buffer.pointee.mAudioDataByteSize = UInt32(cap)

        // Compact the FIFO once its consumed prefix grows large (or is fully
        // drained) so the backing array does not grow unbounded.
        if fifoHead > 0 && (fifoHead >= fifo.count || fifoHead > (1 << 16)) {
            fifo.removeFirst(fifoHead)
            fifoHead = 0
        }

        let frameBytes = max(channels * 2, 2)
        let remaining = Int64((fifo.count - fifoHead) / frameBytes)
        // Re-enqueue under the lock so release() cannot dispose the queue between
        // our staleness check and this call.
        AudioQueueEnqueueBuffer(aq, buffer, 0, nil)
        lock.unlock()

        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(Int(remaining))
        }
    }

    private func release() {
        lock.lock()
        let q = queue
        queue = nil
        fifo.removeAll(keepingCapacity: false)
        fifoHead = 0
        lock.unlock()

        if let q = q {
            AudioQueueStop(q, true)   // synchronous: stops pending callbacks
            AudioQueueDispose(q, true) // frees all remaining allocated buffers
        }
    }

    // MARK: Device enumeration

    /// Enumerates output-capable audio devices as {id: UID, label: name} maps.
    private func listDevices() -> [[String: String]] {
        var devices: [[String: String]] = []

        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)

        var dataSize: UInt32 = 0
        let sysObj = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(sysObj, &addr, 0, nil, &dataSize) == noErr,
              dataSize > 0 else {
            return devices
        }
        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        var deviceIDs = [AudioObjectID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(sysObj, &addr, 0, nil, &dataSize, &deviceIDs) == noErr else {
            return devices
        }

        for dev in deviceIDs {
            // Skip devices that have no output streams (input-only devices).
            var streamAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyStreams,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain)
            var streamSize: UInt32 = 0
            guard AudioObjectGetPropertyDataSize(dev, &streamAddr, 0, nil, &streamSize) == noErr,
                  streamSize > 0 else {
                continue
            }
            guard let uid = deviceStringProperty(dev, kAudioDevicePropertyDeviceUID) else {
                continue
            }
            let name = deviceStringProperty(dev, kAudioObjectPropertyName) ?? uid
            devices.append(["id": uid, "label": name])
        }
        return devices
    }

    /// Reads a CFString device property (UID, name, ...) as a Swift String.
    private func deviceStringProperty(_ dev: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String? {
        var addr = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var cfStr: CFString? = nil
        var size = UInt32(MemoryLayout<CFString?>.size)
        let status = withUnsafeMutablePointer(to: &cfStr) { ptr -> OSStatus in
            AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, ptr)
        }
        if status != noErr { return nil }
        return cfStr as String?
    }
}

// MARK: - App Delegate

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationDidFinishLaunching(_ notification: Notification) {
    // Register all generated plugins (shared_preferences, window_manager, etc.)
    // for sub-windows created by desktop_multi_window. Without this, plugin
    // channels such as shared_preferences are unavailable in detached windows,
    // causing "Communicating on a dead channel" crashes.
    FlutterMultiWindowPlugin.setOnWindowCreatedCallback { controller in
      RegisterGeneratedPlugins(registry: controller)

      // Register the custom Bluetooth Classic handler for the sub-window too,
      // matching the main window setup in MainFlutterWindow.
      let registrar = controller.registrar(forPlugin: "BluetoothClassicHandler")
      BluetoothClassicHandler.register(with: registrar)

      // Register the speech-to-text handler for the sub-window too.
      let sttRegistrar = controller.registrar(forPlugin: "SpeechToTextHandler")
      SpeechToTextHandler.register(with: sttRegistrar)

      // Register the system audio (computer master volume) handler.
      let sysAudioRegistrar = controller.registrar(forPlugin: "SystemAudioHandler")
      SystemAudioHandler.register(with: sysAudioRegistrar)

      // Register the text-to-speech handler (Apple AVSpeechSynthesizer).
      let ttsRegistrar = controller.registrar(forPlugin: "TextToSpeechHandler")
      TextToSpeechHandler.register(with: ttsRegistrar)

      // Register the native PCM player (CoreAudio) for the sub-window too.
      let pcmRegistrar = controller.registrar(forPlugin: "PcmPlayerHandler")
      PcmPlayerHandler.register(with: pcmRegistrar)
    }
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
