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
            List {
                Section {
                    HomeActions(openSearch: openSearch, openNearby: openNearby)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                if !app.activities.activeTargets.isEmpty {
                    Section {
                        ForEach(app.activities.activeTargets) { target in
                            HomeTrackingCard(target: target).transitCardRow()
                        }
                    } header: {
                        TransitSectionHeading(title: L10n.t("home.tracking"), count: app.activities.activeTargets.count)
                    }
                }
                if !boardingTargets.isEmpty {
                    Section {
                        ForEach(boardingTargets) { target in
                            BoardingTripCard(target: target)
                                .environment(\.routeTheme, target.resolvedTheme)
                                .tint(target.resolvedTheme.accent)
                                .transitCardRow()
                                .swipeActions {
                                    Button(role: .destructive) { app.boarding.remove(target) } label: {
                                        Label(L10n.t("common.remove"), systemImage: "pin.slash")
                                    }
                                }
                        }
                    } header: {
                        TransitSectionHeading(title: L10n.t("home.boarding"), count: boardingTargets.count)
                    }
                } else if app.activities.activeTargets.isEmpty {
                    Section {
                        HomeEmptyBoarding().listRowBackground(Color.clear)
                    }
                }
                if !app.bookmarks.favoriteRoutes.isEmpty {
                    Section {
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
                            }
                        }
                        if let openSaved {
                            Button(action: openSaved) {
                                Label(L10n.t("home.allSaved"), systemImage: "star").frame(minHeight: 44)
                            }
                            .accessibilityIdentifier("home.saved")
                        }
                    } header: {
                        TransitSectionHeading(title: L10n.t("favorites.routes"))
                    }
                }
                if !app.bookmarks.recentStops.isEmpty {
                    Section {
                        ForEach(app.bookmarks.recentStops.prefix(4)) { stop in
                            NavigationLink(value: SavedStopTarget(regionID: app.region.id, recent: stop)) {
                                Label(L10n.language.isChinese ? L10n.display(stop.nameZh) : stop.nameEn, systemImage: "mappin.circle")
                                    .padding(.vertical, 8)
                            }
                        }
                    } header: {
                        TransitSectionHeading(title: L10n.t("home.frequentStops"))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .transitListSurface().transitReadableWidth()
            .navigationTitle(L10n.t("home.title"))
            .navigationBarTitleDisplayMode(.large)
            .transitRegionSubtitle()
            .toolbar { TransitAppToolbar() }
            .transitDestinations()
            .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: app.activities.activeTargets.map(\.id))
        }
    }
}

private struct HomeActions: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.transitReduceTransparency) private var reduceTransparency
    let openSearch: () -> Void
    let openNearby: (() -> Void)?

    var body: some View {
        if #available(iOS 26.0, *), !reduceTransparency {
            GlassEffectContainer(spacing: 12) {
                actions.buttonStyle(.glass)
            }
        } else {
            actions.buttonStyle(.bordered)
        }
    }

    private var actions: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Button(action: openSearch) {
                Label(L10n.t("tab.search"), systemImage: "magnifyingglass")
                    .foregroundStyle(RouteTheme.global.onAccent)
                    .frame(maxWidth: .infinity)
            }
            .transitPrimaryAction()
            .accessibilityIdentifier("home.search")
            if let openNearby {
                Button(action: openNearby) {
                    Label(L10n.t("nearby.title"), systemImage: "location.fill")
                        .frame(maxWidth: .infinity)
                }.accessibilityIdentifier("home.nearby")
            }
        }
        .controlSize(.large)
        .padding(.vertical, 6)
    }
}

private struct HomeEmptyBoarding: View {

    var body: some View {
        ContentUnavailableView {
            Label(L10n.t("home.empty.title"), systemImage: "pin.circle")
        } description: {
            Text(L10n.t("home.empty.message"))
        }
    }
}
