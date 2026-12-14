import SwiftUI

struct SnutAmbientBackground: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.colorScheme) var scheme

    var body: some View {
        ZStack {
            (scheme == .dark ? Color(red: 0.04, green: 0.06, blue: 0.11) : Color(red: 0.96, green: 0.97, blue: 0.99))
                .ignoresSafeArea()

            RadialGradient(
                colors: [
                    vm.skin.accentColor.opacity(scheme == .dark ? 0.24 : 0.13),
                    Color.clear
                ],
                center: .topLeading,
                startRadius: 20,
                endRadius: 420
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color.indigo.opacity(scheme == .dark ? 0.20 : 0.09),
                    Color.clear
                ],
                center: .bottomTrailing,
                startRadius: 20,
                endRadius: 380
            )
            .ignoresSafeArea()
        }
    }
}

struct GlassCard<Content: View>: View {
    @Environment(\.colorScheme) var scheme
    var cornerRadius: CGFloat = 22
    var padding: CGFloat = 16
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(scheme == .dark ? Color.white.opacity(0.04) : Color.white.opacity(0.62))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(
                                scheme == .dark ? Color.white.opacity(0.12) : Color.white.opacity(0.88),
                                lineWidth: 1
                            )
                    )
                    .shadow(
                        color: Color.black.opacity(scheme == .dark ? 0.28 : 0.06),
                        radius: 14, x: 0, y: 6
                    )
            )
    }
}

struct PillSegmentControl: View {
    let items: [String]
    @Binding var selection: Int
    var accent: Color
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items.indices, id: \.self) { idx in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        selection = idx
                    }
                } label: {
                    Text(items[idx])
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(selection == idx ? .white : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            if selection == idx {
                                Capsule()
                                    .fill(accent)
                                    .matchedGeometryEffect(id: "seg_pill", in: ns)
                                    .shadow(color: accent.opacity(0.32), radius: 8, x: 0, y: 3)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.primary.opacity(0.08), lineWidth: 1))
    }
}
