import SwiftUI
import PhotosUI
import Vision

struct ClassDetailView: View {
    let classGroupId: UUID
    var store: ClassStore
    
    var classGroup: ClassGroup? {
        store.classes.first { $0.id == classGroupId }
    }
    @Environment(\.dismiss) var dismiss
    @State private var showingGridGame = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var classPhotoImage: UIImage?
    @State private var detectedFaces: [DetectedFace] = []
    @State private var showingFlashcards = false
    @State private var showingPhotoView = false
    @State private var isProcessing = false
    @State private var showingCamera = false
 
    var unlearnedCount: Int {
        classGroup?.students.filter { !$0.isLearned }.count ?? 0
    }

    var learnedCount: Int {
        classGroup?.students.filter { $0.isLearned }.count ?? 0
    }
    var body: some View {
        guard let classGroup = classGroup else {
            return AnyView(Text("Klas niet gevonden").foregroundStyle(.white))
        }
        return AnyView(
            ZStack {
                // ... rest van de body blijft exact hetzelfde
            LinearGradient(
                colors: [Color(hex: "0A0E1A"), Color(hex: "0D1B2A")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Photo section
                    photoSection
                    
                    // Stats row
                    if !classGroup.students.isEmpty {
                        statsRow
                    }
                    
                    // Student grid
                    if !classGroup.students.isEmpty {
                        studentGrid
                    }
                    
                    // Flashcard button
                    if classGroup.students.count >= 2 {
                        flashcardButton
                    }
                }
                .padding()
            }
        }
        .navigationTitle(classGroup.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { showingCamera = true }) {
                    Image(systemName: "camera")
                        .foregroundStyle(.white)
                }
    
            }
        }
        .onChange(of: selectedPhoto) { _, newItem in
            Task { await loadPhoto(from: newItem) }
        }
        .sheet(isPresented: $showingGridGame) {
                    GridGameView(students: classGroup.students, store: store)
                }
        .sheet(isPresented: $showingFlashcards) {
            FlashcardView(students: classGroup.students.filter { !$0.isLearned }, store: store)
        }
        .sheet(isPresented: $showingPhotoView) {
            if let image = classPhotoImage {
                FaceTaggingView(
                    image: image,
                    detectedFaces: detectedFaces,
                    existingStudents: classGroup.students,
                    onSave: { taggedFaces in
                        saveFaces(taggedFaces)
                        showingPhotoView = false
                    }
                )
            }
        }
        
        .sheet(isPresented: $showingCamera) {
            ImagePicker(sourceType: .camera) { image in
                Task { await processPhoto(image) }
            }
        }
        .overlay {
            if isProcessing {
                processingOverlay
            }
        }
            )
    }
    
    // MARK: - Subviews
    
    var photoSection: some View {
        VStack(spacing: 12) {
            if let image = classPhotoImage {
                Button(action: { showingPhotoView = true }) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.white.opacity(0.15), lineWidth: 1)
                        )
                        .overlay(alignment: .bottomTrailing) {
                            Label("Gezichten taggen", systemImage: "face.smiling")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                                .padding(12)
                        }
                }
                .buttonStyle(.plain)
            } else {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.05))
                        .frame(height: 140)
                        .overlay(
                            VStack(spacing: 10) {
                                Image(systemName: "photo.on.rectangle.angled")
                                    .font(.system(size: 36))
                                    .foregroundStyle(Color(hex: "4FC3F7"))
                                Text("Klasfoto importeren")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                                .foregroundStyle(.white.opacity(0.2))
                        )
                }
            }
        }
    }
    
    var statsRow: some View {
        HStack(spacing: 12) {
            StatPill(
                value: "\(classGroup?.students.count ?? 0)",
                label: "leerlingen",
                color: Color(hex: "4FC3F7")
            )
            StatPill(
                value: "\(classGroup?.students.filter { $0.isLearned }.count ?? 0)",
                label: "gekend",
                color: Color(hex: "66BB6A")
            )
            StatPill(
                value: "\(unlearnedCount)",
                label: "te leren",
                color: Color(hex: "FFA726")
            )
        }
    }

    var studentGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 12)], spacing: 12) {
            ForEach(classGroup?.students ?? []) { student in
                StudentThumbnail(student: student)
            }
        }
    }
    
    
    var flashcardButton: some View {
        VStack(spacing: 12) {
            // Flashcards
            Button(action: { showingFlashcards = true }) {
                HStack(spacing: 12) {
                    Image(systemName: "rectangle.on.rectangle.angled")
                        .font(.system(size: 20))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Flashcards")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Text("Naam onthullen per kaart")
                            .font(.system(size: 13))
                            .opacity(0.8)
                    }
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .foregroundStyle(.white)
                .padding(20)
                .background(
                    LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                   startPoint: .leading, endPoint: .trailing)
                )
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(.plain)
            .disabled(unlearnedCount == 0)
            .opacity(unlearnedCount == 0 ? 0.5 : 1)

            // Wie is het
            Button(action: { showingGridGame = true }) {
                HStack(spacing: 12) {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 20))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Wie is het?")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Text("Kies het juiste gezicht")
                            .font(.system(size: 13))
                            .opacity(0.8)
                    }
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .foregroundStyle(.white)
                .padding(20)
                .background(
                    LinearGradient(colors: [Color(hex: "FFA726"), Color(hex: "FF5722")],
                                   startPoint: .leading, endPoint: .trailing)
                )
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(.plain)
            .disabled(classGroup?.students.count ?? 0 < 2)
            .opacity((classGroup?.students.count ?? 0) < 2 ? 0.5 : 1)
        }
    }
    
    var processingOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)
                Text("Gezichten detecteren...")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
            }
            .padding(32)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
    }
    
    // MARK: - Logic
    
    func loadPhoto(from item: PhotosPickerItem?) async {
        guard let item else { return }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let raw = UIImage(data: data) else { return }

        let image = raw.normalizedImage()  // ← normaliseer hier

        await MainActor.run { isProcessing = true }
        let faces = await detectFacesAndNames(in: image)
        await MainActor.run {
            classPhotoImage = image
            detectedFaces = faces
            isProcessing = false
            showingPhotoView = true
        }
    }
    func detectFacesAndNames(in image: UIImage) async -> [DetectedFace] {
        guard let cgImage = image.cgImage else { return [] }
        let imageSize = CGSize(width: cgImage.width, height: cgImage.height)

        func toUIKitRect(_ bb: CGRect) -> CGRect {
            CGRect(
                x: bb.minX * imageSize.width,
                y: (1 - bb.maxY) * imageSize.height,
                width: bb.width * imageSize.width,
                height: bb.height * imageSize.height
            )
        }

        // Stap 1: gezichten
        let faceObservations: [VNFaceObservation] = await withCheckedContinuation { continuation in
            let request = VNDetectFaceRectanglesRequest { req, _ in
                continuation.resume(returning: req.results as? [VNFaceObservation] ?? [])
            }
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up)
            try? handler.perform([request])
        }

        // Stap 2: tekst
        let textObservations: [VNRecognizedTextObservation] = await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { req, _ in
                continuation.resume(returning: req.results as? [VNRecognizedTextObservation] ?? [])
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false // uit: anders worden namen "gecorrigeerd"
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up)
            try? handler.perform([request])
        }

        let faceRects = faceObservations.map { toUIKitRect($0.boundingBox) }

        // Stap 3: groepeer tekstblokken die verticaal dicht bij elkaar staan
        // (voor- en achternaam op aparte regels samenvoegen)
        struct TextBlock {
            var text: String
            var rect: CGRect
        }

        var rawBlocks: [TextBlock] = textObservations.compactMap { obs in
            guard let candidate = obs.topCandidates(1).first else { return nil }
            let text = candidate.string.trimmingCharacters(in: .whitespaces)
            guard text.count > 1 else { return nil }
            return TextBlock(text: text, rect: toUIKitRect(obs.boundingBox))
        }

        // Sorteer op Y positie (van boven naar onder)
        rawBlocks.sort { $0.rect.minY < $1.rect.minY }

        // Merge nabije tekstblokken horizontaal (zelfde Y zone, dicht bij elkaar)
        var mergedBlocks: [TextBlock] = []
        var used = Set<Int>()
        for i in 0..<rawBlocks.count {
            guard !used.contains(i) else { continue }
            var block = rawBlocks[i]
            for j in (i+1)..<rawBlocks.count {
                guard !used.contains(j) else { continue }
                let other = rawBlocks[j]
                let verticalOverlap = abs(block.rect.midY - other.rect.midY) < block.rect.height * 1.5
                let horizontalClose = abs(block.rect.midX - other.rect.midX) < imageSize.width * 0.15
                if verticalOverlap && horizontalClose {
                    block.text += " " + other.text
                    block.rect = block.rect.union(other.rect)
                    used.insert(j)
                }
            }
            mergedBlocks.append(block)
            used.insert(i)
        }

        // Stap 4: koppel elke tekstblok aan dichtstbijzijnd gezicht erboven
        // Ruimere drempel: 40% van de breedte
        var faceNames: [Int: String] = [:]

        for block in mergedBlocks {
            let textCenterX = block.rect.midX
            let textTop = block.rect.minY

            var bestIndex: Int? = nil
            var bestScore: CGFloat = .infinity

            for (i, faceRect) in faceRects.enumerated() {
                // Gezicht moet boven (of licht overlappend met) de naam staan
                guard faceRect.maxY < textTop + faceRect.height * 0.5 else { continue }

                let horizontalDist = abs(faceRect.midX - textCenterX)
                let verticalDist = textTop - faceRect.maxY

                // Score: horizontale afstand weegt zwaarder dan verticale
                let score = horizontalDist * 2 + verticalDist
                if score < bestScore && horizontalDist < imageSize.width * 0.4 {
                    bestScore = score
                    bestIndex = i
                }
            }

            if let idx = bestIndex {
                if let existing = faceNames[idx] {
                    // Neem de langste versie (meeste info)
                    if block.text.count > existing.count {
                        faceNames[idx] = block.text
                    }
                } else {
                    faceNames[idx] = block.text
                }
            }
        }

        // Stap 5: bouw resultaat
        return faceRects.enumerated().map { (i, rect) in
            let cropped = cropFace(from: image, rect: rect)
            return DetectedFace(
                id: UUID(),
                boundingBox: rect,
                croppedImage: cropped,
                detectedName: faceNames[i]
            )
        }
    }
    func detectFaces(in image: UIImage) async -> [DetectedFace] {
        // Normaliseer de oriëntatie eerst
        let normalized = image.normalizedImage()
        guard let cgImage = normalized.cgImage else { return [] }

        return await withCheckedContinuation { continuation in
            let request = VNDetectFaceRectanglesRequest { request, _ in
                guard let results = request.results as? [VNFaceObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
                let faces = results.map { obs -> DetectedFace in
                    let bb = obs.boundingBox
                    let rect = CGRect(
                        x: bb.minX * imageSize.width,
                        y: (1 - bb.maxY) * imageSize.height,
                        width: bb.width * imageSize.width,
                        height: bb.height * imageSize.height
                    )
                    let cropped = cropFace(from: normalized, rect: rect)
                    return DetectedFace(id: UUID(), boundingBox: rect, croppedImage: cropped)
                }
                continuation.resume(returning: faces)
            }

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up)
            try? handler.perform([request])
        }
    }
    func processPhoto(_ image: UIImage) async {
        let normalized = image.normalizedImage()  // ← normaliseer hier
        await MainActor.run { isProcessing = true }
        let faces = await detectFacesAndNames(in: image)
        await MainActor.run {
            classPhotoImage = normalized
            detectedFaces = faces
            isProcessing = false
            showingPhotoView = true
        }
    }
    func cropFace(from image: UIImage, rect: CGRect) -> UIImage? {
        let paddingX = rect.width * 0.5
        let paddingTop = rect.height * 0.7
        let paddingBottom = rect.height * 0.2  // minder onderaan = geen naam
        let paddedRect = CGRect(
            x: rect.minX - paddingX,
            y: rect.minY - paddingTop,
            width: rect.width + paddingX * 2,
            height: rect.height + paddingTop + paddingBottom
        )
        let clipped = paddedRect.intersection(CGRect(origin: .zero, size: image.size))
        guard let cgImage = image.cgImage,
              let cropped = cgImage.cropping(to: clipped) else { return nil }
        return UIImage(cgImage: cropped)
    }
    
    func saveFaces(_ tagged: [TaggedFace]) {
        guard let classGroup = classGroup else { return }
        let existingNames = Set(classGroup.students.map { $0.name.lowercased() })
        
        for face in tagged where face.isNew {
            guard !existingNames.contains(face.name.lowercased()) else { continue }
            let student = Student(
                name: face.name,
                faceImageData: face.croppedImage?.jpegData(compressionQuality: 0.8)
            )
            classGroup.students.append(student)
        }
        store.save()
        showingPhotoView = false
    }
}

struct StatPill: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
    }
}

struct StudentThumbnail: View {
    let student: Student

    var body: some View {
        VStack(spacing: 6) {
            ZStack(alignment: .topTrailing) {
                if let img = student.faceImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                } else {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 72, height: 72)
                        .overlay(
                            Image(systemName: "person.fill")
                                .foregroundStyle(.white.opacity(0.3))
                        )
                }

                if student.isLearned {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color(hex: "66BB6A"))
                        .background(Circle().fill(Color(hex: "0A0E1A")))
                        .offset(x: 4, y: -4)
                }
            }

            Text(student.name.components(separatedBy: " ").first ?? student.name)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
                .frame(width: 72)
        }
    }
}

// MARK: - Supporting types

struct DetectedFace: Identifiable {
    let id: UUID
    let boundingBox: CGRect
    let croppedImage: UIImage?
    var detectedName: String? = nil  // ← nieuw
}

struct TaggedFace {
    let studentId: Int
    let name: String
    let croppedImage: UIImage?
    let isNew: Bool
}
