import SwiftUI

struct TransitSectionHeading: View {
    let title: String
    var count: Int? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Capsule().fill(DesignTokens.action).frame(width: 4, height: 14)
            Text(title).font(.headline).foregroundStyle(.primary)
            Spacer(minLength: 4)
            if let count {
                Text(count, format: .number).monospacedDigit().foregroundStyle(.secondary)
            }
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Route signs do not depend on the currently selected transit region.
struct BoardingRouteSign: View {
    let target: BusTrackingTarget

    var body: some View {
        Text(target.route)
            .font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .foregroundStyle(target.resolvedTheme.onIdentity)
            .background(target.resolvedTheme.identity, in: RoundedRectangle(cornerRadius: 10))
    }
}

extension View {
    func transitDepartureContent() -> some View {
        padding(.vertical, 4).frame(maxWidth: .infinity, alignment: .leading)
    }

    func transitCardRow() -> some View {
        listRowBackground(DesignTokens.surface)
            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    }

    func transitReadableWidth() -> some View {
        frame(maxWidth: DesignTokens.Layout.readableWidth)
            .frame(maxWidth: .infinity)
            .background(DesignTokens.background)
    }
}

struct StationBanner: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title2.bold()).foregroundStyle(.mint)
                .frame(width: 44, height: 44).background(.white.opacity(0.12), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.system(.title2, design: .rounded, weight: .bold))
                Text(detail).font(.subheadline).foregroundStyle(.white.opacity(0.88))
            }.fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18).foregroundStyle(.white)
        .background(LinearGradient(colors: [Color(red: 0.04, green: 0.14, blue: 0.22),
                                            Color(red: 0.02, green: 0.32, blue: 0.32)],
                                   startPoint: .leading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .listRowInsets(EdgeInsets()).listRowBackground(Color.clear).listRowSeparator(.hidden)
    }
}

struct TransitMapPanel<Content: View>: View {
    let height: CGFloat?
    let title: String
    @ViewBuilder let content: () -> Content
    @State private var collapsed = false

    var body: some View {
        VStack(spacing: 0) {
            if !collapsed || height == nil {
                content().frame(height: height)
            }
            if height != nil {
                Button {
                    collapsed.toggle()
                } label: {
                    HStack {
                        Label(title, systemImage: "map.fill")
                        Spacer()
                        Image(systemName: collapsed ? "chevron.down" : "chevron.up")
                    }.font(.subheadline.bold()).padding(.horizontal, 16).frame(minHeight: 44)
                }
            }
        }
        .background(DesignTokens.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal, 14).padding(.top, 6)
    }
}
