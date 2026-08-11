import SwiftUI

enum ViewMode {
    case menu
    case about
}

struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @State private var viewMode: ViewMode = .menu

    var body: some View {
        Group {
            switch viewMode {
            case .menu:
                MainMenuView(onOpenAbout: {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        viewMode = .about
                    }
                })
            case .about:
                AboutView(onBack: {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        viewMode = .menu
                    }
                })
            }
        }
        .padding(4)
        .background(Theme.windowBackground)
    }
}
