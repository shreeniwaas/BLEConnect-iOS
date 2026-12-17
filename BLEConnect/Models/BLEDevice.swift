//
//  BLEDevice.swift
//  BLEConnect
//
//  Created by Southern  on 15/12/26.
//

import Foundation

enum BLEConnectionState: String {
    case disconnected = "Disconnected"
    case connecting = "Connecting"
    case connected = "Connected"
    case disconnecting = "Disconnecting"
    case failed = "Failed"
}

struct BLEDevice: Identifiable {

    let id: UUID
    let name: String
    let rssi: Int
    let isConnectable: Bool

    var connectionState: BLEConnectionState = .disconnected
}
