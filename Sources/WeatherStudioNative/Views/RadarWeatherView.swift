import MapKit
import SwiftUI

struct RadarWeatherView: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Radar")
                        .font(.title2.bold())

                    Text(store.radarStatusText)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    Task { await store.loadRadarFramesIfNeeded(force: true) }
                } label: {
                    Label("Refresh Radar", systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoadingRadar)
            }

            if let catalog = store.radarCatalog, let frame = store.selectedRadarFrame {
                RadarMapView(place: store.selectedPlace, catalog: catalog, frame: frame)
                    .frame(height: 500)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(.quaternary)
                    }

                RadarFrameStrip(catalog: catalog, selectedFrame: frame)
            } else {
                UnavailablePanel(
                    title: "Radar unavailable",
                    detail: store.isLoadingRadar ? "Loading radar frames" : store.radarStatusText,
                    symbolName: "dot.radiowaves.left.and.right"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: 1240, alignment: .topLeading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(18)
    }
}

private struct RadarFrameStrip: View {
    @EnvironmentObject private var store: WeatherStore
    var catalog: RadarCatalog
    var selectedFrame: RadarFrame

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(catalog.frames) { frame in
                    Button {
                        store.selectRadarFrame(frame)
                    } label: {
                        Text(WeatherFormatters.radarFrameLabel(frame))
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(minWidth: 72)
                    }
                    .buttonStyle(.bordered)
                    .tint(frame.id == selectedFrame.id ? .accentColor : .secondary)
                }
            }
            .padding(.bottom, 2)
        }
    }
}

struct RadarMapView: NSViewRepresentable {
    var place: WeatherPlace
    var catalog: RadarCatalog
    var frame: RadarFrame

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsCompass = true
        mapView.showsScale = true
        mapView.pointOfInterestFilter = .includingAll
        return mapView
    }

    func updateNSView(_ mapView: MKMapView, context: Context) {
        if context.coordinator.currentPlaceID != place.id {
            let center = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
            let span = MKCoordinateSpan(latitudeDelta: 5.6, longitudeDelta: 5.6)
            mapView.setRegion(MKCoordinateRegion(center: center, span: span), animated: true)
            context.coordinator.currentPlaceID = place.id
        }

        guard context.coordinator.currentFrameID != frame.id else { return }

        if let currentOverlay = context.coordinator.currentOverlay {
            mapView.removeOverlay(currentOverlay)
        }

        let overlay = RainViewerTileOverlay(host: catalog.host, frame: frame)
        mapView.addOverlay(overlay, level: .aboveLabels)
        context.coordinator.currentOverlay = overlay
        context.coordinator.currentFrameID = frame.id
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var currentOverlay: MKTileOverlay?
        var currentFrameID: String?
        var currentPlaceID: String?

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            guard let tileOverlay = overlay as? MKTileOverlay else {
                return MKOverlayRenderer(overlay: overlay)
            }

            let renderer = MKTileOverlayRenderer(tileOverlay: tileOverlay)
            renderer.alpha = 0.76
            return renderer
        }
    }
}

final class RainViewerTileOverlay: MKTileOverlay {
    private let host: String
    private let framePath: String

    init(host: String, frame: RadarFrame) {
        self.host = host
        framePath = frame.path
        super.init(urlTemplate: nil)
        canReplaceMapContent = false
        tileSize = CGSize(width: 512, height: 512)
        minimumZ = 0
        maximumZ = 9
    }

    override func url(forTilePath path: MKTileOverlayPath) -> URL {
        let tileURL = "\(host)\(framePath)/512/\(path.z)/\(path.x)/\(path.y)/2/1_1.png"
        return URL(string: tileURL)!
    }
}
