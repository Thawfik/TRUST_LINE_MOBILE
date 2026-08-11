package com.example.trust_line

import android.os.Build
import android.telecom.Call
import android.telecom.CallScreeningService

/**
 * Récupère le numéro de chaque appel entrant, sans que l'utilisateur ait à le
 * saisir.
 *
 * Android confie ce service à l'application qui détient le rôle
 * `ROLE_CALL_SCREENING` — un seul filtre d'appels à la fois sur le téléphone,
 * accordé explicitement par l'utilisateur. C'est la voie officielle pour un
 * identifiant d'appelant, et celle qu'attend Google Play.
 *
 * **Trustline ne bloque ni ne rejette aucun appel.** La réponse laisse
 * systématiquement passer : l'application informe, la décision de décrocher
 * reste à l'utilisateur. Rejeter automatiquement un appel sur la foi d'un
 * score, avec les faux positifs que cela suppose, ferait manquer des appels
 * légitimes — un travers autrement plus grave que l'arnaque qu'on prévient.
 */
class TrustlineCallScreeningService : CallScreeningService() {

    override fun onScreenCall(details: Call.Details) {
        // On ne s'intéresse qu'aux appels entrants. `callDirection` n'existe
        // qu'à partir d'Android 10 ; en deçà, le service n'est de toute façon
        // sollicité que pour les appels entrants.
        val entrant = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            details.callDirection == Call.Details.DIRECTION_INCOMING

        if (entrant) {
            val numero = details.handle?.schemeSpecificPart.orEmpty()
            AppelEntrant.signaler(applicationContext, numero)
        }

        // Réponse neutre : ni blocage, ni rejet, ni suppression de la
        // notification d'appel. Une réponse est obligatoire, faute de quoi le
        // système considère le service comme défaillant.
        respondToCall(details, CallResponse.Builder().build())
    }
}