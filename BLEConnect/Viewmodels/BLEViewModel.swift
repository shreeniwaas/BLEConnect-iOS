//
//  BLEViewModel.swift
//  BLEConnect
//
//  Created by Southern  on 15/12/26.
//



import Foundation
import Combine

final class BLEViewModel: ObservableObject {

    @Published private(set) var devices: [BLEDevice] = []
    @Published private(set) var bluetoothState = "Unknown"
    @Published private(set) var isScanning = false
    @Published private(set) var errorMessage: String?

    private let bluetoothManager: BluetoothManager

    private var cancellables = Set<AnyCancellable>()

    init(
        bluetoothManager: BluetoothManager = BluetoothManager()
    ) {

        self.bluetoothManager = bluetoothManager

        bindBluetoothManager()
    }

    private func bindBluetoothManager() {

        bluetoothManager.$devices
            .sink { [weak self] devices in

                self?.devices = devices.sorted {
                    $0.rssi > $1.rssi
                }
            }
            .store(in: &cancellables)

        bluetoothManager.$bluetoothState
            .sink { [weak self] state in

                self?.bluetoothState = state
            }
            .store(in: &cancellables)

        bluetoothManager.$isScanning
            .sink { [weak self] scanning in

                self?.isScanning = scanning
            }
            .store(in: &cancellables)

        bluetoothManager.$errorMessage
            .sink { [weak self] error in

                self?.errorMessage = error
            }
            .store(in: &cancellables)
    }

    var hasActiveConnection: Bool {

        devices.contains {
            $0.connectionState == .connecting ||
            $0.connectionState == .connected ||
            $0.connectionState == .disconnecting
        }
    }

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
}
