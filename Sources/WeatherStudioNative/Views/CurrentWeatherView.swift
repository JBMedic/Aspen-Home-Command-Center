import SwiftUI

struct CurrentWeatherView: View {
    var place: WeatherPlace
    var forecast: ForecastResponse
    var unit: TemperatureUnit
    var appTheme: AppDisplayTheme = .regular

    private var current: CurrentWeather { forecast.current }
    private var condition: WeatherCondition { forecast.currentCondition }
    private var currentHour: HourlyForecastEntry? { forecast.hourlyEntries(limit: 1).first }
    private var today: DailyForecastEntry? { forecast.dailyEntries().first }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 22) {
                currentStack

                Spacer(minLength: 8)

                AnimatedWeatherSceneView(
                    condition: condition,
                    current: current,
                    currentHour: currentHour,
                    today: today,
                    unit: unit,
                    appTheme: appTheme
                )
                .frame(width: 420, height: 260)
            }

            VStack(alignment: .leading, spacing: 18) {
                currentStack

                AnimatedWeatherSceneView(
                    condition: condition,
                    current: current,
                    currentHour: currentHour,
                    today: today,
                    unit: unit,
                    appTheme: appTheme
                )
                .frame(maxWidth: .infinity, minHeight: 240, maxHeight: 275)
            }
        }
        .padding(22)
        .background(heroBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }

    private var currentStack: some View {
        VStack(alignment: .leading, spacing: 16) {
            statusStrip

            VStack(alignment: .leading, spacing: 5) {
                Text(place.displayName)
                    .font(.system(size: 43, weight: .bold, design: appTheme == .military ? .monospaced : .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(place.subtitle)
                    .foregroundStyle(.secondary)
                    .font(.headline)
                    .lineLimit(1)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(WeatherFormatters.rounded(current.temperature))
                    .font(.system(size: 92, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))
                    .contentTransition(.numericText())
                    .shadow(color: accent.opacity(0.24), radius: 18, y: 8)

                Text(unit.symbol)
                    .font(.title3.bold())
                    .foregroundStyle(accent)
            }

            HStack(spacing: 10) {
                Image(systemName: condition.symbolName)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(accent)
                    .font(.title3)

                Text(condition.title)
                    .font(.headline.weight(.semibold))

                Text("Feels like \(WeatherFormatters.rounded(current.apparentTemperature))\(unit.symbol)")
                    .foregroundStyle(.secondary)
                    .font(.callout)
            }

            LazyVGrid(columns: metricColumns, alignment: .leading, spacing: 9) {
                ForEach(heroMetrics) { metric in
                    HeroMetricView(metric: metric, appTheme: appTheme, accent: accent)
                }
            }
            .frame(maxWidth: 610, alignment: .leading)
        }
    }

    private var heroBackground: AnyShapeStyle {
        appTheme == .military ? AnyShapeStyle(Color.black.opacity(0.34)) : AnyShapeStyle(.regularMaterial)
    }

    private var accent: Color {
        appTheme == .military ? appTheme.accentColor : condition.theme.accentColor
    }

    private var metricColumns: [GridItem] {
        [
            GridItem(.adaptive(minimum: 128), spacing: 9)
        ]
    }

    private var statusStrip: some View {
        HStack(spacing: 8) {
            HeroStatusBadge(title: appTheme == .military ? "LIVE METAR" : "Live", symbolName: "dot.radiowaves.left.and.right", accent: accent)
            HeroStatusBadge(title: "Updated \(WeatherFormatters.timeLabel(fromDateTime: current.time))", symbolName: "clock", accent: accent)

            if current.isDay == 0 {
                HeroStatusBadge(title: "Night Ops", symbolName: "moon.stars.fill", accent: accent)
            }
        }
    }

    private var heroMetrics: [HeroMetric] {
        let rainChance = currentHour?.precipitationProbability ?? 0
        let uvIndex = currentHour?.uvIndex ?? today?.uvIndexMax ?? 0
        let todayRange = today.map {
            "\(WeatherFormatters.rounded($0.temperatureMax))° / \(WeatherFormatters.rounded($0.temperatureMin))°"
        } ?? "--"
        let sunrise = today.map { WeatherFormatters.compactTimeLabel(fromDateTime: $0.sunrise) } ?? "--"
        let sunset = today.map { WeatherFormatters.compactTimeLabel(fromDateTime: $0.sunset) } ?? "--"

        return [
            HeroMetric(title: "Rain Chance", value: "\(WeatherFormatters.rounded(rainChance))%", detail: "This hour", symbolName: "cloud.rain.fill"),
            HeroMetric(title: "Wind", value: "\(WeatherFormatters.rounded(current.windSpeed)) \(unit.windDisplayUnit)", detail: "Gusts \(WeatherFormatters.rounded(current.windGusts))", symbolName: "wind"),
            HeroMetric(title: "Humidity", value: "\(WeatherFormatters.rounded(current.relativeHumidity))%", detail: "Dew \(WeatherFormatters.rounded(currentHour?.dewPoint ?? current.apparentTemperature))\(unit.symbol)", symbolName: "humidity.fill"),
            HeroMetric(title: "Today", value: todayRange, detail: "High / low", symbolName: "thermometer.sun.fill"),
            HeroMetric(title: "Pressure", value: "\(WeatherFormatters.rounded(current.pressure)) hPa", detail: "Surface \(WeatherFormatters.rounded(current.surfacePressure))", symbolName: "gauge.with.dots.needle.67percent"),
            HeroMetric(title: "UV / Sun", value: WeatherFormatters.rounded(uvIndex), detail: "\(sunrise) / \(sunset)", symbolName: "sun.max.fill")
        ]
    }
}

private struct HeroStatusBadge: View {
    var title: String
    var symbolName: String
    var accent: Color

    var body: some View {
        Label(title, systemImage: symbolName)
            .font(.caption.weight(.bold))
            .foregroundStyle(accent)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(accent.opacity(0.12), in: Capsule())
            .overlay {
                Capsule()
                    .stroke(accent.opacity(0.22))
            }
    }
}

private struct HeroMetric: Identifiable {
    var id: String { title }
    var title: String
    var value: String
    var detail: String
    var symbolName: String
}

private struct HeroMetricView: View {
    var metric: HeroMetric
    var appTheme: AppDisplayTheme
    var accent: Color

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: metric.symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(accent)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 2) {
                Text(metric.title)
                    .font(appTheme == .military ? .caption2.monospaced().weight(.bold) : .caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(metric.value)
                    .font(appTheme == .military ? .callout.monospaced().weight(.bold) : .callout.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(metric.detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
        }
        .padding(10)
        .frame(minHeight: 72, alignment: .topLeading)
        .background(.black.opacity(appTheme == .military ? 0.22 : 0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(accent.opacity(appTheme == .military ? 0.24 : 0.12))
        }
    }
}

struct AnimatedWeatherSceneView: View {
    @EnvironmentObject private var store: WeatherStore

    var condition: WeatherCondition
    var current: CurrentWeather
    var currentHour: HourlyForecastEntry?
    var today: DailyForecastEntry?
    var unit: TemperatureUnit
    var appTheme: AppDisplayTheme

    var body: some View {
        let interval: TimeInterval = store.stabilityModeEnabled ? 60 : 12

        TimelineView(.periodic(from: .now, by: interval)) { timeline in
            let time = store.stabilityModeEnabled ? 0 : timeline.date.timeIntervalSinceReferenceDate

            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: sceneColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(alignment: .topLeading) {
                        sceneGlow(time: time)
                    }

                GeometryReader { proxy in
                    let size = proxy.size

                    driftingClouds(size: size, time: time)
                    celestialBody(size: size, time: time)
                    conditionSymbol(size: size, time: time)
                    atmosphereLayer(size: size, time: time)

                    HorizonShape(phase: CGFloat(time.truncatingRemainder(dividingBy: 8)) / 8)
                        .fill(.black.opacity(condition.theme == .night ? 0.30 : 0.18))
                        .frame(height: 110)
                        .position(x: size.width / 2, y: size.height - 26)

                    sceneStats(size: size)
                }
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(.white.opacity(0.16))
            }
        }
    }

    private var sceneColors: [Color] {
        if appTheme == .military {
            return [
                Color(red: 0.01, green: 0.09, blue: 0.04),
                Color(red: 0.02, green: 0.20, blue: 0.09),
                Color(red: 0.03, green: 0.12, blue: 0.08)
            ]
        }

        return condition.theme.gradientColors
    }

    private var accent: Color {
        appTheme == .military ? appTheme.accentColor : condition.theme.accentColor
    }

    private func sceneGlow(time: TimeInterval) -> some View {
        let pulse = 0.35 + 0.18 * sin(time * 1.2)

        return Circle()
            .fill(accent.opacity(pulse))
            .blur(radius: 34)
            .frame(width: 145, height: 145)
            .offset(x: -38 + CGFloat(sin(time * 0.4)) * 12, y: -44)
    }

    @ViewBuilder
    private func celestialBody(size: CGSize, time: TimeInterval) -> some View {
        let bob = CGFloat(sin(time * 0.65)) * 9
        let bodyColor = condition.theme == .night || current.isDay == 0 ? Color.white.opacity(0.92) : Color.yellow.opacity(0.9)

        Circle()
            .fill(bodyColor)
            .frame(width: 90, height: 90)
            .position(x: size.width * 0.76, y: size.height * 0.27 + bob)
            .shadow(color: bodyColor.opacity(0.42), radius: 36)

        if condition.theme == .night || current.isDay == 0 {
            Circle()
                .fill(sceneColors.last ?? .black)
                .frame(width: 74, height: 74)
                .position(x: size.width * 0.72, y: size.height * 0.23 + bob)
        }
    }

    @ViewBuilder
    private func conditionSymbol(size: CGSize, time: TimeInterval) -> some View {
        let reduceMotion = store.stabilityModeEnabled
        let float = reduceMotion ? CGFloat.zero : CGFloat(sin(time * 0.9)) * 7
        let rotation = reduceMotion ? 0 : (condition.theme == .storm ? sin(time * 4) * 2.2 : sin(time * 0.45) * 3)

        Image(systemName: condition.symbolName)
            .symbolRenderingMode(.hierarchical)
            .font(.system(size: 78, weight: .bold))
            .foregroundStyle(.white.opacity(0.96))
            .shadow(color: .black.opacity(0.22), radius: 18, y: 10)
            .rotationEffect(.degrees(rotation))
            .position(x: size.width * 0.42, y: size.height * 0.39 + float)
            .animation(reduceMotion ? nil : .easeInOut(duration: 1.8), value: float)

        if !reduceMotion && condition.theme == .storm && sin(time * 7) > 0.72 {
            LightningShape()
                .fill(Color.yellow.opacity(0.92))
                .frame(width: 42, height: 84)
                .position(x: size.width * 0.56, y: size.height * 0.42)
                .shadow(color: .yellow.opacity(0.7), radius: 20)
        }
    }

    @ViewBuilder
    private func driftingClouds(size: CGSize, time: TimeInterval) -> some View {
        if condition.theme == .cloudy || condition.theme == .rain || condition.theme == .storm || condition.theme == .snow || condition.theme == .fog {
            ForEach(0..<3, id: \.self) { index in
                CloudPuff()
                    .fill(.white.opacity(condition.theme == .storm ? 0.22 : 0.34))
                    .frame(width: 150 + CGFloat(index * 26), height: 62)
                    .position(
                        x: size.width * (0.16 + CGFloat(index) * 0.28) + CGFloat(sin(time * (0.18 + Double(index) * 0.05))) * 24,
                        y: size.height * (0.22 + CGFloat(index % 2) * 0.16)
                    )
            }
        }
    }

    @ViewBuilder
    private func atmosphereLayer(size: CGSize, time: TimeInterval) -> some View {
        if condition.theme == .rain || condition.theme == .storm {
            ForEach(0..<18, id: \.self) { index in
                let progress = (time * 0.72 + Double(index) * 0.19).truncatingRemainder(dividingBy: 1)
                Capsule()
                    .fill(Color.white.opacity(0.78))
                    .frame(width: 3, height: 26)
                    .rotationEffect(.degrees(16))
                    .position(
                        x: size.width * (0.08 + Double(index % 9) * 0.105),
                        y: size.height * (0.08 + progress * 0.76)
                    )
            }
        } else if condition.theme == .snow {
            ForEach(0..<22, id: \.self) { index in
                let progress = (time * 0.12 + Double(index) * 0.13).truncatingRemainder(dividingBy: 1)
                Circle()
                    .fill(Color.white.opacity(0.86))
                    .frame(width: index % 3 == 0 ? 7 : 5, height: index % 3 == 0 ? 7 : 5)
                    .position(
                        x: size.width * (0.10 + Double(index % 11) * 0.082) + CGFloat(sin(time + Double(index))) * 8,
                        y: size.height * (0.08 + progress * 0.82)
                    )
            }
        } else if condition.theme == .fog {
            ForEach(0..<5, id: \.self) { index in
                Capsule()
                    .fill(.white.opacity(0.18))
                    .frame(width: size.width * 0.62, height: 8)
                    .position(
                        x: size.width * (0.38 + CGFloat(sin(time * 0.18 + Double(index))) * 0.10),
                        y: size.height * (0.28 + CGFloat(index) * 0.10)
                    )
            }
        } else {
            ForEach(0..<7, id: \.self) { index in
                Image(systemName: index % 2 == 0 ? "sparkle" : "plus")
                    .font(.system(size: index % 2 == 0 ? 18 : 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.55 + 0.25 * sin(time + Double(index))))
                    .position(
                        x: size.width * (0.24 + Double(index % 4) * 0.15),
                        y: size.height * (0.18 + Double(index / 4) * 0.26)
                    )
            }
        }
    }

    @ViewBuilder
    private func sceneStats(size: CGSize) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                SceneStatPill(title: "Feels", value: "\(WeatherFormatters.rounded(current.apparentTemperature))\(unit.symbol)")
                SceneStatPill(title: "Rain", value: "\(WeatherFormatters.rounded(currentHour?.precipitationProbability ?? 0))%")
                SceneStatPill(title: "Wind", value: "\(WeatherFormatters.rounded(current.windSpeed))")
            }

            if let today {
                SceneStatPill(
                    title: "Sun",
                    value: "\(WeatherFormatters.compactTimeLabel(fromDateTime: today.sunrise))-\(WeatherFormatters.compactTimeLabel(fromDateTime: today.sunset))"
                )
                .frame(maxWidth: 180, alignment: .leading)
            }
        }
        .position(x: size.width * 0.31, y: size.height * 0.84)
    }
}

private struct SceneStatPill: View {
    var title: String
    var value: String

    var body: some View {
        HStack(spacing: 5) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.66))

            Text(value)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.black.opacity(0.24), in: Capsule())
    }
}

struct HorizonShape: Shape {
    var phase: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY + phase * 10))
        path.addCurve(
            to: CGPoint(x: rect.maxX * 0.45, y: rect.midY + 12 - phase * 8),
            control1: CGPoint(x: rect.maxX * 0.15, y: rect.minY + 8),
            control2: CGPoint(x: rect.maxX * 0.28, y: rect.maxY - 12)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY - 4),
            control1: CGPoint(x: rect.maxX * 0.62, y: rect.minY + 8),
            control2: CGPoint(x: rect.maxX * 0.82, y: rect.maxY - 6)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct CloudPuff: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addEllipse(in: CGRect(x: rect.minX, y: rect.midY - rect.height * 0.22, width: rect.width * 0.42, height: rect.height * 0.44))
        path.addEllipse(in: CGRect(x: rect.minX + rect.width * 0.23, y: rect.minY, width: rect.width * 0.44, height: rect.height * 0.72))
        path.addEllipse(in: CGRect(x: rect.minX + rect.width * 0.52, y: rect.midY - rect.height * 0.28, width: rect.width * 0.42, height: rect.height * 0.50))
        path.addRoundedRect(in: CGRect(x: rect.minX + rect.width * 0.10, y: rect.midY - rect.height * 0.10, width: rect.width * 0.78, height: rect.height * 0.36), cornerSize: CGSize(width: rect.height * 0.18, height: rect.height * 0.18))
        return path
    }
}

private struct LightningShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX + rect.width * 0.10, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX - rect.width * 0.20, y: rect.midY - rect.height * 0.04))
        path.addLine(to: CGPoint(x: rect.midX + rect.width * 0.04, y: rect.midY - rect.height * 0.04))
        path.addLine(to: CGPoint(x: rect.midX - rect.width * 0.16, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX + rect.width * 0.26, y: rect.midY - rect.height * 0.18))
        path.addLine(to: CGPoint(x: rect.midX + rect.width * 0.02, y: rect.midY - rect.height * 0.18))
        path.closeSubpath()
        return path
    }
}
