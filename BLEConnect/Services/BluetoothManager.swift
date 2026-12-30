
import Foundation
import CoreBluetooth
import Combine

final class BluetoothManager: NSObject, ObservableObject {
    
    @Published private(set) var devices: [BLEDevice] = []
    @Published private(set) var bluetoothState = "Unknown"
    @Published private(set) var isScanning = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var services: [BLEService] = []
    @Published private(set) var sensorData = BLESensorData()
    
    private var centralManager: CBCentralManager!
    
    private var discoveredPeripherals: [UUID: CBPeripheral] = [:]
    
    private var activePeripheral: CBPeripheral?
    
    private var connectionTimeout: DispatchWorkItem?
    
    private var ledCharacteristic: CBCharacteristic?
    
    override init() {
        super.init()
        
        centralManager = CBCentralManager(
            delegate: self,
            queue: nil
        )
    }
    
    // MARK: - Start Scanning
    
    func startScanning() {
        
        guard centralManager.state == .poweredOn else {
            return
        }
        
        guard !isScanning,
              activePeripheral == nil else {
            return
        }
        
        devices.removeAll()
        discoveredPeripherals.removeAll()
        
        errorMessage = nil
        centralManager.scanForPeripherals(
            withServices: nil,
            options: [
                CBCentralManagerScanOptionAllowDuplicatesKey: false
            ]
        )
        
        print("[BLE] Scanning started for all devices")
        
        isScanning = true
        
        print("[BLE] Scanning started")
    }
    
    // MARK: - Stop Scanning
    
    func stopScanning() {
        
        centralManager.stopScan()
        
        isScanning = false
        
        print("[BLE] Scanning stopped")
    }
    
    // MARK: - Connect Device
    
    func connect(to device: BLEDevice) {
        
        guard centralManager.state == .poweredOn else {
            errorMessage = "Bluetooth is not available"
            return
        }
        
        guard device.isConnectable else {
            errorMessage = "Device is not connectable"
            return
        }
        
        guard activePeripheral == nil else {
            errorMessage = "Another connection is active"
            return
        }
        
        guard let peripheral =
                discoveredPeripherals[device.id] else {
            
            errorMessage = "Peripheral not found"
            return
        }
        
        errorMessage = nil
        
        stopScanning()
        
        activePeripheral = peripheral
        
        updateConnectionState(
            for: device.id,
            state: .connecting
        )
        
        print("[BLE] Connecting to \(device.name)")
        
        centralManager.connect(
            peripheral,
            options: nil
        )
        
        startConnectionTimeout(for: peripheral)
    }
    
    // MARK: - Disconnect Device
    
    func disconnect() {
        
        guard let peripheral = activePeripheral else {
            return
        }
        
        connectionTimeout?.cancel()
        connectionTimeout = nil
        
        updateConnectionState(
            for: peripheral.identifier,
            state: .disconnecting
        )
        
        centralManager.cancelPeripheralConnection(
            peripheral
        )
        
        print("[BLE] Disconnect requested")
    }
    
    // MARK: - Update Connection State
    
    private func updateConnectionState(
        for id: UUID,
        state: BLEConnectionState
    ) {
        
        guard let index = devices.firstIndex(
            where: { $0.id == id }
        ) else {
            return
        }
        
        devices[index].connectionState = state
        
        print("[BLE] State: \(state.rawValue)")
    }
    
    // MARK: - Connection Timeout
    
    private func startConnectionTimeout(
        for peripheral: CBPeripheral
    ) {
        
        connectionTimeout?.cancel()
        
        let timeout = DispatchWorkItem {
            [weak self] in
            
            guard let self = self,
                  self.activePeripheral?.identifier ==
                    peripheral.identifier,
                  peripheral.state != .connected else {
                return
            }
            
            self.errorMessage = "Connection timed out"
            
            self.updateConnectionState(
                for: peripheral.identifier,
                state: .disconnecting
            )
            
            self.centralManager
                .cancelPeripheralConnection(peripheral)
            
            print("[BLE] Connection timeout")
        }
        
        connectionTimeout = timeout
        
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 15,
            execute: timeout
        )
    }
    private func clearActiveConnection() {

        connectionTimeout?.cancel()
        connectionTimeout = nil

        activePeripheral?.delegate = nil
        activePeripheral = nil

        ledCharacteristic = nil

        services.removeAll()

        sensorData = BLESensorData()
    }
}

// MARK: - CBCentralManagerDelegate

extension BluetoothManager: CBCentralManagerDelegate {
    
    func centralManagerDidUpdateState(
        _ central: CBCentralManager
    ) {
        
        switch central.state {
            
        case .poweredOn:
            bluetoothState = "Bluetooth ON"
            
        case .poweredOff:
            bluetoothState = "Bluetooth OFF"
            
        case .unauthorized:
            bluetoothState = "Permission Denied"
            
        case .unsupported:
            bluetoothState = "Bluetooth Unsupported"
            
        case .resetting:
            bluetoothState = "Bluetooth Resetting"
            
        case .unknown:
            bluetoothState = "Unknown State"
            
        @unknown default:
            bluetoothState = "Unknown State"
        }
        
        if central.state != .poweredOn {
            
            isScanning = false
            
            if let peripheral = activePeripheral {
                
                updateConnectionState(
                    for: peripheral.identifier,
                    state: .disconnected
                )
            }
            
            clearActiveConnection()
        }
        
        print("[BLE] \(bluetoothState)")
    }
    
    // MARK: - Device Discovery
    
    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let debugName = advertisementData[
            CBAdvertisementDataLocalNameKey
        ] as? String ?? peripheral.name ?? "Unknown"
        
        let debugServices = advertisementData[
            CBAdvertisementDataServiceUUIDsKey
        ] as? [CBUUID] ?? []
        
        print("[BLE DEBUG] Name: \(debugName)")
        print("[BLE DEBUG] Services: \(debugServices)")
        print("[BLE DEBUG] Advertisement: \(advertisementData)")
        
        if debugServices.contains(BLEUUIDs.sensorService) {
            
            print("================================")
            print("[BLE] TARGET ANDROID FOUND")
            print("[BLE] Name: \(debugName)")
            print("[BLE] UUID: \(peripheral.identifier)")
            print("================================")
        }
        guard isScanning else { return }
        
        let existingDevice = devices.first {
            $0.id == peripheral.identifier
        }
        
        let deviceName =
        advertisementData[
            CBAdvertisementDataLocalNameKey
        ] as? String
        ?? peripheral.name
        ?? existingDevice?.name
        ?? "Unknown Device"
        
        let isConnectable =
        (advertisementData[
            CBAdvertisementDataIsConnectable
        ] as? NSNumber)?.boolValue ?? false
        
        let device = BLEDevice(
            id: peripheral.identifier,
            name: deviceName,
            rssi: RSSI.intValue,
            isConnectable: isConnectable,
            connectionState:
                existingDevice?.connectionState
            ?? .disconnected
        )
        
        discoveredPeripherals[device.id] = peripheral
        
        if let index = devices.firstIndex(
            where: { $0.id == device.id }
        ) {
            
            devices[index] = device
            
        } else {
            
            devices.append(device)
        }
        
        print("""
        -------- BLE Device --------
        Name: \(device.name)
        UUID: \(device.id)
        RSSI: \(device.rssi)
        Connectable: \(device.isConnectable)
        ----------------------------
        """)
    }
    
    // MARK: - Connection Successful
    
    func centralManager(
        _ central: CBCentralManager,
        didConnect peripheral: CBPeripheral
    ) {
        guard activePeripheral?.identifier ==
                peripheral.identifier else {
            
            central.cancelPeripheralConnection(peripheral)
            return
        }
        
        if devices.first(where: {
            $0.id == peripheral.identifier
        })?.connectionState == .disconnecting {
            
            central.cancelPeripheralConnection(peripheral)
            return
        }
        
        connectionTimeout?.cancel()
        connectionTimeout = nil
        
        updateConnectionState(
            for: peripheral.identifier,
            state: .connected
        )
        
        print("[BLE] Connected Successfully")
        print("[BLE] Name: \(peripheral.name ?? "Unknown")")
        print("[BLE] UUID: \(peripheral.identifier)")
        
        services.removeAll()
        
        peripheral.delegate = self
        
        print("[BLE] Discovering services...")
        
        peripheral.discoverServices(nil)
    }
    
    func setLED(isOn: Bool) {

        // 1. Check active connection
        guard let peripheral = activePeripheral,
              peripheral.state == .connected else {

            errorMessage = "Device is not connected"
            return
        }

        // 2. Check characteristic availability
        guard let characteristic = ledCharacteristic else {

            errorMessage = "LED characteristic not found"
            return
        }

        // 3. Check write support
        guard characteristic.properties.contains(.write) else {

            errorMessage = "LED does not support write"
            return
        }

        // 4. Convert Boolean into BLE byte
        let value: UInt8 = isOn ? 1 : 0

        // 5. Convert byte into Data
        let data = Data([value])

        // 6. Send command
        peripheral.writeValue(
            data,
            for: characteristic,
            type: .withResponse
        )

        print("[BLE] Sending LED command: \(value)")
    }

    
    // MARK: - Connection Failed
    
    func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral,
        error: Error?
    ) {
        
        guard activePeripheral?.identifier ==
                peripheral.identifier else {
            return
        }
        
        if errorMessage == nil {
            errorMessage =
            error?.localizedDescription
            ?? "Connection failed or cancelled"
        }
        
        updateConnectionState(
            for: peripheral.identifier,
            state: .failed
        )
        
        clearActiveConnection()
        
        print("[BLE] Failed: \(errorMessage ?? "")")
    }
    
    // MARK: - Device Disconnected
    
    func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: Error?
    ) {
        
        guard activePeripheral?.identifier ==
                peripheral.identifier else {
            return
        }
        
        if let error = error {
            errorMessage = error.localizedDescription
        }
        
        updateConnectionState(
            for: peripheral.identifier,
            state: .disconnected
        )
        
        clearActiveConnection()
        
        print("[BLE] Device disconnected")
    }
}
extension BluetoothManager: CBPeripheralDelegate {
    
    func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverServices error: Error?
    ) {
        
        if let error = error {
            print("[BLE] Service discovery failed: \(error.localizedDescription)")
            return
        }
        
        guard let discoveredServices = peripheral.services else {
            print("[BLE] No services found")
            return
        }
        
        services = discoveredServices.map { service in
            
            BLEService(
                uuid: service.uuid.uuidString,
                name: service.uuid == BLEUUIDs.sensorService
                ? "BLEConnect Sensor Service"
                : service.uuid.uuidString,
                isPrimary: service.isPrimary
            )
        }
        
        print("[BLE] Total services: \(services.count)")
        
        for service in discoveredServices {
            
            print("[BLE] Service UUID: \(service.uuid.uuidString)")
            
            peripheral.discoverCharacteristics(
                nil,
                for: service
            )
        }
    }
    
    func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?
    ) {
        print("[BLE] CHARACTERISTIC CALLBACK TRIGGERED")
        print("[BLE] Parent Service: \(service.uuid)")
        
        // 1. Check discovery error
        if let error = error {
            print("[BLE] Characteristic discovery failed: \(error.localizedDescription)")
            return
        }
        
        // 2. Get all characteristics
        guard let characteristics = service.characteristics else {
            print("[BLE] No characteristics found")
            return
        }
        
        print("[BLE] Total Characteristics: \(characteristics.count)")
        
        // 3. Convert CoreBluetooth objects to UI models
        let models = characteristics.map { characteristic in
            BLECharacteristic(
                uuid: characteristic.uuid.uuidString,
                name: characteristicName(characteristic.uuid),
                properties: propertyNames(characteristic.properties)
            )
        }
        
        // 4. Update services array
        if let index = services.firstIndex(where: {
            $0.uuid == service.uuid.uuidString
        }) {
            services[index].characteristics = models
        }
        
        // 5. Print discovered characteristics
        for characteristic in models {
            print("[BLE] Characteristic: \(characteristic.name)")
            print("[BLE] UUID: \(characteristic.uuid)")
            print("[BLE] Properties: \(characteristic.properties)")
        }
        if service.uuid == BLEUUIDs.sensorService {

            ledCharacteristic = characteristics.first {
                $0.uuid == BLEUUIDs.ledControl
            }

            if ledCharacteristic != nil {
                print("[BLE] LED Characteristic Ready")
            }
        }
        // 6. Required sensor UUIDs
        let targetUUIDs: [CBUUID] = [
            BLEUUIDs.temperature,
            BLEUUIDs.battery,
            BLEUUIDs.ledControl
        ]
        
        // 7. Avoid duplicate read requests
        var requestedUUIDs = Set<CBUUID>()
        
        // 8. Read characteristic values
        for characteristic in characteristics {
            
            guard targetUUIDs.contains(characteristic.uuid) else {
                continue
            }
            
            guard characteristic.properties.contains(.read) else {
                continue
            }
            
            guard requestedUUIDs.insert(characteristic.uuid).inserted else {
                continue
            }
            
            print("[BLE] Reading: \(characteristic.uuid)")
            
            peripheral.readValue(for: characteristic)
        }
    }
    
   
    func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        
        // MARK: - Validate active connection
        
        guard activePeripheral?.identifier ==
                peripheral.identifier,
              peripheral.state == .connected else {
            return
        }
        
        // MARK: - Error handling
        
        if let error = error {
            
            errorMessage = error.localizedDescription
            
            print("[BLE] Read Error: \(error.localizedDescription)")
            return
        }
        
        // MARK: - Validate received data
        
        guard let data = characteristic.value else {
            
            print("[BLE] No data received")
            return
        }
        
        print("[BLE] Raw Bytes: \(Array(data))")
        
        // MARK: - Decode payload
        
        guard let value = decodeSensorValue(data) else {
            
            print("[BLE] Invalid sensor payload")
            return
        }
        
        // MARK: - Update sensor model
        
        switch characteristic.uuid {
            
        case BLEUUIDs.temperature:
            
            sensorData.temperature = Int(value)
            
            print("[BLE] Temperature: \(value) °C")
            
        case BLEUUIDs.battery:
            
            guard value <= 100 else {
                print("[BLE] Invalid battery percentage")
                return
            }
            
            sensorData.batteryLevel = Int(value)
            
            print("[BLE] Battery: \(value)%")
            
        case BLEUUIDs.ledControl:
            
            guard value == 0 || value == 1 else {
                print("[BLE] Invalid LED state")
                return
            }
            
            sensorData.isLEDOn = value == 1
            
            print("[BLE] LED: \(value == 1 ? "ON" : "OFF")")
            
        default:
            
            print("[BLE] Unknown characteristic")
        }
        
        print("[BLE] Sensor data updated")
    }

    
    func peripheral(
        _ peripheral: CBPeripheral,
        didWriteValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {

        if let error = error {

            errorMessage = error.localizedDescription

            print("[BLE] Write Failed: \(error.localizedDescription)")
            return
        }

        print("[BLE] Write Successful")
        print("[BLE] UUID: \(characteristic.uuid)")

        // Read updated value for verification
        if characteristic.properties.contains(.read) {

            peripheral.readValue(for: characteristic)

            print("[BLE] Verifying updated value")
        }
    }

}
private extension BluetoothManager {
    
    func characteristicName(_ uuid: CBUUID) -> String {
        
        switch uuid {
            
        case BLEUUIDs.temperature:
            return "Temperature"
            
        case BLEUUIDs.battery:
            return "Battery"
            
        case BLEUUIDs.ledControl:
            return "LED Control"
            
        default:
            return uuid.uuidString
        }
    }
    
    func propertyNames(
        _ properties: CBCharacteristicProperties
    ) -> [String] {
        
        var names: [String] = []
        
        if properties.contains(.read) {
            names.append("Read")
        }
        
        if properties.contains(.write) {
            names.append("Write")
        }
        
        if properties.contains(.writeWithoutResponse) {
            names.append("Write Without Response")
        }
        
        if properties.contains(.notify) {
            names.append("Notify")
        }
        
        if properties.contains(.indicate) {
            names.append("Indicate")
        }
        
        return names
    }
    
    func decodeSensorValue(_ data: Data) -> UInt8? {

        // 1. Handle single-byte binary data
        if data.count == 1 {
            return data.first
        }

        // 2. Handle two-character ASCII HEX data
        if data.count == 2,
           let text = String(data: data, encoding: .utf8),
           text.utf8.allSatisfy({
               (48...57).contains($0) ||
               (65...70).contains($0) ||
               (97...102).contains($0)
           }),
           let value = UInt8(text, radix: 16) {

            print("[BLE] ASCII HEX: \(text)")
            print("[BLE] Decoded Value: \(value)")

            return value
        }

        // 3. Reject unsupported payloads
        return nil
    }

}
