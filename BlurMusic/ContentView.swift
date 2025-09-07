import SwiftUI
import AVKit
import Foundation

// MARK: - Configuration
struct BunnyConfig {
    static let accessKey: String = {
        print("Checking for BUNNY_ACCESS_KEY...")
        if let key = ProcessInfo.processInfo.environment["BUNNY_ACCESS_KEY"] {
            print("Access key found, length: \(key.count)")
            return key
        } else {
            print("FATAL: BUNNY_ACCESS_KEY environment variable not set")
            fatalError("BUNNY_ACCESS_KEY environment variable not set")
        }
    }()
    
    static let libraryId: String = {
        print("Checking for BUNNY_LIBRARY_ID...")
        if let id = ProcessInfo.processInfo.environment["BUNNY_LIBRARY_ID"] {
            print("Library ID found: \(id)")
            return id
        } else {
            print("FATAL: BUNNY_LIBRARY_ID environment variable not set")
            fatalError("BUNNY_LIBRARY_ID environment variable not set")
        }
    }()
    
    static let cdnHostname: String = {
        print("Checking for BUNNY_CDN_HOSTNAME...")
        if let hostname = ProcessInfo.processInfo.environment["BUNNY_CDN_HOSTNAME"] {
            print("CDN hostname found: \(hostname)")
            return hostname
        } else {
            print("FATAL: BUNNY_CDN_HOSTNAME environment variable not set")
            fatalError("BUNNY_CDN_HOSTNAME environment variable not set")
        }
    }()
}

// MARK: - Models
struct BunnyVideo: Codable, Identifiable {
    let id = UUID()
    let guid: String
    let title: String
    let length: Int
    let status: Int
    let thumbnailFileName: String?
    let dateUploaded: String
    
    var thumbnailURL: URL? {
        guard let fileName = thumbnailFileName else { return nil }
        return URL(string: "https://\(BunnyConfig.cdnHostname)/\(guid)/\(fileName)")
    }
    
    var videoURL: URL? {
        return URL(string: "https://\(BunnyConfig.cdnHostname)/\(guid)/playlist.m3u8")
    }
    
    var formattedDuration: String {
        let minutes = length / 60
        let seconds = length % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

struct BunnyResponse: Codable {
    let items: [BunnyVideo]
    let currentPage: Int
    let totalItems: Int
}

// MARK: - API Service
class BunnyAPIService: ObservableObject {
    @Published var videos: [BunnyVideo] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let baseURL = "https://video.bunnycdn.com/library"
    
    func fetchVideos() async {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }
        
        guard let url = URL(string: "\(baseURL)/\(BunnyConfig.libraryId)/videos") else {
            await setError("Invalid URL configuration")
            return
        }
        
        var request = URLRequest(url: url)
        request.setValue(BunnyConfig.accessKey, forHTTPHeaderField: "AccessKey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                await setError("API Error: \(httpResponse.statusCode)")
                return
            }
            
            let bunnyResponse = try JSONDecoder().decode(BunnyResponse.self, from: data)
            
            await MainActor.run {
                self.videos = bunnyResponse.items.filter { $0.status == 4 } // Only processed videos
                self.isLoading = false
            }
        } catch {
            await setError("Failed to fetch videos: \(error.localizedDescription)")
        }
    }
    
    private func setError(_ message: String) async {
        await MainActor.run {
            self.errorMessage = message
            self.isLoading = false
        }
    }
}

// MARK: - Main Content View
struct ContentView: View {
    @StateObject private var apiService = BunnyAPIService()
    @State private var focusedVideo: BunnyVideo?
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [Color.black, Color.green.opacity(0.3), Color.blue.opacity(0.2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    HeaderView()
                    
                    // Main content
                    Group {
                        if apiService.isLoading {
                            LoadingView()
                        } else if let error = apiService.errorMessage {
                            ErrorView(message: error) {
                                Task { await apiService.fetchVideos() }
                            }
                        } else if apiService.videos.isEmpty {
                            EmptyStateView {
                                Task { await apiService.fetchVideos() }
                            }
                        } else {
                            VideoGridView(videos: apiService.videos, focusedVideo: $focusedVideo)
                        }
                    }
                }
            }
            .task {
                await apiService.fetchVideos()
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Header View
struct HeaderView: View {
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("BlurMusic")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Your Music Video Collection")
                    .font(.title3)
                    .foregroundColor(.white.opacity(0.8))
            }
            
            Spacer()
            
            // Logo or additional controls could go here
            Image(systemName: "music.note.house.fill")
                .font(.system(size: 60))
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(.horizontal, 80)
        .padding(.vertical, 40)
    }
}

// MARK: - Video Grid View (tvOS Optimized)
struct VideoGridView: View {
    let videos: [BunnyVideo]
    @Binding var focusedVideo: BunnyVideo?
    @FocusState private var focusedItem: String?
    
    // tvOS optimized grid - larger items, more spacing
    private let columns = [
        GridItem(.adaptive(minimum: 400), spacing: 60)
    ]
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 80) {
                ForEach(videos) { video in
                    VideoGridItem(
                        video: video,
                        isFocused: focusedItem == video.guid
                    )
                    .focused($focusedItem, equals: video.guid)
                    .onChange(of: focusedItem) { newValue in
                        if newValue == video.guid {
                            focusedVideo = video
                        }
                    }
                }
            }
            .padding(.horizontal, 80)
            .padding(.vertical, 40)
        }
    }
}

// MARK: - Video Grid Item (Separate component to avoid compiler issues)
struct VideoGridItem: View {
    let video: BunnyVideo
    let isFocused: Bool
    
    var body: some View {
        NavigationLink(destination: VideoPlayerView(video: video)) {
            VideoCardView(video: video, isFocused: isFocused)
        }
        .buttonStyle(PlainButtonStyle())
        .onTapGesture {
            print("Video card tapped: \(video.title)")
            print("Video GUID: \(video.guid)")
            // Force URL generation to see debug output
            let _ = video.videoURL
        }
    }
}

// MARK: - Video Card (tvOS Optimized)
struct VideoCardView: View {
    let video: BunnyVideo
    let isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Thumbnail with focus effects
            ZStack {
                AsyncImage(url: video.thumbnailURL) { image in
                    image
                        .resizable()
                        .aspectRatio(16/9, contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color.purple.opacity(0.4), Color.blue.opacity(0.4)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .aspectRatio(16/9, contentMode: .fit)
                        .overlay(
                            Image(systemName: "music.note")
                                .font(.system(size: 50))
                                .foregroundColor(.white.opacity(0.7))
                        )
                }
                .clipped()
                .cornerRadius(20)
                
                // Play button overlay
                if isFocused {
                    Circle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "play.fill")
                                .font(.system(size: 35))
                                .foregroundColor(.black)
                                .offset(x: 3) // Visual centering
                        )
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .scaleEffect(isFocused ? 1.1 : 1.0)
            .shadow(color: isFocused ? .white.opacity(0.3) : .black.opacity(0.3),
                   radius: isFocused ? 20 : 10, x: 0, y: isFocused ? 10 : 5)
            .animation(.easeInOut(duration: 0.2), value: isFocused)
            
            // Video info
            VStack(alignment: .leading, spacing: 12) {
                Text(video.title)
                    .font(.title2)
                    .fontWeight(isFocused ? .bold : .semibold)
                    .lineLimit(2)
                    .foregroundColor(isFocused ? .white : .white.opacity(0.9))
                    .animation(.easeInOut(duration: 0.2), value: isFocused)
                
                HStack {
                    Text(video.formattedDuration)
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.7))
                    
                    Spacer()
                    
                    Text("HD")
                        .font(.caption)
                        .fontWeight(.bold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
            }
        }
        .frame(width: 400) // Fixed width for consistent grid
    }
}

// MARK: - Video Player View (tvOS Optimized)
struct VideoPlayerView: View {
    let video: BunnyVideo
    @State private var player: AVPlayer?
    @State private var playerStatus: String = "Loading..."
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Full-screen video player
                if let player = player {
                    VideoPlayer(player: player)
                        .ignoresSafeArea()
                        .onAppear {
                            print("▶️ Starting playback")
                            player.play()
                        }
                        .onDisappear {
                            player.pause()
                        }
                } else {
                    Rectangle()
                        .fill(Color.black)
                        .ignoresSafeArea()
                        .overlay(
                            VStack(spacing: 30) {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(2.0)
                                
                                Text("Loading \(video.title)...")
                                    .foregroundColor(.white)
                                    .font(.title2)
                                
                                Text(playerStatus)
                                    .foregroundColor(.white.opacity(0.7))
                                    .font(.caption)
                            }
                        )
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            setupPlayer()
        }
        .onDisappear {
            cleanupPlayer()
        }
    }
    
    private func setupPlayer() {
        guard let videoURL = video.videoURL else { return }
        
        let playerItem = AVPlayerItem(url: videoURL)
        player = AVPlayer(playerItem: playerItem)
        
        // Configure for better streaming experience on tvOS
        player?.automaticallyWaitsToMinimizeStalling = true
        
        // Audio session for tvOS
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        } catch {
            print("Failed to set audio session category: \(error)")
        }
    }
    
    private func cleanupPlayer() {
        player?.pause()
        player = nil
    }
}

// MARK: - Supporting Views (tvOS Optimized)
struct LoadingView: View {
    var body: some View {
        VStack(spacing: 30) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(2.0)
            
            Text("Loading your music videos...")
                .font(.title)
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ErrorView: View {
    let message: String
    let retry: () -> Void
    
    var body: some View {
        VStack(spacing: 40) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 100))
                .foregroundColor(.orange)
            
            VStack(spacing: 20) {
                Text("Something went wrong")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text(message)
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 100)
            }
            
            Button("Try Again") {
                retry()
            }
            .font(.title2)
            .padding(.horizontal, 40)
            .padding(.vertical, 15)
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(15)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct EmptyStateView: View {
    let retry: () -> Void
    
    var body: some View {
        VStack(spacing: 40) {
            Image(systemName: "music.note.house.fill")
                .font(.system(size: 100))
                .foregroundColor(.purple)
            
            VStack(spacing: 20) {
                Text("No music videos yet")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Upload some amazing music videos to your Bunny Stream library to get started!")
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 100)
            }
            
            Button("Refresh") {
                retry()
            }
            .font(.title2)
            .padding(.horizontal, 40)
            .padding(.vertical, 15)
            .background(Color.purple)
            .foregroundColor(.white)
            .cornerRadius(15)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
