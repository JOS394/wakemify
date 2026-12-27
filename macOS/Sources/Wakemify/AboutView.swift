import SwiftUI

struct AboutView: View {
    @EnvironmentObject private var appState: AppState
    let onBack: () -> Void

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0"
    }

    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack(spacing: 8) {
                Button(action: onBack) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.primary)
                        .padding(4)
                        .background(Theme.controlBackground)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                Text("About Wakemify")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.secondary)

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)

            Divider()

            // Body
            VStack(spacing: 10) {
                Text("Wakemify v\(appVersion)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)

                Text("Alternativa moderna, minimalista y ligera para mantener tu Mac despierta.\nIntegrada mediante IOKit y SwiftUI de macOS.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)

                VStack(alignment: .leading, spacing: 4) {
                    FeatureRow(text: "⚡️ Prevención de sueño nativa (IOKit)")
                    FeatureRow(text: "⏱️ Temporizadores: 30m, 1h, 2h y 5h")
                    FeatureRow(text: "🍎 100% Swift 6 & SwiftUI Nativo")
                }
                .padding(.vertical, 4)

                // Regálame un café
                ActionButton(
                    title: "Regálame un café",
                    systemImage: "cup.and.saucer.fill",
                    color: Theme.goldAccent
                ) {
                    appState.openURL("https://paypal.me/JOS32994")
                }

                // Envíame un correo
                ActionButton(
                    title: "Envíame un correo",
                    systemImage: "envelope.fill",
                    color: .secondary
                ) {
                    appState.openURL("mailto:joseespana94@gmail.com")
                }

                Text("joseespana94@gmail.com")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary.opacity(0.8))

                Spacer()

                // Launch at startup toggle
                HStack {
                    Button(action: {
                        appState.toggleLaunchAtStartup()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: appState.launchManager.isEnabled ? "checkmark.square.fill" : "square")
                                .foregroundColor(appState.launchManager.isEnabled ? Theme.goldAccent : .secondary)
                                .font(.system(size: 14))

                            Text("Iniciar con el sistema")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }
                .padding(.bottom, 6)
            }
            .padding(.horizontal, 14)
        }
        .frame(width: 250, height: 360)
        .onAppear {
            appState.launchManager.refreshStatus()
        }
    }
}

// MARK: - Helper Views

struct FeatureRow: View {
    let text: String
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0"
    }

    var body: some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundColor(.secondary)
    }
}

struct ActionButton: View {
    let title: String
    let systemImage: String
    let color: Color
    let action: () -> Void

    @State private var isHovered: Bool = false

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 12))
                    .foregroundColor(color)

                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(isHovered ? Theme.selectedBackground.opacity(0.4) : Theme.controlBackground)
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Theme.separator, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
