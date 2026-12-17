
import Foundation
import CoreBluetooth
import Combine

final class BluetoothManager: NSObject, ObservableObject {

    @Published private(set) var devices: [BLEDevice] = []
    @Published private(set) var bluetoothState = "Unknown"
    @Published private(set) var isScanning = false
    @Published private(set) var errorMessage: String?

    private var centralManager: CBCentralManager!

    private var discoveredPeripherals: [UUID: CBPeripheral] = [:]

    private var activePeripheral: CBPeripheral?

    private var connectionTimeout: DispatchWorkItem?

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

        activePeripheral = nil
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

        print("""
        [BLE] Connected Successfully
        Name: \(peripheral.name ?? "Unknown")
        UUID: \(peripheral.identifier)
        """)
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
