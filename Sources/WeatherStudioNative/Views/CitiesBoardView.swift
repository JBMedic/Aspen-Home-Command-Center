import SwiftUI

struct CitiesBoardView: View {
    @EnvironmentObject private var store: WeatherStore

    private let columns = [
        GridItem(.adaptive(minimum: 210), spacing: 10)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Multi-City Board")
                            .font(.title2.bold())

                        Text("\(store.worldSnapshots.count) cities · \(store.unit.title)")
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        Task { await store.loadWorldBoard() }
                    } label: {
                        Label("Refresh Cities", systemImage: "arrow.clockwise")
                    }
                    .disabled(store.isLoadingWorld)
                }

                if store.worldSnapshots.isEmpty {
                    UnavailablePanel(
                        title: "City board unavailable",
                        detail: store.isLoadingWorld ? "Loading cities" : "No city data loaded",
                        symbolName: "building.2.crop.circle"
                    )
                    .frame(maxWidth: .infinity, minHeight: 360)
                } else {
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                        ForEach(store.worldSnapshots) { snapshot in
                            CitySnapshotCard(snapshot: snapshot)
                        }
                    }
                }
            }
            .frame(maxWidth: 1240, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(18)
        }
    }
}

private struct CitySnapshotCard: View {
    @EnvironmentObject private var store: WeatherStore
    var snapshot: WorldWeatherSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(snapshot.place.displayName)
                        .font(.headline)
                        .lineLimit(1)

                    Text(snapshot.place.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: snapshot.condition.symbolName)
                    .symbolRenderingMode(.hierarchical)
                    .font(.title2)
                    .foregroundStyle(snapshot.condition.theme.accentColor)
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(snapshot.temperatureLabel)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .monospacedDigit()

                Text(snapshot.condition.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            VStack(spacing: 8) {
                SnapshotMetric(label: "Feels", value: snapshot.feelsLikeLabel)
                SnapshotMetric(label: "Rain", value: snapshot.rainChanceLabel)
                SnapshotMetric(label: "Wind", value: snapshot.windLabel)
                SnapshotMetric(label: "Comfort", value: "\(snapshot.comfortScore)")
            }

            HStack {
                Button {
                    Task { await store.load(place: snapshot.place) }
                } label: {
                    Label("Open", systemImage: "arrow.up.right.circle")
                }

                Spacer()

                Button {
                    store.save(place: snapshot.place)
                    Task { await store.loadWorldBoard() }
                } label: {
                    Label("Save", systemImage: "bookmark")
                }
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.bordered)
        }
        .padding(14)
        .frame(minHeight: 210, alignment: .topLeading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct SnapshotMetric: View {
    var label: String
    var value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .font(.caption)
    }
}
