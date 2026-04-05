
import SwiftUI
import AVFoundation
import Combine

// Notifications posted from NokiaSimView (left soft key & number keys)
public let MusicPlayPause = Notification.Name("MusicPlayPause")
public let MusicSelectTrack = Notification.Name("MusicSelectTrack")

// MARK: - ViewModel
final class MusicVM: ObservableObject {
    @Published var isPlaying: Bool = false
    @Published var progress: Double = 0      // 0...1
    @Published var trackIndex: Int = 0
    @Published var duration: TimeInterval = 0
    @Published var currentTime: TimeInterval = 0
    
    // Provide up to 3 demo tracks. Place `track1.mp3`, `track2.mp3`, `track3.mp3` in the app bundle
    let trackFiles: [String] = ["track1", "track2", "track3"]
    let trackTitles: [String] = ["盧冠廷 一生所愛", "宋慧乔 步步高", "鳳凰傳奇 全是爱"]
    
    private var player: AVAudioPlayer?
    private var timer: Timer?
    
    init() {
        loadTrack(index: 0)
    }
    
    func loadTrack(index: Int) {
        let idx = max(0, min(index, trackFiles.count - 1))
        trackIndex = idx
        stop() // stop current
        guard let url = Bundle.main.url(forResource: trackFiles[idx], withExtension: "mp3") else {
            isPlaying = false
            progress = 0
            duration = 0
            currentTime = 0
            return
        }
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            duration = player?.duration ?? 0
            currentTime = 0
            progress = 0
        } catch {
            player = nil
            duration = 0
            currentTime = 0
            progress = 0
        }
    }
    
    func togglePlayPause() {
        guard let p = player else { return }
        if p.isPlaying {
            p.pause()
            isPlaying = false
            stopTimer()
        } else {
            p.play()
            isPlaying = true
            startTimer()
        }
    }
    
    func stop() {
        player?.stop()
        player?.currentTime = 0
        isPlaying = false
        currentTime = 0
        progress = 0
        stopTimer()
    }
    
    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self, let p = self.player else { return }
            self.currentTime = p.currentTime
            self.duration = p.duration
            if p.duration > 0 {
                self.progress = max(0, min(p.currentTime / p.duration, 1))
            }
            if !p.isPlaying { // finished
                self.isPlaying = false
                self.stopTimer()
            }
        }
        RunLoop.current.add(timer!, forMode: .common)
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    func seek(to proportion: Double) {
        guard let p = player, p.duration > 0 else { return }
        let clamped = max(0, min(proportion, 1))
        p.currentTime = clamped * p.duration
        currentTime = p.currentTime
        progress = clamped
    }
}

// MARK: - View
struct MusicPage: View {
    @Binding var isPlaying: Bool
    @Binding var progress: Double
    
    @StateObject private var vm = MusicVM()
    
    // Listen to soft‑key and number‑key notifications from NokiaSimView
    private let playPausePublisher = NotificationCenter.default.publisher(for: MusicPlayPause)
    private let selectTrackPublisher = NotificationCenter.default.publisher(for: MusicSelectTrack)
    
    var body: some View {
        VStack(spacing: 8) {
            // Title
            Text("音乐")
                .pixelFont(size: 18, weight: .bold)
                .foregroundStyle(.black)
            
            // Retro player window
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.black.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(.black, lineWidth: 1))
                .frame(height: 132)
                .overlay(
                    VStack(spacing: 8) {
                        // Track title + index
                        Text("\(vm.trackTitles[vm.trackIndex])  (\(vm.trackIndex + 1)/\(vm.trackTitles.count))")
                            .pixelFont(size: 14)
                            .foregroundStyle(.black)
                            .lineLimit(1)
                        
                        // Progress bar (pixel-like)
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 1)
                                .fill(Color.black.opacity(0.2))
                                .frame(height: 8)
                            RoundedRectangle(cornerRadius: 1)
                                .fill(Color.black)
                                .frame(width: CGFloat(max(0, min(vm.progress, 1))) * 220, height: 8)
                        }
                        .frame(width: 220)
                        
                        // Time labels
                        HStack {
                            Text(formatTime(vm.currentTime))
                                .pixelFont(size: 10)
                                .foregroundStyle(.black)
                            Spacer()
                            Text(formatTime(vm.duration))
                                .pixelFont(size: 10)
                                .foregroundStyle(.black)
                        }
                        .frame(width: 220)
                        
                        // Controls (play/pause/stop)
                        HStack(spacing: 10) {
                            Button(action: { vm.togglePlayPause() }) {
                                Text(vm.isPlaying ? "暂停" : "播放")
                                    .pixelFont(size: 12, weight: .bold)
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(.black, lineWidth: 2))
                                    .foregroundStyle(.black)
                            }
                            Button(action: { vm.stop() }) {
                                Text("停止")
                                    .pixelFont(size: 12, weight: .bold)
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(.black, lineWidth: 2))
                                    .foregroundStyle(.black)
                            }
                        }
                    }
                )
            
            // Hint row (small)
            HStack(spacing: 8) {
                Text("左软键：播放/暂停  1/2/3：切换曲目")
                    .pixelFont(size: 10)
                    .foregroundStyle(.black.opacity(0.8))
            }
        }
        .onReceive(playPausePublisher) { _ in
            vm.togglePlayPause()
        }
        .onReceive(selectTrackPublisher) { note in
            if let idx = note.userInfo?["index"] as? Int {
                vm.loadTrack(index: idx)
                vm.togglePlayPause() // auto-play after selection
            }
        }
        // Keep external bindings in sync for legacy code paths
        .onChange(of: vm.isPlaying) { isPlaying = $0 }
        .onChange(of: vm.progress) { progress = $0 }
        .onAppear {
            isPlaying = vm.isPlaying
            progress = vm.progress
        }
    }
    
    private func formatTime(_ t: TimeInterval) -> String {
        guard t.isFinite && !t.isNaN else { return "00:00" }
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%02d:%02d", m, s)
    }
}
