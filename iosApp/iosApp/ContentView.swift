import SwiftUI
import Shared

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isFromAI: Bool
}

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var inputPrompt = ""
    @State private var isLoading = false
    @State private var isMultiSearch = false
    @State private var messages: [ChatMessage] = []
    @State private var providerResponses: [String: String] = [:]
    @State private var providerResponseQuestions: [String: String] = [:]

    var activePlatformName: String {
        switch selectedTab {
        case 0: return "Gemini"
        case 1: return "Hugging Face"
        case 2: return "OpenRouter"
        case 3: return "Cerebras"
        default: return "Judge AI"
        }
    }

    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.06, blue: 0.10)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                // Header Bar
                HStack {
                    Text("MultiAI")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)

                    Spacer()

                    Toggle("MultiSearch", isOn: $isMultiSearch)
                        .labelsHidden()
                        .tint(Color(red: 0.46, green: 0.34, blue: 0.84))
                    Text(isMultiSearch ? "MULTI ON" : "MULTI OFF")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(red: 0.72, green: 0.64, blue: 0.96))
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // Platform Selector
                HStack(spacing: 8) {
                    PlatformPill(name: "GEMINI", color: Color(red: 0.46, green: 0.34, blue: 0.84), isSelected: selectedTab == 0) { selectedTab = 0 }
                    PlatformPill(name: "HUGGING FACE", color: Color(red: 0.46, green: 0.34, blue: 0.84), isSelected: selectedTab == 1) { selectedTab = 1 }
                    PlatformPill(name: "OPENROUTER", color: Color(red: 0.46, green: 0.34, blue: 0.84), isSelected: selectedTab == 2) { selectedTab = 2 }
                    PlatformPill(name: "CEREBRAS", color: Color(red: 0.46, green: 0.34, blue: 0.84), isSelected: selectedTab == 3) { selectedTab = 3 }
                    PlatformPill(name: "JUDGE AI", color: Color(red: 0.55, green: 0.36, blue: 0.96), isSelected: selectedTab == 4) { selectedTab = 4 }
                }
                .padding(.horizontal, 12)

                // Chat Messages View
                ScrollViewReader { scrollView in
                    ScrollView {
                        VStack(spacing: 12) {
                            if messages.isEmpty {
                                VStack(spacing: 12) {
                                    Text("🤖")
                                        .font(.system(size: 48))
                                    Text("Ask \(activePlatformName)")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(.white)
                                    Text("Type your prompt below to interact with \(activePlatformName) AI.")
                                        .font(.system(size: 13))
                                        .foregroundColor(.gray)
                                        .multilineTextAlignment(.center)
                                }
                                .padding(30)
                                .background(Color(red: 0.12, green: 0.12, blue: 0.18))
                                .cornerRadius(20)
                                .padding(.top, 40)
                            } else {
                                ForEach(messages) { msg in
                                    HStack {
                                        if !msg.isFromAI { Spacer() }
                                        Text(msg.text)
                                            .font(.system(size: 15))
                                            .padding(14)
                                            .background(msg.isFromAI ? Color(red: 0.16, green: 0.16, blue: 0.24) : Color(red: 0.39, green: 0.40, blue: 0.95))
                                            .foregroundColor(.white)
                                            .cornerRadius(16)
                                        if msg.isFromAI { Spacer() }
                                    }
                                    .padding(.horizontal, 16)
                                }
                            }

                            if isLoading {
                                HStack {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    Text("\(activePlatformName) is thinking...")
                                        .font(.system(size: 13))
                                        .foregroundColor(.gray)
                                    Spacer()
                                }
                                .padding(.horizontal, 20)
                                .padding(.vertical, 8)
                            }
                        }
                    }
                }

                // Prompt Input Box
                HStack(spacing: 10) {
                    TextField("Ask \(activePlatformName)...", text: $inputPrompt)
                        .padding(12)
                        .background(Color(red: 0.14, green: 0.14, blue: 0.20))
                        .foregroundColor(.white)
                        .cornerRadius(16)

                    Button(action: sendPrompt) {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(12)
                            .background(Color(red: 0.46, green: 0.34, blue: 0.84))
                            .cornerRadius(16)
                    }
                    .disabled(inputPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
    }

    func sendPrompt() {
        let trimmed = inputPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let requestedTab = selectedTab
        let runMultiSearch = isMultiSearch && requestedTab != 4
        messages.append(ChatMessage(text: trimmed, isFromAI: false))
        inputPrompt = ""
        isLoading = true

        Task {
            var aiReply = ""
            var newProviderResponses: [String: String] = [:]

            do {
                if runMultiSearch {
                    async let gemini = AiService.shared.fetchGeminiAiResponse(prompt: trimmed)
                    async let huggingFace = AiService.shared.fetchHuggingFaceAiResponse(prompt: trimmed)
                    async let openRouter = AiService.shared.fetchOpenRouterAiResponse(prompt: trimmed)
                    async let cerebras = AiService.shared.fetchCerebrasAiResponse(prompt: trimmed)
                    let results = try await (gemini, huggingFace, openRouter, cerebras)

                    newProviderResponses = [
                        "Gemini": results.0,
                        "Hugging Face": results.1,
                        "OpenRouter": results.2,
                        "Cerebras": results.3
                    ]
                    aiReply = """
                    GEMINI
                    \(results.0)

                    HUGGING FACE
                    \(results.1)

                    OPENROUTER
                    \(results.2)

                    CEREBRAS
                    \(results.3)
                    """
                } else {
                    switch requestedTab {
                    case 0:
                        aiReply = try await AiService.shared.fetchGeminiAiResponse(prompt: trimmed)
                        newProviderResponses["Gemini"] = aiReply
                    case 1:
                        aiReply = try await AiService.shared.fetchHuggingFaceAiResponse(prompt: trimmed)
                        newProviderResponses["Hugging Face"] = aiReply
                    case 2:
                        aiReply = try await AiService.shared.fetchOpenRouterAiResponse(prompt: trimmed)
                        newProviderResponses["OpenRouter"] = aiReply
                    case 3:
                        aiReply = try await AiService.shared.fetchCerebrasAiResponse(prompt: trimmed)
                        newProviderResponses["Cerebras"] = aiReply
                    default:
                        let available = providerResponses
                        let providerNames = ["Gemini", "Hugging Face", "OpenRouter", "Cerebras"]
                        let included = providerNames.filter {
                            !(available[$0] ?? "").isEmpty && providerResponseQuestions[$0] == trimmed
                        }

                        guard !included.isEmpty else {
                            aiReply = "Run MultiSearch for this exact request first so Judge AI can compare matching provider responses."
                            break
                        }

                        let evidence = included.map { name in
                            "\(name) response:\n\(available[name] ?? "")"
                        }.joined(separator: "\n\n")

                        let judgePrompt = """
                        Evaluate the following AI responses to the user's request.

                        USER REQUEST:
                        \(trimmed)

                        PROVIDER RESPONSES:
                        \(evidence)

                        Provide a fair comparison: identify points of agreement and disagreement, assess accuracy and completeness, note any unsupported claims, and give a concise best combined answer. Do not invent missing provider responses.
                        """
                        aiReply = try await AiService.shared.fetchJudgeAiResponse(prompt: judgePrompt)
                    }
                }
            } catch {
                aiReply = "Unable to complete the request. Please try again. (\(error.localizedDescription))"
            }

            await MainActor.run {
                for (provider, response) in newProviderResponses {
                    providerResponses[provider] = response
                    providerResponseQuestions[provider] = trimmed
                }
                messages.append(ChatMessage(text: aiReply, isFromAI: true))
                isLoading = false
            }
        }
    }
}

struct PlatformPill: View {
    let name: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(name)
                .font(.system(size: 10, weight: .bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(isSelected ? color : Color.white.opacity(0.1))
                .foregroundColor(.white)
                .cornerRadius(14)
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
