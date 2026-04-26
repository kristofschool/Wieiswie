import SwiftUI


struct ContentView: View {
    @EnvironmentObject var store: ClassStore
    @State private var showingAddClass = false
    @State private var showingAllStudents = false
    @State private var newClassName = ""
    @AppStorage("showOnboardingAtStartup") var showAtStartup: Bool = true
    @State private var showOnboarding: Bool = false
    
    var body: some View {
        ZStack {
            NavigationStack {
                ZStack {
                    LinearGradient(
                        colors: [Color(hex: "0A0E1A"), Color(hex: "0D1B2A")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea()
                    
                    if store.classes.isEmpty {
                        EmptyStateView(onAdd: { showingAddClass = true })
                    } else {
                        ScrollView {
                            VStack(spacing: 16) {
                                
                                // Alle leerlingen kaart
                                let allStudents = store.classes.flatMap { $0.students }
                                if !allStudents.isEmpty {
                                    Button(action: {
                                        showingAllStudents = true
                                    }) {
                                        AllStudentsCard(students: allStudents)
                                    }
                                    .buttonStyle(.plain)
                                }
                                
                                ForEach(store.classes) { classGroup in
                                    // ... rest blijft hetzelfde
                                    NavigationLink(destination: ClassDetailView(classGroupId: classGroup.id, store: store)) {
                                        ClassCard(classGroup: classGroup)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            withAnimation {
                                                if let index = store.classes.firstIndex(where: { $0.id == classGroup.id }) {
                                                    store.deleteClass(at: IndexSet(integer: index))
                                                }
                                            }
                                        } label: {
                                            Label("Klas verwijderen", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                            .padding()
                        }
                    }
                }
                .navigationTitle("Wie-is-Wie")
                .navigationBarTitleDisplayMode(.large)
                .toolbarColorScheme(.dark, for: .navigationBar)
                .toolbar {
                    if !store.classes.isEmpty {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(action: { showingAddClass = true }) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: { showOnboarding = true }) {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                }
                .alert("Nieuwe klas", isPresented: $showingAddClass) {
                    TextField("bv. 6A Wiskunde", text: $newClassName)
                    Button("Annuleer", role: .cancel) { newClassName = "" }
                    Button("Aanmaken") {
                        guard !newClassName.isEmpty else { return }
                        store.addClass(name: newClassName)
                        newClassName = ""
                    }
                }
            }
            .preferredColorScheme(.dark)
            .sheet(isPresented: $showingAllStudents) {
                let allStudents = store.classes.flatMap { $0.students }
                let toStudy = allStudents.filter { !$0.isLearned }
                FlashcardView(students: toStudy.isEmpty ? allStudents.shuffled() : toStudy.shuffled(), store: store)
            }
            .onAppear {
                if showAtStartup {
                    showOnboarding = true
                }
            }
        }
        .blur(radius: showOnboarding ? 8 : 0)
        .animation(.easeInOut(duration: 0.3), value: showOnboarding)
        .allowsHitTesting(!showOnboarding)
        
        if showOnboarding {
            OnboardingView(showOnboarding: $showOnboarding, store: store)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.3), value: showOnboarding)
        }
        
    }
}
struct ClassCard: View {
    let classGroup: ClassGroup
    @State private var appeared = false

    var learnedCount: Int {
        classGroup.students.filter { $0.isLearned }.count
    }

    var total: Int { classGroup.students.count }

    var progress: Double {
        guard total > 0 else { return 0 }
        return Double(learnedCount) / Double(total)
    }

    var previewStudents: [Student] {
        Array(classGroup.students.prefix(5))
    }

    var body: some View {
        HStack(spacing: 16) {
            // Progress ring
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 4)
                    .frame(width: 52, height: 52)
                Circle()
                    .trim(from: 0, to: appeared ? progress : 0)
                    .stroke(
                        LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 52, height: 52)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.8), value: appeared)

                Text("\(total)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            // Naam + voortgang
            VStack(alignment: .leading, spacing: 4) {
                Text(classGroup.name)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Text(total == 0 ? "Nog geen leerlingen" : "\(learnedCount)/\(total) gekend")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            // Miniatuurtjes
            if !previewStudents.isEmpty {
                HStack(spacing: -10) {
                    ForEach(previewStudents) { student in
                        if let img = student.faceImage {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 34, height: 34)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color(hex: "0D1B2A"), lineWidth: 2))
                        } else {
                            Circle()
                                .fill(Color.white.opacity(0.1))
                                .frame(width: 34, height: 34)
                                .overlay(Circle().stroke(Color(hex: "0D1B2A"), lineWidth: 2))
                        }
                    }
                    // +N badge als er meer zijn
                    if total > 5 {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.12))
                                .frame(width: 34, height: 34)
                                .overlay(Circle().stroke(Color(hex: "0D1B2A"), lineWidth: 2))
                            Text("+\(total - 5)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                }
            }

            Image(systemName: "chevron.right")
                .foregroundStyle(.white.opacity(0.3))
                .font(.system(size: 14, weight: .semibold))
                .padding(.leading, 4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
        .onAppear { appeared = true }
    }
}
struct AllStudentsCard: View {
    let students: [Student]
    @State private var appeared = false

    var learnedCount: Int { students.filter { $0.isLearned }.count }
    var progress: Double {
        guard !students.isEmpty else { return 0 }
        return Double(learnedCount) / Double(students.count)
    }
    var previewStudents: [Student] { Array(students.shuffled().prefix(5)) }

    var body: some View {
        HStack(spacing: 16) {
            // Icoon
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 4)
                    .frame(width: 52, height: 52)
                Circle()
                    .trim(from: 0, to: appeared ? progress : 0)
                    .stroke(
                        LinearGradient(colors: [Color(hex: "FFA726"), Color(hex: "FF5722")],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 52, height: 52)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.8), value: appeared)

                Image(systemName: "person.3.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color(hex: "FFA726"))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Alle leerlingen")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(learnedCount)/\(students.count) gekend")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            // Miniatuurtjes
            HStack(spacing: -10) {
                ForEach(previewStudents) { student in
                    if let img = student.faceImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 34, height: 34)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color(hex: "0D1B2A"), lineWidth: 2))
                    }
                }
                if students.count > 5 {
                    ZStack {
                        Circle()
                            .fill(Color(hex: "FFA726").opacity(0.2))
                            .frame(width: 34, height: 34)
                            .overlay(Circle().stroke(Color(hex: "0D1B2A"), lineWidth: 2))
                        Text("+\(students.count - 5)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(hex: "FFA726"))
                    }
                }
            }

            Image(systemName: "chevron.right")
                .foregroundStyle(.white.opacity(0.3))
                .font(.system(size: 14, weight: .semibold))
                .padding(.leading, 4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(colors: [Color(hex: "FFA726").opacity(0.3), Color(hex: "FF5722").opacity(0.3)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1
                        )
                )
        )
        .onAppear { appeared = true }
    }
}
struct EmptyStateView: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 64))
                .foregroundStyle(
                    LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                )

            VStack(spacing: 8) {
                Text("Geen klassen nog")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Maak een klas aan en voeg\nde klasfoto toe om te starten.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
            }

            Button(action: onAdd) {
                Label("Klas toevoegen", systemImage: "plus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(Capsule())
            }
            Spacer()
            Text("© \(String(Calendar.current.component(.year, from: Date()))) Kristof De Beer")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.12))
                .padding(.bottom, 8)
        }
        .padding(40)
    }
}
