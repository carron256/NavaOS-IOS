import SwiftUI
import WebKit

@main
struct NavaOSApp: App {
    var body: some Scene {
        WindowGroup {
            NavaDesktopView()
                .preferredColorScheme(.dark)
        }
    }
}

enum AppType: String, CaseIterable, Identifiable {
    case browser = "Browser"
    case notes = "Notes"
    case terminal = "Terminal"
    case settings = "Settings"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .browser: return "globe"
        case .notes: return "note.text"
        case .terminal: return "terminal.fill"
        case .settings: return "slider.horizontal.3"
        }
    }
    
    var color: Color {
        switch self {
        case .browser: return .blue
        case .notes: return .yellow
        case .terminal: return .green
        case .settings: return .purple
        }
    }
}

struct OSWindow: Identifiable {
    let id = UUID()
    let app: AppType
    var position: CGPoint
    var size: CGSize
    var isMaximized: Bool = false
    var zIndex: Double
}

struct NavaDesktopView: View {
    @State private var windows: [OSWindow] = []
    @State private var topZIndex: Double = 1
    @State private var showCommandBar = false
    @State private var commandQuery = ""
    @State private var wallpaperIndex = 0
    @State private var currentTime = Date()
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    let wallpapers: [[Color]] = [
        [Color(red: 0.05, green: 0.07, blue: 0.16), Color(red: 0.14, green: 0.08, blue: 0.28), Color(red: 0.03, green: 0.18, blue: 0.24)],
        [Color(red: 0.12, green: 0.04, blue: 0.14), Color(red: 0.28, green: 0.08, blue: 0.18), Color(red: 0.06, green: 0.06, blue: 0.12)],
        [Color(red: 0.02, green: 0.12, blue: 0.10), Color(red: 0.06, green: 0.22, blue: 0.26), Color(red: 0.03, green: 0.05, blue: 0.10)]
    ]
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Liquid Glass Wallpaper Background
                LinearGradient(colors: wallpapers[wallpaperIndex], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()
                
                Circle()
                    .fill(Color.cyan.opacity(0.18))
                    .frame(width: 280, height: 280)
                    .blur(radius: 60)
                    .offset(x: -90, y: -180)
                
                Circle()
                    .fill(Color.purple.opacity(0.22))
                    .frame(width: 300, height: 300)
                    .blur(radius: 70)
                    .offset(x: 100, y: 150)
                
                // Desktop Windows Layer
                ForEach($windows) { $win in
                    WindowContainerView(
                        window: $win,
                        screenSize: geo.size,
                        wallpaperIndex: $wallpaperIndex,
                        onFocus: {
                            topZIndex += 1
                            win.zIndex = topZIndex
                        },
                        onClose: {
                            windows.removeAll { $0.id == win.id }
                        }
                    )
                    .zIndex(win.zIndex)
                }
                
                // Top Status & Command Bar
                VStack {
                    HStack {
                        Text("NavaOS")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                        
                        Spacer()
                        
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                showCommandBar.toggle()
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "magnifyingglass")
                                Text("⌘ Space")
                            }
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.2), lineWidth: 0.8))
                        }
                        .foregroundStyle(.white)
                        
                        Spacer()
                        
                        Text(currentTime, style: .time)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    
                    Spacer()
                }
                .zIndex(998)
                
                // Bottom Floating Liquid Glass Dock
                VStack {
                    Spacer()
                    HStack(spacing: 18) {
                        ForEach(AppType.allCases) { app in
                            Button {
                                openApp(app, in: geo.size)
                            } label: {
                                VStack(spacing: 4) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(app.color.gradient)
                                            .frame(width: 48, height: 48)
                                            .shadow(color: app.color.opacity(0.4), radius: 6, y: 3)
                                        
                                        Image(systemName: app.icon)
                                            .font(.system(size: 21, weight: .semibold))
                                            .foregroundStyle(.white)
                                    }
                                    
                                    Circle()
                                        .fill(windows.contains(where: { $0.app == app }) ? Color.white : Color.clear)
                                        .frame(width: 4, height: 4)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(.white.opacity(0.25), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 15, y: 8)
                    .padding(.bottom, 10)
                }
                .zIndex(999)
                
                // Spotlight Command Bar Overlay
                if showCommandBar {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                        .onTapGesture { showCommandBar = false }
                        .zIndex(1000)
                    
                    VStack(spacing: 12) {
                        HStack {
                            Image(systemName: "command")
                                .foregroundStyle(.cyan)
                            TextField("Launch app or type URL...", text: $commandQuery)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .onSubmit {
                                    handleCommandSubmit(in: geo.size)
                                }
                            if !commandQuery.isEmpty {
                                Button("Go") { handleCommandSubmit(in: geo.size) }
                                    .buttonStyle(.borderedProminent)
                                    .controlSize(.small)
                            }
                        }
                        .padding(14)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.3), lineWidth: 1))
                        
                        HStack(spacing: 10) {
                            ForEach(AppType.allCases) { app in
                                Button {
                                    openApp(app, in: geo.size)
                                    showCommandBar = false
                                } label: {
                                    Label(app.rawValue, systemImage: app.icon)
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(.ultraThinMaterial, in: Capsule())
                                }
                                .foregroundStyle(.white)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .zIndex(1001)
                }
            }
            .onAppear {
                if windows.isEmpty {
                    openApp(.browser, in: geo.size)
                }
            }
        }
        .onReceive(timer) { input in
            currentTime = input
        }
    }
    
    func openApp(_ app: AppType, in size: CGSize) {
        topZIndex += 1
        let width = min(size.width - 28, 360)
        let height = min(size.height * 0.62, 500)
