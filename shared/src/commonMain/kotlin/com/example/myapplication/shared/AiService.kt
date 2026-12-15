package com.example.myapplication.shared

import io.ktor.client.request.*
import io.ktor.client.statement.*
import io.ktor.http.*
import kotlinx.serialization.json.*
import kotlinx.coroutines.delay
import kotlin.random.Random

object AiService {
    private suspend fun openAiCompatible(
        provider: String,
        endpoint: String,
        model: String,
        apiKey: String,
        prompt: String,
        maxTokenField: String = "max_tokens"
    ): String {
        if (apiKey.isBlank()) return "$provider API key is not configured. Add it in Settings."
        return try {
            val payload = JsonObject(mapOf(
                "model" to JsonPrimitive(model),
                "messages" to JsonArray(listOf(
                    JsonObject(mapOf("role" to JsonPrimitive("system"), "content" to JsonPrimitive("You are $provider, a helpful AI assistant. Give accurate, clear answers."))),
                    JsonObject(mapOf("role" to JsonPrimitive("user"), "content" to JsonPrimitive(prompt)))
                )),
                maxTokenField to JsonPrimitive(2048),
                "temperature" to JsonPrimitive(0.7)
            ))
            val response: HttpResponse = kmpHttpClient.post(endpoint) {
                header(HttpHeaders.Authorization, "Bearer $apiKey")
                contentType(ContentType.Application.Json)
                setBody(payload.toString())
            }
            val body = response.bodyAsText()
            if (response.status == HttpStatusCode.OK) {
                val answer = Json.parseToJsonElement(body).jsonObject["choices"]
                    ?.jsonArray?.firstOrNull()?.jsonObject?.get("message")
                    ?.jsonObject?.get("content")?.jsonPrimitive?.content.orEmpty()
                if (answer.isNotBlank()) cleanAiResponseText(answer) else "$provider returned an empty response."
            } else "$provider API error (${response.status.value}): ${body.take(240)}"
        } catch (e: Exception) {
            "$provider connection error: ${e.message ?: "Unable to connect"}"
        }
    }

    suspend fun fetchGeminiAiResponse(prompt: String, apiKey: String): String {
        if (apiKey.isBlank()) return "Gemini API key is not configured. Add it in Settings."

        val models = listOf("gemini-3.8-flash", "gemini-3.5-flash-lite")
        val payload = JsonObject(mapOf(
            "contents" to JsonArray(listOf(JsonObject(mapOf(
                "role" to JsonPrimitive("user"),
                "parts" to JsonArray(listOf(JsonObject(mapOf("text" to JsonPrimitive(prompt)))))
            )))),
            "generationConfig" to JsonObject(mapOf(
                "maxOutputTokens" to JsonPrimitive(2048),
                "temperature" to JsonPrimitive(0.7)
            ))
        ))

        var lastError = "Gemini is temporarily unavailable. Please try again shortly."
        for (model in models) {
            var modelUnavailable = false

            for (attempt in 0..2) {
                var retryDelay: Long? = null
                try {
                    val response: HttpResponse = kmpHttpClient.post(
                        "https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent"
                    ) {
                        header("x-goog-api-key", apiKey)
                        contentType(ContentType.Application.Json)
                        setBody(payload.toString())
                    }
                    val body = response.bodyAsText()

                    if (response.status == HttpStatusCode.OK) {
                        val answer = Json.parseToJsonElement(body).jsonObject["candidates"]?.jsonArray
                            ?.firstOrNull()?.jsonObject?.get("content")?.jsonObject?.get("parts")
                            ?.jsonArray?.firstOrNull()?.jsonObject?.get("text")?.jsonPrimitive?.content.orEmpty()
                        if (answer.isNotBlank()) return cleanAiResponseText(answer)
                        lastError = "Gemini returned an empty response."
                        break
                    }

                    when (response.status.value) {
                        400 -> return "Gemini request error (400). Please check your prompt and try again."
                        401, 403 -> return "Gemini authentication error (${response.status.value}). Check your API key and Google AI Studio access."
                        404 -> {
                            lastError = "Gemini model $model is unavailable."
                            modelUnavailable = true
                        }
                        408, 429, 500, 502, 503, 504 -> {
                            lastError = when (response.status.value) {
                                429 -> "Gemini is temporarily rate-limited (429)."
                                503 -> "Gemini is temporarily busy (503)."
                                else -> "Gemini service temporarily unavailable (${response.status.value})."
                            }
                            if (attempt < 2) {
                                val retryAfter = response.headers[HttpHeaders.RetryAfter]?.toLongOrNull()?.times(1000L)
                                val backoff = (1000L * (1L shl attempt)) + Random.nextLong(0L, 251L)
                                retryDelay = (retryAfter ?: backoff).coerceIn(1000L, 10000L)
                            }
                        }
                        else -> return "Gemini API error (${response.status.value}). Please try again later."
                    }
                } catch (e: Exception) {
                    lastError = "Gemini connection problem. Retrying..."
                    if (attempt < 2) {
                        retryDelay = (1000L * (1L shl attempt)) + Random.nextLong(0L, 251L)
                    }
                }

                if (modelUnavailable) break
                if (retryDelay != null) delay(retryDelay!!)
                else break
            }
        }
        return lastError
    }

    suspend fun fetchOpenRouterAiResponse(prompt: String, apiKey: String): String =
        openAiCompatible("OpenRouter", "https://openrouter.ai/api/v1/chat/completions", "openai/gpt-oss-20b", apiKey, prompt)

    suspend fun fetchHuggingFaceAiResponse(prompt: String, apiKey: String): String =
        openAiCompatible("Hugging Face", "https://router.huggingface.co/v1/chat/completions", "Qwen/Qwen3-4B-Thinking-2507", apiKey, prompt)

    suspend fun fetchCerebrasAiResponse(prompt: String, apiKey: String): String =
        openAiCompatible("Cerebras", "https://api.cerebras.ai/v1/chat/completions", "gpt-oss-120b", apiKey, prompt, "max_completion_tokens")
}
