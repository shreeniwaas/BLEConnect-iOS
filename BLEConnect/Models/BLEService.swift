//
//  BLEService.swift
//  BLEConnect
//
//  Created by Southern  on 17/12/26.
//

import Foundation

struct BLEService: Identifiable {

    let id = UUID()

    let uuid: String

    let name: String

    let isPrimary: Bool

    var characteristics: [BLECharacteristic] = []
}
