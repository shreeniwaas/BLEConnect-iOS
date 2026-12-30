
import Foundation
import Combine

final class BLEViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var devices: [BLEDevice] = []
    @Published private(set) var bluetoothState = "Unknown"
    @Published private(set) var isScanning = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var services: [BLEService] = []
    @Published private(set) var sensorData = BLESensorData()
    // MARK: - Private Properties

    private let bluetoothManager: BluetoothManager
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init(
        bluetoothManager: BluetoothManager = BluetoothManager()
    ) {
        self.bluetoothManager = bluetoothManager

        bindBluetoothManager()
    }

    // MARK: - Combine Bindings

    private func bindBluetoothManager() {

        bluetoothManager.$devices
            .receive(on: DispatchQueue.main)
            .sink { [weak self] devices in

                self?.devices = devices.sorted {
                    $0.rssi > $1.rssi
                }
            }
            .store(in: &cancellables)

        bluetoothManager.$bluetoothState
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in

                self?.bluetoothState = state
            }
            .store(in: &cancellables)

        bluetoothManager.$isScanning
            .receive(on: DispatchQueue.main)
            .sink { [weak self] scanning in

                self?.isScanning = scanning
            }
            .store(in: &cancellables)

        bluetoothManager.$errorMessage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in

                self?.errorMessage = error
            }
            .store(in: &cancellables)

        bluetoothManager.$services
            .receive(on: DispatchQueue.main)
            .sink { [weak self] services in

                self?.services = services

                print("[ViewModel] Services Updated: \(services.count)")

                for service in services {
                    print("[ViewModel] Service: \(service.uuid)")
                    print("[ViewModel] Characteristics: \(service.characteristics.count)")
                }
            }
            .store(in: &cancellables)
        bluetoothManager.$sensorData
            .receive(on: DispatchQueue.main)
            .sink { [weak self] data in

                self?.sensorData = data

                print("[ViewModel] Sensor Data Updated")
            }
            .store(in: &cancellables)
    }

    // MARK: - Connection State

    var hasActiveConnection: Bool {

        devices.contains {

            $0.connectionState == .connecting ||
            $0.connectionState == .connected ||
            $0.connectionState == .disconnecting
        }
    }

    // MARK: - User Actions

    func startScanning() {
        bluetoothManager.startScanning()
    }

    func stopScanning() {
        bluetoothManager.stopScanning()
    }

    func connect(to device: BLEDevice) {
        bluetoothManager.connect(to: device)
    }

    func disconnect() {
        bluetoothManager.disconnect()
    }
    func turnLEDOn() {
        bluetoothManager.setLED(isOn: true)
    }

    func turnLEDOff() {
        bluetoothManager.setLED(isOn: false)
    }
}
