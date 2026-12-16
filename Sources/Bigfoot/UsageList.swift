import BigfootCore
import SwiftUI

struct UsageList: View {
    let apps: [AppUsage]
    let snapshot: MemorySnapshot
    let limitPercent: Double

    /// Only one app is open at a time, so the panel always fits on the screen.
    @State private var expandedApp: String?

    var body: some View {
        VStack(spacing: 0) {
            ForEach(apps) { app in
                let parts = app.parts
                let isExpanded = expandedApp == app.name && parts.count > 1
                AppRow(
                    app: app,
                    share: snapshot.share(of: app),
                    limitPercent: limitPercent,
                    isExpanded: parts.count > 1 ? isExpanded : nil
                ) {
                    expandedApp = isExpanded ? nil : app.name
                }
                if isExpanded {
                    PartList(parts: parts)
                }
            }
        }
        .monospacedDigit()
    }
}

private enum Column {
    static let arrow = 12.0
    static let size = 58.0
    static let bar = 62.0
    static let share = 36.0
    static let spacing = 8.0
}

private struct AppRow: View {
    let app: AppUsage
    let share: Double
    let limitPercent: Double
    /// Nil when there is nothing to expand.
    let isExpanded: Bool?
    let toggle: () -> Void

    private var isOverLimit: Bool { share * 100 > limitPercent }

    var body: some View {
        if let isExpanded {
            Button(action: toggle) { content }
                .buttonStyle(.plain)
                .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
        } else {
            content.accessibilityElement(children: .combine)
        }
    }

    private var content: some View {
        HStack(spacing: Column.spacing) {
            HStack(spacing: 4) {
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isExpanded == true ? 90 : 0))
                    .opacity(isExpanded == nil ? 0 : 1)
                    .accessibilityHidden(true)
                    .frame(width: Column.arrow)
                Text(app.name).lineLimit(1).help(app.name)
                if isOverLimit {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .accessibilityLabel("Over your limit")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(app.bytes.memorySize)
                .foregroundStyle(.secondary)
                .frame(width: Column.size, alignment: .trailing)
            ShareBar(share: share, color: isOverLimit ? .orange : .accentColor)
            Text(share.wholePercent).frame(width: Column.share, alignment: .trailing)
        }
        .frame(height: 24)
        .contentShape(Rectangle())
    }
}

private struct PartList: View {
    private static let visibleCount = 8

    let parts: [AppPart]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(parts.prefix(Self.visibleCount)) { part in
                PartRow(name: part.title, detail: part.detail, bytes: part.bytes)
            }
            let hidden = parts.dropFirst(Self.visibleCount)
            if !hidden.isEmpty {
                PartRow(name: "\(hidden.count) more", detail: nil, bytes: hidden.reduce(0) { $0 + $1.bytes })
            }
        }
        .padding(.bottom, 4)
    }
}

private struct PartRow: View {
    let name: String
    let detail: String?
    let bytes: UInt64

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Column.spacing) {
            Text(name)
                .lineLimit(1)
                .help(name)
                .padding(.leading, Column.arrow + 12)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(bytes.memorySize).frame(width: Column.size, alignment: .trailing)
            Text(detail ?? "")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .frame(width: Column.bar + Column.spacing + Column.share, alignment: .leading)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .frame(height: 20)
        .accessibilityElement(children: .combine)
    }
}

private extension AppPart {
    var title: String {
        processCount > 1 ? "\(name) (\(processCount))" : name
    }

    var detail: String? {
        processCount > 1 ? "largest \(largestBytes.memorySize)" : nil
    }
}

private struct ShareBar: View {
    let share: Double
    let color: Color

    var body: some View {
        Capsule()
            .fill(.quaternary)
            .overlay(alignment: .leading) {
                Rectangle().fill(color).frame(width: Column.bar * min(share, 1))
            }
            .clipShape(Capsule())
            .frame(width: Column.bar, height: 6)
            .accessibilityHidden(true)
    }
}
