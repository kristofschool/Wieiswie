import SwiftUI

struct FaceTaggingView: View {
    let image: UIImage
    let detectedFaces: [DetectedFace]
    let existingStudents: [Student]
    let onSave: ([TaggedFace]) -> Void

    @Environment(\.dismiss) var dismiss
    @State private var taggedNames: [UUID: String] = [:]
    @State private var selectedFaceId: UUID?
    @State private var nameInput = ""
    @State private var imageSize: CGSize = .zero

    var allTagged: Bool {
        detectedFaces.allSatisfy { face in
            let name = taggedNames[face.id] ?? ""
            return !name.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    var taggedCount: Int {
        detectedFaces.filter { face in
            let name = taggedNames[face.id] ?? ""
            return !name.trimmingCharacters(in: .whitespaces).isEmpty
        }.count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "0A0E1A").ignoresSafeArea()

                VStack(spacing: 0) {
                    // Instructions banner
                    HStack(spacing: 8) {
                        Image(systemName: "hand.tap")
                            .foregroundStyle(Color(hex: "4FC3F7"))
                        Text("Tik op een gezicht om een naam toe te kennen")
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                        Text("\(taggedCount)/\(detectedFaces.count)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(hex: "4FC3F7"))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.05))

                    // Photo with face overlays
                    GeometryReader { geo in
                        ZStack(alignment: .topLeading) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(width: geo.size.width)

                            ForEach(detectedFaces) { face in
                                let scaled = scaledRect(face.boundingBox, imageSize: image.size, displaySize: geo.size)
                                FaceOverlay(
                                    face: face,
                                    name: taggedNames[face.id],
                                    isSelected: selectedFaceId == face.id,
                                    rect: scaled
                                )
                                .onTapGesture {
                                    selectFace(face)
                                }
                            }
                        }
                        .onAppear {
                            imageSize = geo.size
                        }
                    }
                    .frame(maxHeight: 420)

                    Divider().background(Color.white.opacity(0.1))

                    // Name input panel
                    if let selectedId = selectedFaceId,
                       let face = detectedFaces.first(where: { $0.id == selectedId }) {
                        nameInputPanel(for: face)
                    } else {
                        placeholderPanel
                    }

                    Spacer()
                }
            }
            .navigationTitle("Gezichten taggen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuleer") { dismiss() }
                        .foregroundStyle(.white.opacity(0.7))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Opslaan") {
                        saveAll()
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(allTagged ? Color(hex: "4FC3F7") : .white.opacity(0.3))
                    .disabled(!allTagged)
                }
            }
            .onAppear {
                // Pre-fill namen die Vision al herkende
                for face in detectedFaces {
                    if let name = face.detectedName, !name.isEmpty {
                        taggedNames[face.id] = name
                    }
                }
            }
        }
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
    }

    func nameInputPanel(for face: DetectedFace) -> some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                // Face preview
                if let img = face.croppedImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color(hex: "4FC3F7"), lineWidth: 2)
                        )
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Naam van deze leerling")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))

                    TextField("Voornaam Achternaam", text: $nameInput)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .onSubmit { confirmName() }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Button(action: confirmName) {
                Text("Bevestigen")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        LinearGradient(
                            colors: nameInput.isEmpty
                                ? [Color.white.opacity(0.1), Color.white.opacity(0.1)]
                                : [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(nameInput.isEmpty)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .background(Color.white.opacity(0.04))
    }

    var placeholderPanel: some View {
        VStack(spacing: 8) {
            Image(systemName: "arrow.up")
                .font(.system(size: 20))
                .foregroundStyle(.white.opacity(0.2))
            Text("Tik op een gezicht hierboven")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.3))
        }
        .frame(height: 100)
    }

    // MARK: - Helpers

    func scaledRect(_ rect: CGRect, imageSize: CGSize, displaySize: CGSize) -> CGRect {
        let scale = min(displaySize.width / imageSize.width, displaySize.height / imageSize.height)
        let scaledImageWidth = imageSize.width * scale
        let scaledImageHeight = imageSize.height * scale
        let xOffset = (displaySize.width - scaledImageWidth) / 2
        let yOffset = (displaySize.height - scaledImageHeight) / 2

        return CGRect(
            x: rect.minX * scale + xOffset,
            y: rect.minY * scale + yOffset,
            width: rect.width * scale,
            height: rect.height * scale
        )
    }

    func selectFace(_ face: DetectedFace) {
        withAnimation(.spring(response: 0.3)) {
            selectedFaceId = face.id
            nameInput = taggedNames[face.id] ?? ""
        }
    }

    func confirmName() {
        guard let id = selectedFaceId, !nameInput.isEmpty else { return }
        withAnimation {
            taggedNames[id] = nameInput.trimmingCharacters(in: .whitespaces)
            nameInput = ""
            selectedFaceId = nil
        }
    }

    func saveAll() {
        let result = detectedFaces.compactMap { face -> TaggedFace? in
            guard let name = taggedNames[face.id], !name.isEmpty else { return nil }
            return TaggedFace(
                studentId: face.id.hashValue,
                name: name,
                croppedImage: face.croppedImage,
                isNew: true
            )
        }
        onSave(result)
    }
}

struct FaceOverlay: View {
    let face: DetectedFace
    let name: String?
    let isSelected: Bool
    let rect: CGRect
    @State private var pulsing = false

    var isTagged: Bool { name != nil && !(name?.isEmpty ?? true) }

    var body: some View {
        ZStack {
            // Grote onzichtbare tapzone (2x de rechthoek)
            Rectangle()
                .fill(Color.clear)
                .frame(
                    width: rect.width * 2,
                    height: rect.height * 2
                )

            // Pulse ring (alleen als nog niet getagd)
            if !isTagged && !isSelected {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white.opacity(pulsing ? 0.0 : 0.5), lineWidth: 2)
                    .frame(width: rect.width + 16, height: rect.height + 16)
                    .scaleEffect(pulsing ? 1.15 : 1.0)
                    .animation(
                        .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                        value: pulsing
                    )
                    .onAppear { pulsing = true }
            }

            // Zichtbare border
            RoundedRectangle(cornerRadius: 8)
                .stroke(
                    isSelected ? Color(hex: "4FC3F7") :
                    isTagged   ? Color(hex: "66BB6A") :
                                 Color.white.opacity(0.7),
                    lineWidth: isSelected ? 3 : 2
                )
                .frame(width: rect.width, height: rect.height)

            // Naam label
            if let name, !name.isEmpty {
                Text(name.components(separatedBy: " ").first ?? name)
                    .font(.system(size: max(10, rect.width * 0.14), weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color(hex: "66BB6A").opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .offset(y: rect.height / 2 + 12)
            }
        }
        .position(x: rect.midX, y: rect.midY)
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.spring(response: 0.25), value: isSelected)
    }
}
