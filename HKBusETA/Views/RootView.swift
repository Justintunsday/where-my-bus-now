import SwiftUI

enum TransitTab: String, CaseIterable, Identifiable {
    case today, search, nearby, saved
    var id: String { rawValue }
    var title: String {
        L10n.t(self == .today ? "home.title" : (self == .saved ? "tab.favorites" : "tab.\(rawValue)"))
    }
    var symbol: String {
        switch self {
        case .today: "square.grid.2x2.fill"
        case .search: "magnifyingglass"
        case .nearby: "map"
        case .saved: "bookmark.fill"
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var app
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab: TransitTab = .today
    @State private var invalidLink = false

    var body: some View {
        @Bindable var app = app
        Group {
            if sizeClass == .compact {
                TabView(selection: $tab) {
                    ForEach(TransitTab.allCases) { item in
                        destination(item).toolbar(.hidden, for: .tabBar).tag(item)
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    TransitDock(selection: $tab)
                }
            } else if #available(iOS 18.0, *) {
                adaptiveTabs.modifier(TransitTabBarBehavior())
            } else if sizeClass == .regular {
                NavigationSplitView {
                    List(TransitTab.allCases, selection: Binding<TransitTab?>(get: { tab }, set: { if let value = $0 { tab = value } })) { item in
                        Label(item.title, systemImage: item.symbol).tag(item)
                    }
                    .navigationTitle(L10n.t("app.name"))
                    .listStyle(.sidebar).transitListSurface()
                } detail: { destination(tab) }
            } else {
                TabView(selection: $tab) {
                    ForEach(TransitTab.allCases) { item in
                        destination(item).tabItem { Label(item.title, systemImage: item.symbol) }.tag(item)
                    }
                }
            }
        }
        .tint(DesignTokens.action)
        .sheet(item: $app.presentation) { sheet in
            switch sheet {
            case .settings: SettingsView()
            case .region: RegionPickerView()
            case .arrival(let target):
                NavigationStack {
                    TrackingDestination(target: target)
                        .transitDestinations()
                        .toolbar {
                            if #available(iOS 26.0, *) {
                                ToolbarSpacer(.fixed, placement: .confirmationAction)
                            }
                            ToolbarItem(placement: .confirmationAction) {
                                Button(L10n.t("common.done")) { app.presentation = nil }
                            }
                        }
                }.tint(target.resolvedTheme.accent)
            }
        }
        .onOpenURL { url in
            if let target = BusTrackingTarget.decode(url: url), RegionCatalog.region(for: target.regionID) != nil {
                app.presentation = .arrival(target)
            } else { invalidLink = true }
        }
        .alert(L10n.t("tracking.identityChanged"), isPresented: $invalidLink) {
            Button(L10n.t("common.done"), role: .cancel) { }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else {
                app.arrivals.cancelRequests()
                app.location.stopUpdating()
                return
            }
            app.location.startUpdating()
            app.resolveAutoRegion(location: app.location.location)
            while !Task.isCancelled {
                await app.activities.refreshActive(app: app)
                do { try await Task.sleep(for: .seconds(30)) } catch { break }
            }
        }
        .onChange(of: app.location.location) { app.resolveAutoRegion(location: app.location.location) }
        .onChange(of: app.settings.selectedRegionID) { app.settings.persist() }
        .onChange(of: app.settings.language) { app.settings.persist() }
        .onChange(of: app.settings.etaFormat) { app.settings.persist() }
        .onChange(of: app.settings.annotateScheduled) { app.settings.persist() }
    }

    /// One container owns navigation through iPad window and size-class changes.
    @available(iOS 18.0, *)
    private var adaptiveTabs: some View {
        TabView(selection: $tab) {
            Tab(value: TransitTab.today) { destination(.today) } label: {
                Label(TransitTab.today.title, systemImage: TransitTab.today.symbol)
            }
            Tab(value: TransitTab.nearby) { destination(.nearby) } label: {
                Label(TransitTab.nearby.title, systemImage: TransitTab.nearby.symbol)
            }
            Tab(value: TransitTab.saved) { destination(.saved) } label: {
                Label(TransitTab.saved.title, systemImage: TransitTab.saved.symbol)
            }
            Tab(value: TransitTab.search, role: .search) { destination(.search) } label: {
                Label(TransitTab.search.title, systemImage: TransitTab.search.symbol)
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }

    @ViewBuilder private func destination(_ tab: TransitTab) -> some View {
        switch tab {
        case .today:
            HomeView(openSearch: { self.tab = .search },
                     openNearby: { self.tab = .nearby },
                     openSaved: { self.tab = .saved })
        case .search: SearchView().id(app.region.id)
        case .nearby: NearbyView().id(app.region.id)
        case .saved: FavoritesView(openSearch: { self.tab = .search })
        }
    }
}

private struct TransitDock: View {
    @Binding var selection: TransitTab
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: typeSize.isAccessibilitySize ? 2 : 4)
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(TransitTab.allCases) { item in
                let selected = selection == item
                Button { selection = item } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.symbol).font(.headline)
                        Text(item.title).font(.caption.bold()).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .foregroundStyle(selected ? Color.black : Color.white)
                    .background(selected ? Color.mint : Color.clear, in: RoundedRectangle(cornerRadius: 17))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(6).background(DesignTokens.ink, in: RoundedRectangle(cornerRadius: 23))
        .padding(.horizontal, 14).padding(.vertical, 5)
    }
}

private struct TransitTabBarBehavior: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.transitReduceMotion) private var reduceMotion

    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.tabBarMinimizeBehavior(typeSize.isAccessibilitySize || reduceMotion ? .never : .onScrollDown)
        } else {
            content
        }
    }
}

struct DataGate<Content: View>: View {
    @Environment(AppState.self) private var app
    @ViewBuilder let content: () -> Content

    private var byteText: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return "\(formatter.string(fromByteCount: app.data.downloadedBytes)) / \(formatter.string(fromByteCount: app.data.totalBytes))"
    }

    var body: some View {
        if app.data.db != nil {
            content()
        } else if app.data.isDownloading || app.data.isLoading {
            VStack(spacing: DesignTokens.Spacing.m) {
                if app.data.totalBytes > 0 {
                    ProgressView(value: app.data.downloadProgress)
                        .progressViewStyle(.linear)
                        .frame(maxWidth: 240)
                    Text("\(Int(app.data.downloadProgress * 100))% · \(byteText)")
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                } else {
                    ProgressView()
                        .tint(DesignTokens.accent)
                }
                Text(app.data.statusText.isEmpty ? L10n.t("status.loading") : app.data.statusText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if app.data.db == nil {
                    Text(L10n.t("status.firstLaunchHint"))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, DesignTokens.Spacing.xl)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ContentUnavailableView {
                Label(L10n.t("error.noData.title"), systemImage: "wifi.exclamationmark")
            } description: {
                Text(app.data.errorMessage ?? L10n.t("error.noData.message"))
            } actions: {
                Button(L10n.t("common.retry")) {
                    Task { await app.data.refreshIfNeeded() }
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
