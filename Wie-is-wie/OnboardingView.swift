import SwiftUI

struct OnboardingView: View {
    @Binding var showOnboarding: Bool
    @AppStorage("showOnboardingAtStartup") var showAtStartup: Bool = true
    var store: ClassStore

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0A0E1A"), Color(hex: "0D1B2A")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 12) {
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(
                            LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .padding(.top, 40)

                    Text("Welkom bij Wie-is-Wie")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Leer de namen van je leerlingen\nsnel en eenvoudig.")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 32)

                Spacer()

                // Voorbeeld foto's
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        VStack(spacing: 6) {
                            Image("onboarding_classphoto")
                                .resizable()
                                .scaledToFill()
                                .frame(height: 160)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                )
                            Text("Groepsfoto")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.4))
                        }

                        VStack(spacing: 6) {
                            Image("onboarding_sample")
                                .resizable()
                                .scaledToFill()
                                .frame(height: 160)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color(hex: "4FC3F7").opacity(0.4), lineWidth: 1)
                                )
                            Text("Met namen → automatisch")
                                .font(.system(size: 12))
                                .foregroundStyle(Color(hex: "4FC3F7").opacity(0.7))
                        }
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 11))
                        Text("Namen zelf invoeren")
                        Spacer()
                        Text("Namen automatisch herkend")
                        Image(systemName: "arrow.right")
                            .font(.system(size: 11))
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.3))
                }
                .padding(.horizontal, 24)

                Spacer()

                // Stappen
                VStack(spacing: 12) {
                    OnboardingStep(number: "1", icon: "photo.on.rectangle.angled",
                                   text: "Importeer een klasfoto met namen")
                    OnboardingStep(number: "2", icon: "hand.tap",
                                   text: "Koppel gezichten aan namen — of laat de app het automatisch doen")
                    OnboardingStep(number: "3", icon: "rectangle.on.rectangle.angled",
                                   text: "Oefen met flashcards tot je iedereen kent")
                }
                .padding(.horizontal, 32)

                Spacer()

                // Acties
                VStack(spacing: 16) {
                    Button(action: { showOnboarding = false }) {
                        Text("Aan de slag")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(colors: [Color(hex: "4FC3F7"), Color(hex: "7C4DFF")],
                                               startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    Button(action: {
                        // Verwijder bestaande demoklas als die er al is
                        if let idx = store.classes.firstIndex(where: { $0.name == "🎓 Demoklas" }) {
                            store.deleteClass(at: IndexSet(integer: idx))
                        }
                        store.createDemoClass()
                        showOnboarding = false
                    }) {
                        Text("Demoklas opnieuw laden")
                            .font(.system(size: 15))
                            .foregroundStyle(Color(hex: "4FC3F7"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(hex: "4FC3F7").opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color(hex: "4FC3F7").opacity(0.3), lineWidth: 1)
                            )
                    }
                    Toggle(isOn: $showAtStartup) {
                        Text("Toon bij opstarten")
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .tint(Color(hex: "4FC3F7"))
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct OnboardingStep: View {
    let number: String
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 44, height: 44)
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(Color(hex: "4FC3F7"))
            }

            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
    }
}
