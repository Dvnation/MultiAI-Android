import SwiftUI
import Shared
import Security

struct ProviderReply: Identifiable {
    let id = UUID()
    let name: String
    let text: String
}

struct ContentView: View {
    @State private var geminiKey = KeychainStore.read("gemini")
    @State private var huggingFaceKey = KeychainStore.read("huggingface")
    @State private var openRouterKey = KeychainStore.read("openrouter")
    @State private var cerebrasKey = KeychainStore.read("cerebras")
    @AppStorage("multiai_multisearch") private var multiSearchEnabled = false
    @State private var selectedTab = 0
    @State private var inputPrompt = ""
    @State private var isLoading = false
    @State private var isSwitchingProvider = false
    @State private var replies: [ProviderReply] = []
    @State private var showSettings = false

    private let accent = Color(red: 0.38, green: 0.32, blue: 0.88)
    private var providerNames: [String] { ["Gemini", "Hugging Face", "OpenRouter", "Cerebras"] }
    private var activeProvider: String { providerNames[selectedTab] }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("MultiAI").font(.system(size: 27, weight: .bold)).foregroundStyle(Color.primary)
                        Text("One prompt. Multiple perspectives.").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { showSettings = true } label: {
                        Image(systemName: "slider.horizontal.3").font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(accent).padding(11).background(accent.opacity(0.10)).clipShape(Circle())
                    }
                }
                .padding(.horizontal, 18).padding(.top, 8)

                Toggle(isOn: $multiSearchEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MultiSearch").font(.system(size: 15, weight: .semibold))
                        Text(multiSearchEnabled ? "Searching all configured providers together" : "Using the selected provider")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .tint(accent).padding(.horizontal, 18)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(providerNames.enumerated()), id: \.offset) { index, name in
                            Button { selectedTab = index } label: {
                                Text(name).font(.system(size: 12, weight: .semibold))
                                    .padding(.horizontal, 13).padding(.vertical, 9)
                                    .background(selectedTab == index ? accent : Color(.secondarySystemBackground))
                                    .foregroundStyle(selectedTab == index ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }.padding(.horizontal, 16)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if replies.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "bubble.left.and.bubble.right")
                                    .font(.system(size: 34)).foregroundStyle(accent)
                                Text("Start a conversation").font(.headline)
                                Text("Ask \(multiSearchEnabled ? "all configured providers" : activeProvider) a question.")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 55)
                        }
                        ForEach(replies) { reply in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(reply.name.uppercased()).font(.caption.weight(.bold)).foregroundStyle(accent)
                                Text(reply.text).font(.system(size: 15)).foregroundStyle(.primary).textSelection(.enabled)
                            }
                            .padding(15).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 17))
                        }
                        if isLoading { HStack(spacing: 8) { ProgressView(); Text(isSwitchingProvider ? "Switching AI…" : "Working…").font(.caption).foregroundStyle(.secondary) }.padding(.vertical, 8) }
                    }.padding(.horizontal, 16).padding(.vertical, 8)
                }

                HStack(spacing: 10) {
                    TextField("Message \(multiSearchEnabled ? "MultiAI" : activeProvider)…", text: $inputPrompt, axis: .vertical)
                        .lineLimit(1...5).padding(12)
                        .background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 16))
                    Button(action: sendPrompt) {
                        Image(systemName: "arrow.up").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 44, height: 44).background(accent).clipShape(Circle())
                    }.disabled(inputPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
                }.padding(.horizontal, 16).padding(.bottom, 10)
            }
            .background(Color(.systemBackground))
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showSettings) { settingsSheet }
            .onChange(of: geminiKey) { newValue in KeychainStore.save(newValue, for: "gemini") }
            .onChange(of: huggingFaceKey) { newValue in KeychainStore.save(newValue, for: "huggingface") }
            .onChange(of: openRouterKey) { newValue in KeychainStore.save(newValue, for: "openrouter") }
            .onChange(of: cerebrasKey) { newValue in KeychainStore.save(newValue, for: "cerebras") }
        }
        .tint(accent)
    }

    private var settingsSheet: some View {
        NavigationStack {
            Form {
                Section("Provider API keys") {
                    SecureField("Gemini API key", text: $geminiKey)
                    SecureField("Hugging Face token", text: $huggingFaceKey)
                    SecureField("OpenRouter API key", text: $openRouterKey)
                    SecureField("Cerebras API key", text: $cerebrasKey)
                }
                Section {
                    Text("Keys are stored locally on this device. Do not share screenshots containing them.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showSettings = false } } }
        }
    }

    private func apiKey(for provider: String) -> String {
        switch provider {
        case "Gemini": return geminiKey
        case "Hugging Face": return huggingFaceKey
        case "OpenRouter": return openRouterKey
        case "Cerebras": return cerebrasKey
        default: return ""
        }
    }

    private func request(_ provider: String, prompt: String) async -> String {
        switch provider {
        case "Gemini":
            return (try? await AiService.shared.fetchGeminiAiResponse(prompt: prompt, apiKey: geminiKey)) ?? "Gemini request failed. Please try again."
        case "Hugging Face":
            return (try? await AiService.shared.fetchHuggingFaceAiResponse(prompt: prompt, apiKey: huggingFaceKey)) ?? "Hugging Face request failed. Please try again."
        case "OpenRouter":
            return (try? await AiService.shared.fetchOpenRouterAiResponse(prompt: prompt, apiKey: openRouterKey)) ?? "OpenRouter request failed. Please try again."
        default:
            return (try? await AiService.shared.fetchCerebrasAiResponse(prompt: prompt, apiKey: cerebrasKey)) ?? "Cerebras request failed. Please try again."
        }
    }

    private func isProviderFailure(_ response: String) -> Bool {
        let value = response.lowercased()
        return [
            "api error", "request error", "request failed", "connection error",
            "connection problem", "temporarily unavailable", "temporarily busy",
            "service temporarily unavailable", "rate-limited", "rate limited",
            "authentication error", "not configured", "empty response", "unable to connect"
        ].contains(where: { value.contains($0) })
    }

    private func sendPrompt() {
        let prompt = inputPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isLoading else { return }
        inputPrompt = ""
        isLoading = true
        isSwitchingProvider = false
        replies.append(ProviderReply(name: "You", text: prompt))

        Task {
            var results: [ProviderReply] = []
            if multiSearchEnabled {
                async let gemini = request("Gemini", prompt: prompt)
                async let huggingFace = request("Hugging Face", prompt: prompt)
                async let openRouter = request("OpenRouter", prompt: prompt)
                async let cerebras = request("Cerebras", prompt: prompt)
                let values = await (gemini, huggingFace, openRouter, cerebras)
                results = [
                    ProviderReply(name: "Gemini", text: values.0),
                    ProviderReply(name: "Hugging Face", text: values.1),
                    ProviderReply(name: "OpenRouter", text: values.2),
                    ProviderReply(name: "Cerebras", text: values.3)
                ]
            } else {
                let order = [activeProvider] + providerNames.filter { $0 != activeProvider }
                var finalReply: ProviderReply?
                var lastFailure = ""

                for provider in order {
                    guard !apiKey(for: provider).isEmpty else { continue }
                    if provider != activeProvider { isSwitchingProvider = true }
                    let response = await request(provider, prompt: prompt)
                    if !isProviderFailure(response) {
                        finalReply = ProviderReply(name: provider, text: response)
                        break
                    }
                    lastFailure = response
                }

                results = [finalReply ?? ProviderReply(
                    name: "MultiAI",
                    text: lastFailure.isEmpty
                        ? "No AI provider is configured. Add an API key in Settings."
                        : lastFailure
                )]
            }

            replies.append(contentsOf: results)
            isLoading = false
            isSwitchingProvider = false
        }
    }
}

#Preview { ContentView() }


/// Small Keychain wrapper for provider API keys. Credentials are not stored in UserDefaults.
private enum KeychainStore {
    private static let service = Bundle.main.bundleIdentifier ?? "com.example.myapplication.iosApp"

    static func read(_ account: String) -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
           let data = result as? Data,
           let value = String(data: data, encoding: .utf8) {
            return value
        }

        // Migrate any API key previously stored in UserDefaults.
        let legacyKey = "multiai_\(account)_key"
        let legacyValue = UserDefaults.standard.string(forKey: legacyKey) ?? ""
        if !legacyValue.isEmpty {
            save(legacyValue, for: account)
            UserDefaults.standard.removeObject(forKey: legacyKey)
        }
        return legacyValue
    }

    static func save(_ value: String, for account: String) {
        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(baseQuery as CFDictionary)
        guard !value.isEmpty, let data = value.data(using: .utf8) else { return }
        var attributes = baseQuery
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(attributes as CFDictionary, nil)
    }
}
