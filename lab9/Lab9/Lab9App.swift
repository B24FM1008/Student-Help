import SwiftUI
import AVFoundation
import UIKit

@main
struct Lab9App: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var photo: UIImage?
    @State private var showingCamera = false
    @State private var showingSettings = false
    @State private var message = "Зураг авах товчийг дарж эхлээрэй."
    @State private var permission = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var requesting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("КАМЕР • DEVICE FEATURE")
                        .font(.caption.weight(.bold)).foregroundStyle(.blue)
                    Text("Агшнаа хадгал")
                        .font(.largeTitle.bold())
                    Text("Камераар зураг авч, энэ дэлгэц дээр хараарай.")
                        .foregroundStyle(.secondary)
                    Group {
                        if let photo {
                            Image(uiImage: photo).resizable().scaledToFit()
                                .accessibilityLabel("Камераар авсан зураг")
                        } else {
                            VStack(spacing: 16) {
                                Image(systemName: "camera.fill").font(.system(size: 52)).foregroundStyle(.blue)
                                Text("Таны зураг энд харагдана").foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 270)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    Button(action: openCamera) {
                        Label(photo == nil ? "Зураг авах" : "Дахин зураг авах", systemImage: "camera")
                            .frame(maxWidth: .infinity).padding(.vertical, 9)
                    }
                    .buttonStyle(.borderedProminent).disabled(requesting)
                    Text(message).font(.callout).accessibilityIdentifier("cameraStatus")
                    Divider()
                    Label(permissionText, systemImage: "lock.shield")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text("Зураг зөвхөн энэ удаагийн дэлгэц дээр харагдана. Аппыг хаахад хадгалагдахгүй.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding(24)
            }
            .navigationTitle("Lab9").navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(isPresented: $showingCamera) {
                CameraPicker { image in
                    if let image { photo = image; message = "Зураг амжилттай авлаа." }
                    else { message = "Зураг авахыг цуцаллаа. Дахин оролдож болно." }
                    showingCamera = false
                }.ignoresSafeArea()
            }
            .alert("Камерын зөвшөөрөл хэрэгтэй", isPresented: $showingSettings) {
                Button("Тохиргоо нээх") {
                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                    UIApplication.shared.open(url)
                }
                Button("Болих", role: .cancel) { message = "Зөвшөөрөл өгөөгүй. Тохиргооноос зөвшөөрч болно." }
            } message: {
                Text("Тохиргоо → Lab9 → Camera хэсэгт камерын эрхийг нээнэ үү.")
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active { permission = AVCaptureDevice.authorizationStatus(for: .video) }
            }
        }
    }

    private var permissionText: String {
        switch permission {
        case .authorized: return "Камерын зөвшөөрөл: нээлттэй"
        case .denied: return "Камерын зөвшөөрөл: татгалзсан"
        case .restricted: return "Камерын зөвшөөрөл: хязгаарлагдсан"
        case .notDetermined: return "Камерын зөвшөөрөл: хараахан асуугаагүй"
        @unknown default: return "Камерын зөвшөөрөл: тодорхойгүй"
        }
    }

    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            message = "Энэ төхөөрөмжид камер ашиглах боломжгүй. Simulator камергүй тул бодит iPhone дээр шалгана уу."
            return
        }
        permission = AVCaptureDevice.authorizationStatus(for: .video)
        switch permission {
        case .authorized: showingCamera = true
        case .notDetermined:
            requesting = true
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    requesting = false
                    permission = AVCaptureDevice.authorizationStatus(for: .video)
                    if granted { showingCamera = true }
                    else {
                        message = "Камерын зөвшөөрөл өгөөгүй. Тохиргооноос зөвшөөрч болно."
                        showingSettings = true
                    }
                }
            }
        case .denied:
            message = "Камерын зөвшөөрөл өгөөгүй."
            showingSettings = true
        case .restricted:
            message = "Төхөөрөмжийн хязгаарлалтаас шалтгаалан камер ашиглах боломжгүй."
        @unknown default:
            message = "Камерын төлөв тодорхойгүй. Дахин оролдоно уу."
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    let completion: (UIImage?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(completion: completion) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}
    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let completion: (UIImage?) -> Void
        init(completion: @escaping (UIImage?) -> Void) { self.completion = completion }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { completion(nil) }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            completion(info[.originalImage] as? UIImage)
        }
    }
}
