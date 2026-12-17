
# BLEConnect iOS

A native iOS Bluetooth Low Energy (BLE) application
built using SwiftUI, CoreBluetooth, Combine, and MVVM.

## Technologies

- Swift
- SwiftUI
- CoreBluetooth
- Combine
- MVVM Architecture

## Features

- Bluetooth state management
- BLE peripheral discovery
- Device name and UUID identification
- RSSI signal strength
- Connectable device identification
- Device connection and disconnection
- Connection timeout handling

## Architecture

View → ViewModel → BluetoothManager → CoreBluetooth

## Real Device Testing

- Physical iPhone
- Samsung Galaxy J2 Core
- nRF Connect for Android

BLE discovery and connection have been successfully
verified on physical devices.

## Roadmap

- [x] BLE Scanning
- [x] Connection and Disconnection
- [ ] GATT Service Discovery
- [ ] Characteristic Discovery
- [ ] Read and Write Operations
- [ ] Real-time Notifications
- [ ] Automatic Reconnection
- [ ] Reusable BLE SDK
- [ ] Swift Package Manager
- [ ] Unit Testing
- [ ] GitHub Actions CI/CD

## Getting Started

1. Clone the repository.
2. Open BLEConnect.xcodeproj in Xcode.
3. Configure your development signing team.
4. Connect a physical iPhone.
5. Build and run the application.
6. Grant Bluetooth permission.
7. Scan for BLE peripherals.

## Author

Srinivas Katta
iOS & Flutter Developer

## Project Status

Actively under development.
