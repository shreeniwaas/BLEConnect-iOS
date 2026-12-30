//
//  DeviceListView.swift
//  BLEConnect
//
//  Created by Southern  on 16/12/26.
//


import SwiftUI

struct DeviceListView: View {
    
    @StateObject private var viewModel = BLEViewModel()
    
    var body: some View {
        
        NavigationStack {
            
            VStack(spacing: 16) {
                
                bluetoothStatusView
                
                if viewModel.isScanning {
                    
                    HStack {
                        ProgressView()
                        Text("Scanning nearby devices...")
                    }
                }
                
                if let error = viewModel.errorMessage {
                    
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }
                
                if viewModel.devices.isEmpty {
                    
                    Spacer()
                    
                    Image(
                        systemName:
                            "antenna.radiowaves.left.and.right"
                    )
                    .font(.system(size: 50))
                    .foregroundStyle(.gray)
                    
                    Text("No BLE devices found")
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                } else {
                    
                    List(viewModel.devices) { device in
                        
                        deviceRow(device)
                    }
                    .listStyle(.plain)
                }
                
                scanButton
                HStack(spacing: 16) {
                    
                    Button("LED ON") {
                        viewModel.turnLEDOn()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    
                    Button("LED OFF") {
                        viewModel.turnLEDOff()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
                .disabled(
                    !viewModel.devices.contains {
                        $0.connectionState == .connected
                    }
                )
                .padding()
                if viewModel.devices.contains(where: {
                    $0.connectionState == .connected
                }) {
                    
                    SensorDashboardView(viewModel: viewModel)
                }
            }
            .navigationTitle("BLE Connect") //8885359003
        }
    }
    
    // MARK: - Bluetooth Status
    
    private var bluetoothStatusView: some View {
        
        HStack {
            
            Image(
                systemName:
                    "antenna.radiowaves.left.and.right"
            )
            .foregroundStyle(.blue)
            
            Text(viewModel.bluetoothState)
                .font(.headline)
            
            Spacer()
            
            Text("\(viewModel.devices.count) Devices")
                .font(.caption)
        }
        .padding()
    }
    
    // MARK: - Device Row
    
    private func deviceRow(
        _ device: BLEDevice
    ) -> some View {
        
        HStack(spacing: 12) {
            
            Image(systemName: "antenna.radiowaves.left.and.right")
                .foregroundStyle(.blue)
            
            VStack(alignment: .leading, spacing: 6) {
                
                Text(device.name)
                    .font(.headline)
                
                Text("RSSI: \(device.rssi) dBm")
                    .font(.caption)
                
                Text(
                    device.isConnectable
                    ? "Connectable"
                    : "Not Connectable"
                )
                .font(.caption)
                .foregroundStyle(
                    device.isConnectable
                    ? Color.green
                    : Color.gray
                )
                
                Text(device.connectionState.rawValue)
                    .font(.caption)
                    .foregroundStyle(
                        device.connectionState == .connected
                        ? Color.green
                        : Color.secondary
                    )
                
                Text(device.id.uuidString)
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            connectionButton(device)
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - Connection Button
    
    @ViewBuilder
    private func connectionButton(
        _ device: BLEDevice
    ) -> some View {
        
        switch device.connectionState {
            
        case .connected:
            
            Button("Disconnect") {
                
                viewModel.disconnect()
            }
            .tint(.red)
            .buttonStyle(.bordered)
            
        case .connecting:
            
            VStack {
                
                ProgressView()
                
                Button("Cancel") {
                    viewModel.disconnect()
                }
                .font(.caption)
            }
            .buttonStyle(.borderless)
            
        case .disconnecting:
            
            ProgressView()
            
        case .disconnected, .failed:
            
            Button("Connect") {
                
                viewModel.connect(to: device)
            }
            .buttonStyle(.borderedProminent)
            .disabled(
                !device.isConnectable ||
                viewModel.hasActiveConnection ||
                viewModel.bluetoothState != "Bluetooth ON"
            )
        }
    }
    
    // MARK: - Scan Button
    
    private var scanButton: some View {
        
        Button {
            
            if viewModel.isScanning {
                
                viewModel.stopScanning()
                
            } else {
                
                viewModel.startScanning()
            }
            
        } label: {
            
            Text(
                viewModel.isScanning
                ? "Stop Scanning"
                : "Scan Devices"
            )
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .foregroundStyle(.white)
            .background(
                viewModel.isScanning
                ? Color.red
                : Color.blue
            )
            .cornerRadius(12)
        }
        .disabled(
            viewModel.bluetoothState != "Bluetooth ON" ||
            viewModel.hasActiveConnection
        )
        .padding()
    }
}
