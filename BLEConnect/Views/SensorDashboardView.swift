
import SwiftUI

struct SensorDashboardView: View {

    @ObservedObject var viewModel: BLEViewModel

    var body: some View {

        VStack(alignment: .leading, spacing: 16) {

            Text("Sensor Dashboard")
                .font(.title2)
                .fontWeight(.bold)

            HStack(spacing: 12) {

                sensorCard(
                    title: "Temperature",
                    value: viewModel.sensorData.temperature
                        .map { "\($0)°C" } ?? "--",
                    icon: "thermometer",
                    color: .orange
                )

                sensorCard(
                    title: "Battery",
                    value: viewModel.sensorData.batteryLevel
                        .map { "\($0)%" } ?? "--",
                    icon: "battery.100",
                    color: .green
                )
            }

            sensorCard(
                title: "LED Status",
                value: viewModel.sensorData.isLEDOn
                    .map { $0 ? "ON" : "OFF" } ?? "--",
                icon: viewModel.sensorData.isLEDOn == true
                    ? "lightbulb.fill"
                    : "lightbulb",
                color: .yellow
            )
        }
        .padding()
    }

    private func sensorCard(
        title: String,
        value: String,
        icon: String,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Image(systemName: icon)
                .font(.title)
                .foregroundStyle(color)

            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.title)
                .fontWeight(.bold)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding()
        .background(
            Color(.secondarySystemBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }
}
