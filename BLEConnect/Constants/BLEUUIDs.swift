//
//  BLEUUIDs.swift
//  BLEConnect
//
//  Created by Southern  on 22/12/26.
//

import Foundation
import CoreBluetooth

enum BLEUUIDs {

    static let sensorService = CBUUID(
        string: "12345678-1234-5678-1234-56789ABCDEF0"
    )

    static let temperature = CBUUID(
        string: "12345678-1234-5678-1234-56789ABCDEF1"
    )

    static let battery = CBUUID(
        string: "12345678-1234-5678-1234-56789ABCDEF2"
    )

    static let ledControl = CBUUID(
        string: "12345678-1234-5678-1234-56789ABCDEF3"
    )
}
