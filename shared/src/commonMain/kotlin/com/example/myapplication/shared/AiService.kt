package com.example.myapplication.shared

import io.ktor.client.request.*
import io.ktor.client.statement.*
import io.ktor.http.*
import kotlinx.serialization.json.*

object AiService {
    private const val backendUrl = "https://multisearch-ai-backend.onrender.com"

    private suspend fun requestProvider(platform: String, prompt: String): String {
        return try {
            val payload = buildJsonObject {
                put("platform", platform)
                putJsonArray("messages") {
                    add(buildJsonObject {
                        put("content", prompt)
                        put("time", "")
                        put("isFromAI", false)
                    })
                }
            }

            val response: HttpResponse = kmpHttpClient.post("$backendUrl/api/ai/chat") {
                contentType(ContentType.Application.Json)
                accept(ContentType.Application.Json)
                setBody(payload.toString())
            }

            val responseText = response.bodyAsText()
            if (!response.status.isSuccess()) {
                val detail = runCatching {
                    Json.parseToJsonElement(responseText).jsonObject["error"]?.jsonPrimitive?.content
                }.getOrNull()
                "$platform is temporarily unavailable (${response.status.value}). ${detail ?: "Please try again."}"
            } else {
                val answer = Json.parseToJsonElement(responseText).jsonObject["response"]?.jsonPrimitive?.content.orEmpty()
                if (answer.isBlank()) "$platform returned an empty response. Please try again."
                else cleanAiResponseText(answer)
            }
        } catch (error: Exception) {
            "$platform connection error: ${error.message ?: "Unable to reach the MultiAI server."}"
        }
    }

    suspend fun fetchGeminiAiResponse(prompt: String): String =
        requestProvider("Gemini", prompt)

    suspend fun fetchHuggingFaceAiResponse(prompt: String): String =
        requestProvider("Hugging Face", prompt)

    suspend fun fetchOpenRouterAiResponse(prompt: String): String =
        requestProvider("OpenRouter", prompt)

    suspend fun fetchCerebrasAiResponse(prompt: String): String =
        requestProvider("Cerebras", prompt)

    suspend fun fetchJudgeAiResponse(prompt: String): String =
        requestProvider("Judge AI", prompt)
}
