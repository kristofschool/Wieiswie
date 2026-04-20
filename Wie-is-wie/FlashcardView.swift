import SwiftUI

struct ResultFlashView: View {
    let correct: Bool

    var body: some View {
        ZStack {
            (correct ? Color(hex: "66BB6A") : Color(hex: "E53935"))
                .opacity(0.15)
                .ignoresSafeArea()

            Image(systemName: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(correct ? Color(hex: "66BB6A") : Color(hex: "E53935"))
        }
        .allowsHitTesting(false)
        .transition(.opacity)
    }
}

struct FlashcardView: View {
    let students: [Student]
    let store: ClassStore
    @Environment(\.dismiss) var dismiss
    @State private var queue: [Student] = []
    @State private var currentIndex = 0
    @State private var isRevealed = false
    @State private var cardOffset: CGFloat = 0
    @State private var cardRotation: Double = 0
    @State private var cardOpacity: Double = 1
    @State private var showResult: Bool = false
    @State private var lastCorrect: Bool = false
    @State private var sessionCorrect = 0
    @State private var sessionTotal = 0
    @State private var isFinished = false

    var current: Student? {
        guard currentIndex < queue.count else { return nil }
        return queue[currentIndex]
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
                    VStack(spacing: 16) {
                        progressBar

                        Spacer()

                        flashcard(for: student)
                            .offset(x: cardOffset)
                            .rotationEffect(.degrees(cardRotation))
                            .opacity(cardOpacity)
                            .onTapGesture {
                                if !isRevealed {
                                    withAnimation(.spring(response: 0.4)) { isRevealed = true }
                                }
                            }

                        Spacer()

                        if isRevealed {
                            answerButtons
                        } else {
                            revealButton
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                }

                if showResult {
                    ResultFlashView(correct: lastCorrect)
                }
            }
            .navigationTitle("Oefenen")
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
        .onAppear { queue = students.shuffled() }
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
        }
    }

    func flashcard(for student: Student) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "141C2F"), Color(hex: "1A2540")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.4), radius: 20, y: 10)
                .overlay(
                    RoundedRectangle(cornerRadius: 28)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )

            VStack(spacing: 24) {
                if let img = student.faceImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 260, height: 260)
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .stroke(
                                    LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                                    lineWidth: 3
                                )
                        )
                        .shadow(color: Color(hex: "4FC3F7").opacity(0.3), radius: 16)
                } else {
                    Circle()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: 260, height: 260)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 64))
                                .foregroundStyle(.white.opacity(0.3))
                        )
                }

                if isRevealed {
                    Text(student.name)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.8).combined(with: .opacity),
                            removal: .opacity
                        ))
                } else {
                    Text("Wie is dit?")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white.opacity(0.3))
                        .italic()
                }

                VStack(spacing: 6) {
                    HStack(spacing: 4) {
                        ForEach(0..<3) { i in
                            Image(systemName: i < student.correctStreak ? "star.fill" : "star")
                                .font(.system(size: 14))
                                .foregroundStyle(i < student.correctStreak ? Color(hex: "FFA726") : .white.opacity(0.2))
                        }
                    }
                    Text(streakLabel(for: student.correctStreak))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            .padding(40)
        }
        .frame(height: 420)
    }

    var revealButton: some View {
        Text("Tik op de kaart om te onthullen")
            .font(.system(size: 14))
            .foregroundStyle(.white.opacity(0.3))
            .padding(.bottom, 8)
    }

    var answerButtons: some View {
        HStack(spacing: 16) {
            Button(action: { recordAnswer(correct: false) }) {
                VStack(spacing: 6) {
                    Image(systemName: "xmark")
                        .font(.system(size: 24, weight: .bold))
                    Text("Fout")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Color(hex: "E53935").opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(hex: "E53935").opacity(0.4), lineWidth: 1)
                )
            }

            Button(action: { recordAnswer(correct: true) }) {
                VStack(spacing: 6) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 24, weight: .bold))
                    Text("Correct")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Color(hex: "66BB6A").opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(hex: "66BB6A").opacity(0.4), lineWidth: 1)
                )
            }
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

                let remaining = students.filter { !$0.isLearned }.count
                if remaining > 0 {
                    Text("\(remaining) leerlingen nog niet volledig gekend")
                        .font(.system(size: 14))
                        .foregroundStyle(Color(hex: "FFA726"))
                } else {
                    Text("Alle leerlingen gekend! 🎉")
                        .font(.system(size: 14))
                        .foregroundStyle(Color(hex: "66BB6A"))
                }
            }

            VStack(spacing: 12) {
                Button(action: {
                    let notLearned = students.filter { !$0.isLearned }
                    if !notLearned.isEmpty {
                        queue = notLearned.shuffled()
                        currentIndex = 0
                        isRevealed = false
                        sessionCorrect = 0
                        sessionTotal = 0
                        isFinished = false
                    }
                }) {
                    Text("Opnieuw oefenen")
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
                    Text("Terug naar klas")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .padding(.horizontal, 32)

            Spacer()
        }
    }

    // MARK: - Logic

    func streakLabel(for streak: Int) -> String {
        switch streak {
        case 0: return "Nog niet correct beantwoord"
        case 1: return "1× correct — nog 2× voor gekend"
        case 2: return "2× correct — nog 1× voor gekend"
        default: return "Gekend! ✓"
        }
    }

    func recordAnswer(correct: Bool) {
        guard let student = current else { return }

        student.recordAnswer(correct: correct)
        store.save()
        lastCorrect = correct
        sessionTotal += 1
        if correct { sessionCorrect += 1 }

        withAnimation(.easeIn(duration: 0.15)) { showResult = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeOut(duration: 0.2)) { showResult = false }
        }

        let direction: CGFloat = correct ? -400 : 400
        withAnimation(.easeInOut(duration: 0.35)) {
            cardOffset = direction
            cardRotation = correct ? -8 : 8
            cardOpacity = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            advance()
        }
    }

    func advance() {
        cardOffset = 400
        cardRotation = 0
        cardOpacity = 0
        isRevealed = false

        withAnimation(.easeOut(duration: 0.3)) {
            currentIndex += 1
            cardOffset = 0
            cardOpacity = 1
        }

        if currentIndex >= queue.count {
            isFinished = true
        }
    }
}
