import SwiftUI
import AVFoundation

struct QRScannerView: View {
    let onDetected: (UUID) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var cameraError = false

    var body: some View {
        ZStack {
            CameraPreviewLayer(onDetected: { uuid in
                dismiss()
                onDetected(uuid)
            }, onError: {
                cameraError = true
            })
            .ignoresSafeArea()

            VStack {
                Spacer()
                // Viewfinder overlay
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.accentPrimary, lineWidth: 3)
                        .frame(width: 220, height: 220)
                    // Corner accents
                    ViewfinderCorners()
                        .stroke(AppColors.accentPrimary, lineWidth: 4)
                        .frame(width: 220, height: 220)
                }
                Spacer().frame(height: 40)
                Text("Point at a competition QR code")
                    .foregroundColor(.white)
                    .fontWeight(.semibold)
                    .shadow(radius: 4)
                Spacer()
            }
        }
        .alert("Camera Unavailable", isPresented: $cameraError) {
            Button("OK") { dismiss() }
        } message: {
            Text("Camera access is required to scan QR codes.")
        }
    }
}

// MARK: - Camera Preview

private struct CameraPreviewLayer: UIViewRepresentable {
    let onDetected: (UUID) -> Void
    let onError: () -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .black

        let session = AVCaptureSession()
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device) else {
            onError()
            return view
        }
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        session.addOutput(output)
        output.setMetadataObjectsDelegate(context.coordinator, queue: .main)
        output.metadataObjectTypes = [.qr]

        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = UIScreen.main.bounds
        view.layer.addSublayer(preview)

        context.coordinator.session = session
        DispatchQueue.global(qos: .userInitiated).async { session.startRunning() }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onDetected: onDetected)
    }

    class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {
        var session: AVCaptureSession?
        let onDetected: (UUID) -> Void
        private var hasDetected = false

        init(onDetected: @escaping (UUID) -> Void) {
            self.onDetected = onDetected
        }

        func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from connection: AVCaptureConnection) {
            guard !hasDetected,
                  let object = objects.first as? AVMetadataMachineReadableCodeObject,
                  let urlString = object.stringValue,
                  let uuid = extractCompetitionId(from: urlString) else { return }
            hasDetected = true
            session?.stopRunning()
            onDetected(uuid)
        }

        private func extractCompetitionId(from string: String) -> UUID? {
            guard let url = URL(string: string) else { return nil }
            // https://singletrackmtb.app/competition/{uuid}
            if url.host == "singletrackmtb.app",
               url.pathComponents.count >= 3,
               url.pathComponents[1] == "competition" {
                return UUID(uuidString: url.pathComponents[2])
            }
            // mtb://competition/{uuid}
            if url.scheme == "mtb", url.host == "competition",
               let id = url.pathComponents.dropFirst().first {
                return UUID(uuidString: id)
            }
            return nil
        }
    }
}

// MARK: - Viewfinder shape

private struct ViewfinderCorners: Shape {
    func path(in rect: CGRect) -> Path {
        let len: CGFloat = 24
        var path = Path()
        // Top-left
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + len))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + len, y: rect.minY))
        // Top-right
        path.move(to: CGPoint(x: rect.maxX - len, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + len))
        // Bottom-right
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY - len))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - len, y: rect.maxY))
        // Bottom-left
        path.move(to: CGPoint(x: rect.minX + len, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - len))
        return path
    }
}
