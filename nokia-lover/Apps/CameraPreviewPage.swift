import SwiftUI
import AVFoundation
import Photos
import CoreImage
import CoreImage.CIFilterBuiltins
import Combine

// 注意：DPadCenterPressed 已在 NokiaSimView.swift 定义，切勿在此重复声明。

final class CameraController: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")
    private var photoCompletion: ((UIImage?) -> Void)?

    override init() {
        super.init()
        configureSession()
    }

    private func configureSession() {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        session.sessionPreset = .photo

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            return
        }
        session.addInput(input)

        guard session.canAddOutput(photoOutput) else { return }
        session.addOutput(photoOutput)
    }

    func startSessionIfNeeded() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    func capture(completion: @escaping (UIImage?) -> Void) {
        let settings = AVCapturePhotoSettings()

        // iOS 16+：使用实例属性 maxPhotoDimensions
        if #available(iOS 16.0, *) {
            settings.maxPhotoDimensions = photoOutput.maxPhotoDimensions
        } else {
            settings.isHighResolutionPhotoEnabled = true
        }

        self.photoCompletion = completion
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    // MARK: - AVCapturePhotoCaptureDelegate
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let img = UIImage(data: data) else {
            photoCompletion?(nil)
            photoCompletion = nil
            return
        }
        photoCompletion?(img)
        photoCompletion = nil
    }
}

struct CameraPreviewPage: View {
    var blurRadius: CGFloat = 6
    var yellowOpacity: Double = 0.35

    @StateObject private var camera = CameraController()
    @State private var authStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var saving = false
    @State private var saveResult: String?
    @State private var flashOpacity: Double = 0.0 // 快门闪白

    // 从 NokiaSimView 发来的“快门”通知（左软键/中键）
    private let centerPublisher = NotificationCenter.default.publisher(for: DPadCenterPressed)

    var body: some View {
        ZStack {
            if authStatus == .authorized {
                LiveCameraView(controller: camera)
                    .clipped()
                    .overlay(Color.yellow.opacity(yellowOpacity)) // 黄色叠加
                    .blur(radius: blurRadius)                     // 模糊
                    .padding(.top, 32)                            // 🔸向下移动一点
                    .overlay(alignment: .topTrailing) {
                        if saving {
                            Text("保存中…")
                                .pixelFont(size: 12)
                                .padding(8)
                                .background(.black.opacity(0.4))
                                .foregroundStyle(.white)
                                .cornerRadius(4)
                                .padding(6)
                        }
                    }
            } else {
                VStack(spacing: 8) {
                    Text("相机不可用")
                        .pixelFont(size: 16)
                        .foregroundStyle(.black)
                    Text("请在设置中允许相机访问")
                        .pixelFont(size: 12)
                        .foregroundStyle(.black)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.yellow.opacity(yellowOpacity))
                .padding(.top, 10) // 同样下移
            }
        }

        // 快门闪白覆盖层
        .overlay(
            Rectangle()
                .fill(Color.white)
                .opacity(flashOpacity)
                .ignoresSafeArea()
        )
        .onAppear {
            if authStatus == .notDetermined {
                AVCaptureDevice.requestAccess(for: .video) { _ in
                    DispatchQueue.main.async {
                        authStatus = AVCaptureDevice.authorizationStatus(for: .video)
                        if authStatus == .authorized { camera.startSessionIfNeeded() }
                    }
                }
            } else if authStatus == .authorized {
                camera.startSessionIfNeeded()
            }
        }
        .onReceive(centerPublisher) { _ in
            guard authStatus == .authorized, !saving else { return }
            // 快门闪白动画
            flashOpacity = 1.0
            withAnimation(.easeOut(duration: 0.20)) {
                flashOpacity = 0.0
            }
            saving = true
            camera.capture { original in
                guard let original else { saving = false; saveResult = "拍照失败"; return }
                // 应用模糊 + 黄色叠加滤镜（与预览一致）
                let filtered = applyFilters(to: original, blur: blurRadius, yellowOpacity: yellowOpacity)
                saveToPhotoLibrary(image: filtered) { ok in
                    DispatchQueue.main.async {
                        saving = false
                        saveResult = ok ? "已保存到相册" : "保存失败"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { saveResult = nil }
                    }
                }
            }
        }
        .overlay(alignment: .bottom) {
            if let tip = saveResult {
                Text(tip)
                    .pixelFont(size: 12)
                    .padding(6)
                    .background(.black.opacity(0.6))
                    .foregroundStyle(.white)
                    .cornerRadius(6)
                    .padding(.bottom, 8)
            }
        }
    }

    // MARK: - 过滤与保存
    private func applyFilters(to image: UIImage, blur: CGFloat, yellowOpacity: Double) -> UIImage {
        let context = CIContext()
        guard let cg = image.cgImage else { return image }
        var ci = CIImage(cgImage: cg)

        if blur > 0 {
            let filter = CIFilter.gaussianBlur()
            filter.radius = Float(blur * 2.0)
            filter.inputImage = ci
            if let out = filter.outputImage {
                ci = out.cropped(to: ci.extent)
            }
        }

        if yellowOpacity > 0 {
            // 使用 CIConstantColorGenerator 生成纯黄色图层
            if let colorGen = CIFilter(name: "CIConstantColorGenerator") {
                let color = CIColor(red: 1, green: 1, blue: 0, alpha: yellowOpacity)
                colorGen.setValue(color, forKey: kCIInputColorKey)
                if let colorImg = colorGen.outputImage?.cropped(to: ci.extent) {
                    if let composite = CIFilter(name: "CISourceOverCompositing") {
                        composite.setValue(colorImg, forKey: kCIInputImageKey)
                        composite.setValue(ci, forKey: kCIInputBackgroundImageKey)
                        ci = composite.outputImage ?? ci
                    }
                }
            }
        }

        if let outCG = context.createCGImage(ci, from: ci.extent) {
            return UIImage(cgImage: outCG, scale: image.scale, orientation: image.imageOrientation)
        } else {
            return image
        }
    }

    private func saveToPhotoLibrary(image: UIImage, completion: @escaping (Bool)->Void) {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if status == .notDetermined {
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { newStatus in
                if newStatus == .authorized || newStatus == .limited {
                    self.performSave(image: image, completion: completion)
                } else {
                    completion(false)
                }
            }
        } else if status == .authorized || status == .limited {
            performSave(image: image, completion: completion)
        } else {
            completion(false)
        }
    }

    private func performSave(image: UIImage, completion: @escaping (Bool)->Void) {
        // 1. 保存到系统相册
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }) { ok, _ in
            // 2. 同时保存一份到 App 内部相册目录
            if ok {
                saveImageToAppGallery(image)
            }
            completion(ok)
        }
    }

    // MARK: - 保存副本到 App 的“内部相册”
    private func saveImageToAppGallery(_ image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 0.9) else { return }
        let fm = FileManager.default
        do {
            let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("AppGallery")
            if !fm.fileExists(atPath: dir.path) {
                try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            let filename = "IMG_\(Int(Date().timeIntervalSince1970)).jpg"
            let fileURL = dir.appendingPathComponent(filename)
            try data.write(to: fileURL)
            print("✅ Saved local copy:", fileURL.path)
        } catch {
            print("⚠️ Local save failed:", error.localizedDescription)
        }
    }
}
