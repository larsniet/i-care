import SwiftUI

/// How a screen divides its window: one column, or two panes that meet in the middle.
/// On iPhone Duo the middle is the fold, so nothing important sits on it.
struct PaneLayout: Equatable {
    /// There is room for two panes side by side.
    var isWide = false
    /// The device is partly folded, so content on the fold is hard to read.
    var isHalfOpen = false
    /// Too short for decoration at full size.
    var isShort = false
    /// The middle of the window, in global coordinates.
    var center = CGPoint.zero
    /// From the leading safe area edge to the middle of the window.
    var leadingWidth: CGFloat = 0
    /// From the top safe area edge to the middle of the window.
    var topHeight: CGFloat = 0

    init() {}

    init(size: CGSize, insets: EdgeInsets) {
        // Whole points: a pane that is a fraction too narrow for its text makes the window measure
        // a fraction wider, which would change the pane again, without end.
        let window = CGSize(
            width: (size.width + insets.leading + insets.trailing).rounded(),
            height: (size.height + insets.top + insets.bottom).rounded()
        )
        isWide = size.width >= 640 && size.width > size.height * 1.2
        isShort = size.height < 700
        center = CGPoint(x: window.width / 2, y: window.height / 2)
        leadingWidth = max(0, center.x - insets.leading)
        topHeight = max(0, center.y - insets.top)
    }
}

private struct PaneLayoutKey: EnvironmentKey {
    static let defaultValue = PaneLayout()
}

extension EnvironmentValues {
    var paneLayout: PaneLayout {
        get { self[PaneLayoutKey.self] }
        set { self[PaneLayoutKey.self] = newValue }
    }
}

private struct ReadsPaneLayout: ViewModifier {
    @Binding var layout: PaneLayout
    @State private var measured = PaneLayout()
    @State private var isHalfOpen = false

    func body(content: Content) -> some View {
        content
            .environment(\.paneLayout, layout)
            .onGeometryChange(for: PaneLayout.self) {
                PaneLayout(size: $0.size, insets: $0.safeAreaInsets)
            } action: {
                measured = $0
                update()
            }
            .onHalfOpenChange {
                isHalfOpen = $0
                update()
            }
    }

    private func update() {
        var new = measured
        new.isHalfOpen = isHalfOpen
        layout = new
    }
}

extension View {
    /// Keeps `layout` up to date with the window, and passes it on to the views inside.
    func readsPaneLayout(_ layout: Binding<PaneLayout>) -> some View {
        modifier(ReadsPaneLayout(layout: layout))
    }

    /// The hinge is only known to iOS 27.1 and later, and to the Xcode that ships with it.
    @ViewBuilder
    fileprivate func onHalfOpenChange(_ action: @escaping (Bool) -> Void) -> some View {
        #if canImport(SwiftUI, _version: 8.2.11)
        if #available(iOS 27.1, *) {
            onHingeChange { _, new in action(new.hinge?.status == .partiallyOpen) }
        } else {
            self
        }
        #else
        self
        #endif
    }
}

/// Two groups of content: stacked, or one on each side of the middle when there's room.
/// Expects to start at `ICareSpacing.lg` from the leading safe area edge.
struct PaneStack<Leading: View, Trailing: View>: View {
    @Environment(\.paneLayout) private var layout
    var spacing: CGFloat = ICareSpacing.lg
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        let stack = layout.isWide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 0))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))

        stack {
            VStack(alignment: .leading, spacing: spacing) { leading }
                .padding(.trailing, layout.isWide ? ICareSpacing.lg : 0)
                .frame(width: layout.isWide ? max(0, layout.leadingWidth - ICareSpacing.lg) : nil)
            VStack(alignment: .leading, spacing: spacing) { trailing }
                .padding(.leading, layout.isWide ? ICareSpacing.lg : 0)
                .frame(maxWidth: .infinity)
        }
    }
}
