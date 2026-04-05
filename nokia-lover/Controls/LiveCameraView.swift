import SwiftUI
import AVFoundation

struct LiveCameraView: UIViewRepresentable {
    let controller: CameraController

    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        if let layer = v.layer as? AVCaptureVideoPreviewLayer {
            layer.session = controller.session
            layer.videoGravity = .resizeAspectFill
        }
        controller.startSessionIfNeeded()
        return v
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    static func dismantleUIView(_ uiView: PreviewView, coordinator: ()) {
        // 会话由控制器管理
    }
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
}
