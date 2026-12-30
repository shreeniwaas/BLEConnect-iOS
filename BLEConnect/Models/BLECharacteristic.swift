//
//  BLECharacteristic.swift
//  BLEConnect
//
//  Created by Southern  on 17/12/26.
//

import Foundation

struct BLECharacteristic: Identifiable {

    let id = UUID()

    let uuid: String

    let name: String

    let properties: [String]
}
