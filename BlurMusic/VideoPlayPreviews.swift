import SwiftUI

// MARK: - tvOS-Compatible Video Player Previews
// Save this as: VideoPlayPreviews.swift

struct VideoPlayerControlsPreview: View {
    @State private var isPlaying = false
    @State private var currentTime: Double = 45.0
    @State private var selectedQuality = "720p"
    @State private var isFullScreen = false
    @State private var showControls = true
    
    let duration: Double = 180.0 // 3 minutes
    
    var body: some View {
        ZStack {
            // Mock video background
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.purple, Color.blue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    VStack {
                        Image(systemName: "play.circle")
                            .font(.system(size: 120))
                            .foregroundColor(.white.opacity(0.3))
                        Text("Mock Video Player")
                            .font(.title)
                            .foregroundColor(.white.opacity(0.5))
                        Text("Tap play button to see controls")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.4))
                    }
                )
            
            // Controls overlay
            if showControls {
                VStack(spacing: 0) {
                    // Top Navigation Bar
                    PreviewTopNavigationBar()
                    
                    Spacer()
                    
                    // Video Information Overlay
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            PreviewVideoInfoBadge(
                                title: "Sample Music Video",
                                subtitle: "Music Video"
                            )
                            Spacer()
                            PreviewTimeDisplay(
                                current: currentTime,
                                total: duration
                            )
                        }
                        
                        // Bottom Controls
                        PreviewBottomControlsView(
                            isPlaying: $isPlaying,
                            currentTime: $currentTime,
                            duration: duration,
                            selectedQuality: $selectedQuality,
                            isFullScreen: $isFullScreen,
                            showControls: $showControls
                        )
                    }
                    .padding(.horizontal, 60)
                    .padding(.bottom, 40)
                }
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.3), value: showControls)
            }
        }
        .frame(width: 1920, height: 1080) // tvOS resolution
    }
}

// MARK: - Preview-Specific Components

struct PreviewTopNavigationBar: View {
    var body: some View {
        HStack {
            Button("← BlurMusic") {
                // Back action for preview
            }
            .font(.title2)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            
            Spacer()
            
            HStack(spacing: 30) {
                Button(action: {}) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                        Text("Search")
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(8)
                    .foregroundColor(.white)
                }
                
                Button("My Playlist") {}
                    .foregroundColor(.white)
            }
        }
        .padding(.horizontal, 60)
        .padding(.vertical, 20)
    }
}

struct PreviewVideoInfoBadge: View {
    let title: String
    let subtitle: String
    
    var body: some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(Color.cyan)
                .frame(width: 4, height: 40)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
    }
}

struct PreviewTimeDisplay: View {
    let current: Double
    let total: Double
    
    var body: some View {
        Text("\(formatTime(current)) of \(formatTime(total))")
            .font(.subheadline)
            .foregroundColor(.white.opacity(0.8))
    }
    
    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && !seconds.isNaN && seconds >= 0 else {
            return "0:00"
        }
        
        let totalSeconds = Int(seconds)
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, remainingSeconds)
    }
}

struct PreviewBottomControlsView: View {
    @Binding var isPlaying: Bool
    @Binding var currentTime: Double
    let duration: Double
    @Binding var selectedQuality: String
    @Binding var isFullScreen: Bool
    @Binding var showControls: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            // Progress Bar
            PreviewProgressBarView(
                currentTime: $currentTime,
                duration: duration,
                isPlaying: isPlaying
            )
            
            // Control Buttons
            HStack {
                // Left side controls
                HStack(spacing: 20) {
                    Button("Add to Playlist") {}
                        .foregroundColor(.white)
                }
                
                Spacer()
                
                // Center playback controls
                HStack(spacing: 25) {
                    Button(action: {}) {
                        Image(systemName: "gobackward.15")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "backward.end.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isPlaying.toggle()
                            showControls = true // Keep controls visible when interacting
                        }
                    }) {
                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.white)
                            .scaleEffect(isPlaying ? 1.1 : 1.0)
                            .animation(.easeInOut(duration: 0.2), value: isPlaying)
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "forward.end.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "goforward.15")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }
                
                Spacer()
                
                // Right side controls
                HStack(spacing: 20) {
                    PreviewQualitySelector(selectedQuality: $selectedQuality)
                    
                    Button("Full Screen") {
                        isFullScreen.toggle()
                    }
                    .foregroundColor(.white)
                }
            }
        }
    }
}

struct PreviewProgressBarView: View {
    @Binding var currentTime: Double
    let duration: Double
    let isPlaying: Bool
    @State private var timer: Timer?
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background track
                Rectangle()
                    .fill(Color.white.opacity(0.3))
                    .frame(height: 6)
                
                // Progress track
                Rectangle()
                    .fill(Color.cyan)
                    .frame(width: progressWidth(geometry.size.width), height: 6)
            }
        }
        .frame(height: 16)
        .onChange(of: isPlaying) { _, playing in
            if playing {
                startTimer()
            } else {
                stopTimer()
            }
        }
        .onDisappear {
            stopTimer()
        }
    }
    
    private func progressWidth(_ totalWidth: CGFloat) -> CGFloat {
        guard duration > 0 else { return 0 }
        let progress = min(max(currentTime / duration, 0), 1)
        return totalWidth * progress
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            if currentTime < duration {
                currentTime += 0.5
            } else {
                currentTime = 0 // Loop back to start
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

struct PreviewQualitySelector: View {
    @Binding var selectedQuality: String
    @State private var showQualityMenu = false
    
    private let qualities = ["480p", "720p", "1080p", "4K"]
    
    var body: some View {
        VStack {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showQualityMenu.toggle()
                }
            }) {
                HStack(spacing: 4) {
                    Text(selectedQuality)
                    Text("HD")
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.cyan)
                        .foregroundColor(.black)
                        .font(.caption)
                        .fontWeight(.bold)
                        .cornerRadius(4)
                    Image(systemName: showQualityMenu ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .animation(.easeInOut(duration: 0.2), value: showQualityMenu)
                }
                .foregroundColor(.white)
            }
            
            if showQualityMenu {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(qualities, id: \.self) { quality in
                        Button(quality) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedQuality = quality
                                showQualityMenu = false
                            }
                        }
                        .foregroundColor(quality == selectedQuality ? .cyan : .white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(quality == selectedQuality ? Color.cyan.opacity(0.2) : Color.clear)
                        .cornerRadius(6)
                    }
                }
                .padding()
                .background(Color.black.opacity(0.9))
                .cornerRadius(12)
                .transition(.opacity.combined(with: .scale))
            }
        }
    }
}

// MARK: - Alternative Layout Previews

struct MinimalPlayerPreview: View {
    @State private var isPlaying = true
    
    var body: some View {
        ZStack {
            Color.black
            
            VStack {
                Spacer()
                
                HStack(spacing: 30) {
                    Button(action: {}) {
                        Image(systemName: "backward.end.fill")
                            .font(.title)
                            .foregroundColor(.white)
                    }
                    
                    Button(action: { isPlaying.toggle() }) {
                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.white)
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "forward.end.fill")
                            .font(.title)
                            .foregroundColor(.white)
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .frame(width: 800, height: 600)
    }
}

struct FocusedControlsPreview: View {
    @State private var focusedButton = "play"
    @FocusState private var isPlayFocused: Bool
    @FocusState private var isPrevFocused: Bool
    @FocusState private var isNextFocused: Bool
    
    var body: some View {
        ZStack {
            Color.black
            
            HStack(spacing: 40) {
                Button(action: {}) {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.white)
                        .scaleEffect(isPrevFocused ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.2), value: isPrevFocused)
                }
                .focused($isPrevFocused)
                
                Button(action: {}) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                        .scaleEffect(isPlayFocused ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.2), value: isPlayFocused)
                }
                .focused($isPlayFocused)
                
                Button(action: {}) {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.white)
                        .scaleEffect(isNextFocused ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.2), value: isNextFocused)
                }
                .focused($isNextFocused)
            }
        }
        .frame(width: 600, height: 400)
    }
}

// MARK: - SwiftUI Previews
#Preview("Full Video Player") {
    VideoPlayerControlsPreview()
        .preferredColorScheme(.dark)
}

#Preview("Minimal Player") {
    MinimalPlayerPreview()
        .preferredColorScheme(.dark)
}

#Preview("Focused Controls") {
    FocusedControlsPreview()
        .preferredColorScheme(.dark)
}

#Preview("Navigation Bar") {
    ZStack {
        Color.black
        PreviewTopNavigationBar()
    }
    .frame(width: 1920, height: 200)
    .preferredColorScheme(.dark)
}

#Preview("Bottom Controls") {
    ZStack {
        Color.black
        PreviewBottomControlsView(
            isPlaying: .constant(true),
            currentTime: .constant(67.0),
            duration: 240.0,
            selectedQuality: .constant("1080p"),
            isFullScreen: .constant(false),
            showControls: .constant(true)
        )
    }
    .frame(width: 1920, height: 300)
    .preferredColorScheme(.dark)
}
