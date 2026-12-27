import SwiftUI

struct MainMenuView: View {
    @EnvironmentObject private var appState: AppState
    let onOpenAbout: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            // Title Header
            HStack {
                Text(appState.powerManager.isActive ? "Wakemify ✓" : "Wakemify")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.secondary)
                
                Spacer()

                if !appState.formattedRemainingTime.isEmpty {
                    Text(appState.formattedRemainingTime)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(Theme.goldAccent)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 4)

            Divider()

            // Activar (Indefinido)
            MenuButton(
                title: "Activar (Indefinido)",
                systemImage: "sun.max.fill",
                iconColor: Theme.goldAccent,
                isSelected: appState.powerManager.activeDurationMinutes == 0
            ) {
                appState.activateIndefinite()
            }

            // Timers
            MenuButton(
                title: "30 minutos",
                systemImage: "clock",
                iconColor: appState.powerManager.activeDurationMinutes == 30 ? Theme.goldAccent : Color.primary.opacity(0.8),
                isSelected: appState.powerManager.activeDurationMinutes == 30
            ) {
                appState.activate(minutes: 30)
            }

            MenuButton(
                title: "1 hora",
                systemImage: "clock",
                iconColor: appState.powerManager.activeDurationMinutes == 60 ? Theme.goldAccent : Color.primary.opacity(0.8),
                isSelected: appState.powerManager.activeDurationMinutes == 60
            ) {
                appState.activate(minutes: 60)
            }

            MenuButton(
                title: "2 horas",
                systemImage: "clock",
                iconColor: appState.powerManager.activeDurationMinutes == 120 ? Theme.goldAccent : Color.primary.opacity(0.8),
                isSelected: appState.powerManager.activeDurationMinutes == 120
            ) {
                appState.activate(minutes: 120)
            }

            MenuButton(
                title: "5 horas",
                systemImage: "clock",
                iconColor: appState.powerManager.activeDurationMinutes == 300 ? Theme.goldAccent : Color.primary.opacity(0.8),
                isSelected: appState.powerManager.activeDurationMinutes == 300
            ) {
                appState.activate(minutes: 300)
            }

            Divider()

            // Desactivar
            MenuButton(
                title: "Desactivar",
                systemImage: "power",
                iconColor: appState.powerManager.isActive ? Color.red : Color.secondary,
                isDisabled: !appState.powerManager.isActive,
                isDanger: true
            ) {
                appState.deactivate()
            }

            Divider()

            // Modo de energía y protección de batería
            MenuToggleButton(
                title: "Solo sistema (apagar pantalla)",
                isOn: appState.powerManager.mode == .systemOnly
            ) {
                appState.toggleSystemOnlyMode()
            }

            if appState.batteryMonitor.status.hasBattery {
                MenuToggleButton(
                    title: "Proteger batería (≤ \(appState.batteryMonitor.lowBatteryThreshold)%)",
                    isOn: appState.batteryMonitor.deactivateOnLowBattery
                ) {
                    appState.toggleLowBatteryProtection()
                }

                MenuToggleButton(
                    title: "Desactivar al desconectar",
                    isOn: appState.batteryMonitor.deactivateOnUnplug
                ) {
                    appState.toggleUnplugProtection()
                }
            }

            Divider()

            // About Wakemify
            MenuButton(
                title: "About Wakemify",
                systemImage: "info.circle",
                iconColor: Color.secondary
            ) {
                onOpenAbout()
            }

            Divider()

            // Salir
            MenuButton(
                title: "Salir",
                systemImage: "rectangle.portrait.and.arrow.right",
                iconColor: Color.secondary
            ) {
                appState.quit()
            }
            .padding(.bottom, 6)
        }
        .frame(width: 240)
    }
}

struct MenuToggleButton: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    @State private var isHovered: Bool = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: isOn ? "checkmark.square.fill" : "square")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(isOn ? Theme.goldAccent : .secondary)
                    .frame(width: 16)

                Text(title)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)

                Spacer()
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 10)
            .background(isHovered ? Theme.selectedBackground.opacity(0.4) : Color.clear)
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Reusable Menu Button Component

struct MenuButton: View {
    let title: String
    let systemImage: String
    var iconColor: Color = .primary
    var isDisabled: Bool = false
    var isSelected: Bool = false
    var isDanger: Bool = false
    let action: () -> Void

    @State private var isHovered: Bool = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(isDisabled ? Color.secondary.opacity(0.4) : iconColor)
                    .frame(width: 16)

                Text(title)
                    .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                    .foregroundColor(isDisabled ? Color.secondary.opacity(0.4) : (isDanger ? .red : .primary))

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Theme.goldAccent)
                }
            }
            .padding(.vertical, 5)
            .padding(.horizontal, 10)
            .background(isHovered && !isDisabled ? Theme.selectedBackground.opacity(0.4) : Color.clear)
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
