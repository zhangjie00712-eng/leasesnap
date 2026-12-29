import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

struct GhostCameraView: View {
    @Environment(\.dismiss) private var dismiss

    let isMoveOut: Bool
    let ghostMoveInImage: UIImage?
    let onCaptured: (UIImage) -> Void

    @AppStorage("leasesnap.seenGhostHint") private var hasSeenGhostHint: Bool = false
    @StateObject private var controller = CameraSessionController()
    @State private var ghostEnabled: Bool = true
    @State private var ghostOpacity: Double = 0.35
    @State private var flashEnabled: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil

    var body: some View {
        ZStack {
            AppColors.cameraChrome.ignoresSafeArea()

            if controller.hasCameraHardware {
                CameraPreviewRepresentable(session: controller.session)
                    .ignoresSafeArea()
            } else {
                VStack(spacing: 16) {
                    Image(systemName: controller.permissionDenied ? "camera.fill.badge.ellipsis" : "camera.metering.unknown")
                        .font(.system(size: 52))
                        .foregroundColor(.white.opacity(0.65))
                    Text(controller.permissionDenied ? L10n.tr("camera.permissionDenied") : L10n.tr("camera.noHardware"))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                    if controller.permissionDenied {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Label(L10n.tr("camera.openSettings"), systemImage: "gearshape.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(AppColors.ink)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 12)
                                .background(Capsule().fill(Color.white))
                        }
                    }
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label(L10n.tr("camera.importLibrary"), systemImage: "photo.on.rectangle")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(AppColors.accent))
                    }
                }
            }

            if isMoveOut, let ghost = ghostMoveInImage, ghostEnabled {
                Image(uiImage: ghost)
                    .resizable()
                    .scaledToFill()
                    .opacity(ghostOpacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            VStack {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.black.opacity(0.55)))
                    }
                    Spacer()
                    Text(isMoveOut ? L10n.tr("badge.moveOut") : L10n.tr("badge.moveIn"))
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(isMoveOut ? AppColors.moveOutBadge : AppColors.moveInBadge))
                    Spacer()
                    Button { flashEnabled.toggle() } label: {
                        Image(systemName: flashEnabled ? "bolt.fill" : "bolt.slash.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(flashEnabled ? .yellow : .white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.black.opacity(0.55)))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                if isMoveOut && ghostMoveInImage != nil && ghostEnabled && !hasSeenGhostHint {
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) { hasSeenGhostHint = true }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(AppColors.accentBorder)
                            Text(L10n.tr("camera.ghostFirstHint"))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.black.opacity(0.68)))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                }

                Spacer()

                if isMoveOut && ghostMoveInImage != nil {
                    HStack(spacing: 12) {
                        Button { ghostEnabled.toggle() } label: {
                            HStack(spacing: 5) {
                                Image(systemName: ghostEnabled ? "eye.fill" : "eye.slash.fill")
                                Text(L10n.tr("camera.ghostOverlay"))
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(ghostEnabled ? AppColors.accent : Color.white.opacity(0.2)))
                        }
                        Slider(value: $ghostOpacity, in: 0.1...0.7)
                            .tint(AppColors.accent)
                            .disabled(!ghostEnabled)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.black.opacity(0.62)))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }

                HStack {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 54, height: 54)
                            .background(Circle().fill(Color.white.opacity(0.18)))
                    }
                    Spacer()
                    Button {
                        Haptics.impact(.medium)
                        if isMoveOut && ghostMoveInImage != nil { hasSeenGhostHint = true }
                        if controller.hasCameraHardware {
                            controller.capturePhoto(flash: flashEnabled) { img in
                                onCaptured(img)
                                dismiss()
                            }
                        }
                    } label: {
                        ZStack {
                            Circle().stroke(Color.white, lineWidth: 5).frame(width: 78, height: 78)
                            Circle().fill(controller.hasCameraHardware ? Color.white : Color.white.opacity(0.35)).frame(width: 64, height: 64)
                        }
                    }
                    .disabled(!controller.hasCameraHardware)
                    Spacer()
                    Color.clear.frame(width: 54, height: 54)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 26)
            }
        }
        .onAppear { controller.start() }
        .onDisappear { controller.stop() }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let item = newItem else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    if isMoveOut && ghostMoveInImage != nil { hasSeenGhostHint = true }
                    onCaptured(image)
                    dismiss()
                }
            }
        }
    }
}

private struct CameraPreviewRepresentable: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer.session = session
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

final class CameraSessionController: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private var captureCompletion: ((UIImage) -> Void)? = nil

    @Published var hasCameraHardware: Bool = false
    @Published var permissionDenied: Bool = false

    func start() {
        #if targetEnvironment(simulator)
        hasCameraHardware = false
        permissionDenied = false
        return
        #else
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndRun()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.configureAndRun()
                    } else {
                        self?.hasCameraHardware = false
                        self?.permissionDenied = true
                    }
                }
            }
        default:
            hasCameraHardware = false
            permissionDenied = true
        }
        #endif
    }

    func stop() {
        guard session.isRunning else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.stopRunning()
        }
    }

    func capturePhoto(flash: Bool, completion: @escaping (UIImage) -> Void) {
        guard hasCameraHardware else { return }
        self.captureCompletion = completion
        let settings = AVCapturePhotoSettings()
        if let device = AVCaptureDevice.default(for: .video), device.hasFlash {
            settings.flashMode = flash ? .on : .off
        }
        output.capturePhoto(with: settings, delegate: self)
    }

    private func configureAndRun() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else {
            hasCameraHardware = false
            return
        }
        permissionDenied = false
        hasCameraHardware = true
        if session.inputs.isEmpty {
            session.beginConfiguration()
            session.sessionPreset = .photo
            if session.canAddInput(input) { session.addInput(input) }
            if session.canAddOutput(output) { session.addOutput(output) }
            session.commitConfiguration()
        }
        if !session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.startRunning()
            }
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation(), let img = UIImage(data: data) else { return }
        let completion = captureCompletion
        captureCompletion = nil
        DispatchQueue.main.async { completion?(img) }
    }
}
