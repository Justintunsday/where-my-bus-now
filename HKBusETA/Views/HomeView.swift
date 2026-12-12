import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var app
    @Environment(\.transitReduceMotion) private var reduceMotion
    let openSearch: () -> Void
    var openNearby: (() -> Void)? = nil
    var openSaved: (() -> Void)? = nil

    private var boardingTargets: [BusTrackingTarget] {
        let activeIDs = Set(app.activities.activeTargets.map(\.id))
        return app.boarding.targets.filter { !activeIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HomeOverviewHeader(region: app.region, openSearch: openSearch, openNearby: openNearby, openSaved: openSaved)
                    dashboard
                }
                .padding(.horizontal, 16).padding(.bottom, 18)
                .frame(maxWidth: DesignTokens.Layout.readableWidth)
                .frame(maxWidth: .infinity)
            }
            .background(DesignTokens.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .transitDestinations()
            .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: app.activities.activeTargets.map(\.id))
        }
    }

    @ViewBuilder private var dashboard: some View {
        if !app.activities.activeTargets.isEmpty {
            TransitSectionHeading(title: L10n.t("home.tracking"), count: app.activities.activeTargets.count)
            ForEach(app.activities.activeTargets) { target in
                HomeTrackingCard(target: target).dashboardTile()
            }
        }
        if !boardingTargets.isEmpty {
            TransitSectionHeading(title: L10n.t("home.boarding"), count: boardingTargets.count)
            ForEach(boardingTargets) { target in
                BoardingTripCard(target: target)
                    .environment(\.routeTheme, target.resolvedTheme)
                    .tint(target.resolvedTheme.accent)
                    .dashboardTile()
                    .contextMenu {
                        Button(role: .destructive) { app.boarding.remove(target) } label: {
                            Label(L10n.t("common.remove"), systemImage: "pin.slash")
                        }
                    }
            }
        } else if app.activities.activeTargets.isEmpty {
            HomeEmptyBoarding().dashboardTile()
        }
        if !app.bookmarks.favoriteRoutes.isEmpty {
            TransitSectionHeading(title: L10n.t("favorites.routes"))
            ForEach(app.bookmarks.favoriteRoutes.prefix(6)) { favorite in
                NavigationLink(value: SavedRouteTarget(RegionalFavoriteRoute(regionID: app.region.id, favorite: favorite))) {
                    HStack(spacing: 16) {
                        RouteBadge(route: favorite.route, entry: app.data.entry(favorite.routeKey))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.language.isChinese ? L10n.display(favorite.destZh) : favorite.destEn)
                                .font(.headline).fixedSize(horizontal: false, vertical: true)
                            Text(L10n.t("boarding.choose")).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }.padding(.vertical, 8)
                }.buttonStyle(.plain).dashboardTile()
            }
        }
        if !app.bookmarks.recentStops.isEmpty {
            TransitSectionHeading(title: L10n.t("home.frequentStops"))
            ForEach(app.bookmarks.recentStops.prefix(4)) { stop in
                NavigationLink(value: SavedStopTarget(regionID: app.region.id, recent: stop)) {
                    Label(L10n.language.isChinese ? L10n.display(stop.nameZh) : stop.nameEn, systemImage: "mappin.circle")
                        .padding(.vertical, 8)
                }.buttonStyle(.plain).dashboardTile()
            }
        }
    }
}

private struct HomeOverviewHeader: View {
    @Environment(AppState.self) private var app
    let region: TransitRegion
    let openSearch: () -> Void
    let openNearby: (() -> Void)?
    let openSaved: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Button { app.presentation = .region } label: {
                    Label(region.localizedName, systemImage: "location.fill").font(.headline)
                    Image(systemName: "chevron.down").font(.caption)
                }.accessibilityIdentifier("app.region")
                Spacer()
                Button { app.presentation = .settings } label: {
                    Image(systemName: "gearshape").frame(width: 44, height: 44)
                        .background(.white.opacity(0.12), in: Circle())
                }.accessibilityLabel(L10n.t("settings.title")).accessibilityIdentifier("app.settings")
            }
            TimelineView(.periodic(from: .now, by: 60)) { context in
                VStack(alignment: .leading, spacing: 0) {
                    Text(context.date, format: Date.FormatStyle(date: .omitted, time: .shortened,
                        locale: L10n.language.locale, timeZone: region.timeZone))
                        .font(.system(size: 54, weight: .bold, design: .rounded)).monospacedDigit()
                        .minimumScaleFactor(0.55).lineLimit(1)
                    Text(context.date, format: Date.FormatStyle(date: .complete, time: .omitted,
                        locale: L10n.language.locale, timeZone: region.timeZone)).font(.subheadline)
                }
            }
            Button(action: openSearch) {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text(L10n.t("search.placeholder")).font(.body.weight(.medium))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }
                .foregroundStyle(DesignTokens.ink).padding(16)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
            }.accessibilityIdentifier("home.search")
            HStack(spacing: 16) {
                if let openNearby {
                    Button(action: openNearby) { Label(L10n.t("nearby.title"), systemImage: "map.fill") }
                        .accessibilityIdentifier("home.nearby")
                }
                Spacer()
                if let openSaved {
                    Button(action: openSaved) { Label(L10n.t("tab.favorites"), systemImage: "bookmark.fill") }
                        .accessibilityIdentifier("home.saved")
                }
            }.font(.headline).foregroundStyle(.mint).frame(minHeight: 44)
        }
        .buttonStyle(.plain).foregroundStyle(.white).padding(20)
        .background(alignment: .topTrailing) {
            Image(systemName: "bus.doubledecker.fill").resizable().scaledToFit()
                .frame(width: 146, height: 180).rotationEffect(.degrees(-14))
                .foregroundStyle(.mint.opacity(0.18)).offset(x: 28, y: 32)
                .accessibilityHidden(true).allowsHitTesting(false)
        }
        .background(DesignTokens.ink).clipShape(RoundedRectangle(cornerRadius: 30))
    }
}

private struct HomeEmptyBoarding: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "pin.circle.fill").font(.largeTitle).foregroundStyle(DesignTokens.action)
            Text(L10n.t("home.empty.title")).font(.title3.bold())
            Text(L10n.t("home.empty.message")).font(.subheadline).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

private extension View {
    func dashboardTile() -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(DesignTokens.surface, in: RoundedRectangle(cornerRadius: 20))
    }
}
