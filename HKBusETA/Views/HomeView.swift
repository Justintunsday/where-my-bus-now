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
                    HomeOverviewHeader(region: app.region, openSearch: openSearch, openNearby: openNearby, openSaved: openSaved)
                        .listRowBackground(Color.clear).listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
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
                        HomeEmptyBoarding().transitCardRow()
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { TransitAppToolbar() }
            .transitDestinations()
            .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: app.activities.activeTargets.map(\.id))
        }
    }
}

private struct HomeOverviewHeader: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let region: TransitRegion
    let openSearch: () -> Void
    let openNearby: (() -> Void)?
    let openSaved: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TimelineView(.periodic(from: .now, by: 60)) { context in
                let date = context.date.formatted(Date.FormatStyle(date: .complete, time: .omitted,
                    locale: L10n.language.locale, timeZone: region.timeZone))
                StationBanner(symbol: "bus.doubledecker.fill", title: region.localizedName, detail: date)
            }
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                shortcut("tab.search", "magnifyingglass", action: openSearch)
                    .accessibilityIdentifier("home.search")
                if let openNearby {
                    shortcut("nearby.title", "location.fill", action: openNearby)
                        .accessibilityIdentifier("home.nearby")
                }
                if let openSaved {
                    shortcut("tab.favorites", "bookmark.fill", action: openSaved)
                        .accessibilityIdentifier("home.saved")
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }

    private func shortcut(_ key: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title3).foregroundStyle(DesignTokens.action)
                Text(L10n.t(key)).font(.subheadline.bold()).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 76)
            .background(DesignTokens.surface, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(Rectangle())
        }
    }
}

private struct HomeEmptyBoarding: View {
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "pin.circle.fill").font(.largeTitle).foregroundStyle(DesignTokens.action)
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("home.empty.title")).font(.headline)
                Text(L10n.t("home.empty.message")).font(.subheadline).foregroundStyle(.secondary)
            }
        }.padding(.vertical, 8)
    }
}
