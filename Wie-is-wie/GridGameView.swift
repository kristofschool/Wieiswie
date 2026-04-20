import SwiftUI

struct GridGameView: View {
    let students: [Student]
    let store: ClassStore
    @Environment(\.dismiss) var dismiss

    @State private var queue: [Student] = []
    @State private var currentIndex = 0
    @State private var options: [Student] = []
    @State private var selectedId: UUID? = nil
    @State private var isCorrect: Bool? = nil
    @State private var sessionCorrect = 0
    @State private var sessionTotal = 0
    @State private var isFinished = false
    @State private var shakeWrong = false

    var current: Student? {
        guard currentIndex < queue.count else { return nil }
        return queue[currentIndex]
    }

    var gridColumns: [GridItem] {
        let count = min(options.count, 6)
        let cols = count <= 4 ? 2 : 3
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: cols)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "0A0E1A"), Color(hex: "0D1B2A")],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                if isFinished {
                    finishedView
                } else if let student = current {
                    VStack(spacing: 20) {
                        progressBar

                        // Naam om te raden
                        VStack(spacing: 8) {
                            Text("Wie is...")
                                .font(.system(size: 16))
                                .foregroundStyle(.white.opacity(0.4))
                            Text(student.name)
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .transition(.asymmetric(
                                    insertion: .scale(scale: 0.8).combined(with: .opacity),
                                    removal: .opacity
                                ))
                                .id(student.id)
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal, 24)

                        // Grid van gezichten
                        LazyVGrid(columns: gridColumns, spacing: 12) {
                            ForEach(options) { option in
                                FaceGridCell(
                                    student: option,
                                    state: cellState(for: option),
                                    onTap: { handleTap(option) }
                                )
                            }
                        }
                        .padding(.horizontal, 24)
                        .modifier(ShakeEffect(animating: shakeWrong))

                        Spacer()
                    }
                    .padding(.top, 16)
                }
            }
            .navigationTitle("Wie is het?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Stop") {
                        store.save()
                        dismiss()
                    }
                    .foregroundStyle(.white.opacity(0.7))
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { setupGame() }
    }

    // MARK: - Subviews

    var progressBar: some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(currentIndex + 1) / \(queue.count)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                Text("\(sessionCorrect) correct")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(hex: "66BB6A"))
            }
            .padding(.horizontal, 24)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: geo.size.width * (Double(currentIndex) / Double(max(queue.count, 1))))
                        .animation(.easeInOut, value: currentIndex)
                }
            }
            .frame(height: 4)
            .padding(.horizontal, 24)
        }
    }

    var finishedView: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color(hex: "66BB6A").opacity(0.15))
                    .frame(width: 120, height: 120)
                Image(systemName: "star.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(Color(hex: "FFA726"))
            }

            VStack(spacing: 12) {
                Text("Ronde afgerond!")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(sessionCorrect) van \(sessionTotal) correct")
                    .font(.system(size: 17))
                    .foregroundStyle(.white.opacity(0.6))
            }

            VStack(spacing: 12) {
                Button(action: { setupGame() }) {
                    Text("Opnieuw spelen")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Button(action: {
                    store.save()
                    dismiss()
                }) {
                    Text("Terug")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .padding(.horizontal, 32)

            Spacer()
        }
    }

    // MARK: - Logic

    func cellState(for option: Student) -> FaceGridCell.CellState {
        guard let selected = selectedId else { return .idle }
        if option.id == selected {
            return isCorrect == true ? .correct : .wrong
        }
        if isCorrect == false && option.id == current?.id {
            return .reveal
        }
        return .idle
    }

    func setupGame() {
        queue = students.shuffled()
        currentIndex = 0
        sessionCorrect = 0
        sessionTotal = 0
        isFinished = false
        selectedId = nil
        isCorrect = nil
        loadOptions()
    }

    func loadOptions() {
        guard let student = current else { return }
        // 4 of 6 opties afhankelijk van aantal leerlingen
        let count = min(students.count, students.count >= 6 ? 6 : 4)
        var pool = students.filter { $0.id != student.id }.shuffled().prefix(count - 1)
        var result = Array(pool) + [student]
        result.shuffle()
        options = result
    }

    func handleTap(_ option: Student) {
        guard selectedId == nil, let student = current else { return }
        selectedId = option.id
        let correct = option.id == student.id

        withAnimation(.spring(response: 0.3)) {
            isCorrect = correct
        }

        student.recordAnswer(correct: correct)
        sessionTotal += 1
        if correct { sessionCorrect += 1 }

        UIImpactFeedbackGenerator(style: correct ? .heavy : .rigid).impactOccurred()

        if !correct {
            withAnimation(.default) { shakeWrong = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                shakeWrong = false
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            advance()
        }
    }

    func advance() {
        withAnimation {
            selectedId = nil
            isCorrect = nil
            currentIndex += 1
        }

        if currentIndex >= queue.count {
            store.save()
            isFinished = true
        } else {
            loadOptions()
        }
    }
}

// MARK: - Face Grid Cell

struct FaceGridCell: View {
    enum CellState { case idle, correct, wrong, reveal }

    let student: Student
    let state: CellState
    let onTap: () -> Void

    var borderColor: Color {
        switch state {
        case .idle: return .white.opacity(0.08)
        case .correct: return Color(hex: "66BB6A")
        case .wrong: return Color(hex: "E53935")
        case .reveal: return Color(hex: "FFA726")
        }
    }

    var overlay: String? {
        switch state {
        case .correct: return "checkmark.circle.fill"
        case .wrong: return "xmark.circle.fill"
        case .reveal: return "lightbulb.fill"
        default: return nil
        }
    }

    var overlayColor: Color {
        switch state {
        case .correct: return Color(hex: "66BB6A")
        case .wrong: return Color(hex: "E53935")
        case .reveal: return Color(hex: "FFA726")
        default: return .clear
        }
    }

    var body: some View {
        Button(action: onTap) {
            ZStack {
                if let img = student.faceImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.08))
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(.white.opacity(0.3))
                        )
                }

                // Tint overlay bij antwoord
                if state != .idle {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(overlayColor.opacity(0.25))
                }

                // Icoon
                if let icon = overlay {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: icon)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(overlayColor)
                                .background(Circle().fill(Color(hex: "0A0E1A")).padding(2))
                                .padding(8)
                        }
                        Spacer()
                    }
                }

                // Border
                RoundedRectangle(cornerRadius: 16)
                    .stroke(borderColor, lineWidth: state == .idle ? 1 : 2.5)
            }
            .aspectRatio(1, contentMode: .fit)
            .scaleEffect(state == .correct ? 1.05 : state == .wrong ? 0.95 : 1.0)
            .animation(.spring(response: 0.3), value: state)
        }
        .buttonStyle(.plain)
        .disabled(state != .idle)
    }
}

// MARK: - Shake Effect

struct ShakeEffect: GeometryEffect {
    var animating: Bool
    var amount: CGFloat = 10
    var shakesPerUnit = 3
    var animatableData: CGFloat {
        get { animating ? 1 : 0 }
        set { }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let translation = amount * sin(animatableData * .pi * CGFloat(shakesPerUnit))
        return ProjectionTransform(CGAffineTransform(translationX: translation, y: 0))
    }
}
