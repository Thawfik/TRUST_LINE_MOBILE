package com.example.trust_line

import android.content.Context
import android.content.Intent

/**
 * Point de rencontre entre le service de filtrage et l'application Flutter.
 *
 * Le [TrustlineCallScreeningService] est démarré par le système, parfois alors
 * qu'aucune activité n'est vivante. Le numéro est donc écrit sur le disque —
 * pour que l'application le retrouve si elle s'ouvre après coup — *et* diffusé
 * par un broadcast, pour l'application déjà à l'écran.
 *
 * Seul le dernier numéro est conservé, et il est effacé dès qu'il a été
 * consommé : le but est de vérifier un appel en cours, pas de tenir un journal
 * des appels de l'utilisateur.
 */
object AppelEntrant {
    const val ACTION_APPEL_ENTRANT = "com.example.trust_line.APPEL_ENTRANT"
    const val EXTRA_NUMERO = "numero"

    private const val PREFERENCES = "trustline.appel_entrant"
    private const val CLE_NUMERO = "dernier_numero"
    private const val CLE_HORODATAGE = "dernier_horodatage"

    /** Au-delà, le numéro mémorisé concerne un appel révolu : on l'ignore. */
    private const val FRAICHEUR_MS = 2 * 60 * 1000L

    fun signaler(contexte: Context, numero: String) {
        if (numero.isBlank()) return

        contexte
            .getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .edit()
            .putString(CLE_NUMERO, numero)
            .putLong(CLE_HORODATAGE, System.currentTimeMillis())
            .apply()

        // setPackage : le numéro appelant est une donnée personnelle, elle ne
        // doit pas être diffusée aux autres applications installées.
        val intention = Intent(ACTION_APPEL_ENTRANT)
            .putExtra(EXTRA_NUMERO, numero)
            .setPackage(contexte.packageName)
        contexte.sendBroadcast(intention)
    }

    /** Dernier numéro reçu, ou `null` s'il n'y en a pas ou s'il a vieilli. */
    fun dernierNumero(contexte: Context): String? {
        val preferences =
            contexte.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val numero = preferences.getString(CLE_NUMERO, null) ?: return null
        val horodatage = preferences.getLong(CLE_HORODATAGE, 0L)
        if (System.currentTimeMillis() - horodatage > FRAICHEUR_MS) {
            oublier(contexte)
            return null
        }
        return numero
    }

    fun oublier(contexte: Context) {
        contexte
            .getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .edit()
            .remove(CLE_NUMERO)
            .remove(CLE_HORODATAGE)
            .apply()
    }
}