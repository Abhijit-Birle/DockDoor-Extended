import AppKit
import SwiftUI

struct ProDockTooltipLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.primary)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background {
                if #available(macOS 26.0, *) {
                    Capsule().fill(.regularMaterial)
                        .glassEffect(in: Capsule())
                } else {
                    Capsule()
                        .fill(.regularMaterial)
                        .overlay(Capsule().stroke(Color.primary.opacity(0.12), lineWidth: 0.5))
                }
            }
            .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
    }
}

struct ProDockIconButton: View {
    let title: String
    let icon: NSImage
    let baseSize: CGFloat
    let scale: CGFloat
    let edge: ProDockEdge
    let showRunningDot: Bool
    let isActive: Bool
    let isHidden: Bool
    let badgeCount: Int?
    let onTap: () -> Void
    let onHoverChanged: (Bool, CGRect) -> Void

    @State private var isHovering = false
    @State private var isPressed = false

    private var scaledSize: CGFloat {
        baseSize * scale
    }

    var body: some View {
        GeometryReader { geo in
            let globalFrame = geo.frame(in: .global)
            ZStack(alignment: indicatorAlignment) {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: scaledSize, height: scaledSize)
                    .opacity(isHidden ? 0.55 : 1.0)
                    .scaleEffect(isPressed ? 0.9 : 1.0)
                    .shadow(
                        color: isActive ? Color.accentColor.opacity(0.35) : .black.opacity(0.22),
                        radius: isActive ? 8 : 4,
                        y: 2
                    )
                    .overlay(alignment: .topTrailing) {
                        if let badgeCount, badgeCount > 0 {
                            Text("\(badgeCount)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(Color.accentColor))
                                .offset(x: 4, y: -4)
                        }
                    }

                if showRunningDot {
                    Circle()
                        .fill(isActive ? Color.accentColor : Color.primary.opacity(0.75))
                        .frame(width: isActive ? 6 : 4.5, height: isActive ? 6 : 4.5)
                        .offset(dotOffset)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onHover { hovering in
                isHovering = hovering
                onHoverChanged(hovering, globalFrame)
            }
            .onTapGesture {
                withAnimation(.easeOut(duration: 0.08)) { isPressed = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { isPressed = false }
                }
                onTap()
            }
        }
        .frame(width: scaledSize, height: scaledSize)
        .overlay(alignment: tooltipAlignment) {
            if isHovering {
                ProDockTooltipLabel(title: title)
                    .fixedSize()
                    .offset(tooltipOffset)
                    .allowsHitTesting(false)
            }
        }
        .animation(.interactiveSpring(response: 0.16, dampingFraction: 0.82), value: scale)
    }

    private var indicatorAlignment: Alignment {
        switch edge {
        case .bottom: .bottom
        case .left: .leading
        case .right: .trailing
        }
    }

    private var dotOffset: CGSize {
        switch edge {
        case .bottom: CGSize(width: 0, height: 6)
        case .left: CGSize(width: -6, height: 0)
        case .right: CGSize(width: 6, height: 0)
        }
    }

    private var tooltipAlignment: Alignment {
        switch edge {
        case .bottom: .top
        case .left: .trailing
        case .right: .leading
        }
    }

    private var tooltipOffset: CGSize {
        switch edge {
        case .bottom: CGSize(width: 0, height: -34)
        case .left: CGSize(width: 14, height: 0)
        case .right: CGSize(width: -14, height: 0)
        }
    }
}
