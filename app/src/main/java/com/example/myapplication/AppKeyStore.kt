package com.example.myapplication

import android.content.Context
import android.content.SharedPreferences
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey

/**
 * Device-local encrypted storage for provider credentials.
 *
 * Existing values in the earlier plain SharedPreferences file are migrated
 * once, without changing their contents, then the legacy file is cleared.
 */
object AppKeyStore {
    private const val LEGACY_PREFS = "multiai_provider_keys"
    private const val SECURE_PREFS = "multiai_provider_keys_secure"

    @Volatile
    private var preferences: SharedPreferences? = null

    @Synchronized
    fun initialize(context: Context) {
        if (preferences != null) return

        val appContext = context.applicationContext
        val masterKey = MasterKey.Builder(appContext)
            .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
            .build()

        val secure = EncryptedSharedPreferences.create(
            appContext,
            SECURE_PREFS,
            masterKey,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
        )

        // Preserve any keys saved by the earlier app version.
        val legacy = appContext.getSharedPreferences(LEGACY_PREFS, Context.MODE_PRIVATE)
        val legacyValues = legacy.all
        if (legacyValues.isNotEmpty()) {
            val editor = secure.edit()
            legacyValues.forEach { (key, value) ->
                if (value is String && secure.getString(key, null) == null) {
                    editor.putString(key, value)
                }
            }
            editor.apply()
            legacy.edit().clear().apply()
        }

        preferences = secure
    }

    fun get(key: String): String =
        preferences?.getString(key, "").orEmpty()

    fun set(key: String, value: String) {
        preferences?.edit()?.putString(key, value.trim())?.apply()
    }
}
