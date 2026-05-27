//
//  imageManager.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 16/05/2026.
//

import SwiftUI
import AVKit

struct ImageCarouselView: View {
    let imageUrls: [String]
    @State private var currentIndex: Int = 0

    var body: some View {
        TabView(selection: $currentIndex) {
            ForEach(Array(imageUrls.enumerated()), id: \.offset) { index, urlString in
                Group {
                    if isVideoURL(urlString), let url = URL(string: urlString) {
                        AutoplayVideoView(url: url, isActive: currentIndex == index)
                    } else {
                        AsyncImage(url: URL(string: urlString)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                                .overlay { ProgressView() }
                        }
                    }
                }
                .clipped()
                .tag(index)
            }
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: imageUrls.count > 1 ? .always : .never))
        .aspectRatio(CGSize(width: 9, height: 16), contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func isVideoURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString) else { return false }
        return ["mov", "mp4", "m4v"].contains(url.pathExtension.lowercased())
    }
}

struct AutoplayVideoView: View {
    let url: URL
    let isActive: Bool
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var isMuted = true

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if let player {
                VideoPlayerLayerView(player: player)
            } else {
                Rectangle()
                    .fill(Color.black)
                    .overlay { ProgressView().tint(.white) }
            }

            Button {
                isMuted.toggle()
                player?.isMuted = isMuted
            } label: {
                Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.fill")
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(6)
                    .background(Color.black.opacity(0.6))
                    .clipShape(Circle())
            }
            .padding(8)
        }
        .onAppear { setupPlayer() }
        .onChange(of: isActive) { _, active in
            if active {
                player?.seek(to: .zero)
                player?.play()
            } else {
                player?.pause()
            }
        }
        .onDisappear {
            player?.pause()
            looper = nil
            player = nil
        }
    }

    private func setupPlayer() {
        let item = AVPlayerItem(url: url)
        let queuePlayer = AVQueuePlayer(playerItem: item)
        looper = AVPlayerLooper(player: queuePlayer, templateItem: item)
        queuePlayer.isMuted = isMuted
        player = queuePlayer
        if isActive { queuePlayer.play() }
    }
}

struct VideoPlayerLayerView: UIViewRepresentable {
    let player: AVQueuePlayer

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.player = player
        return view
    }

    func updateUIView(_ uiView: PlayerUIView, context: Context) {
        uiView.player = player
    }

    class PlayerUIView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }

        private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

        var player: AVQueuePlayer? {
            get { playerLayer.player as? AVQueuePlayer }
            set {
                playerLayer.player = newValue
                playerLayer.videoGravity = .resizeAspectFill
            }
        }
    }
}
