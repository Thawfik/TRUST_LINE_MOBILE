package com.example.trust_line

import android.app.role.RoleManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Expose le filtrage d'appels natif à l'application Flutter.
 *
 * Deux canaux :
 *
 * * `trustline/appel_entrant` (méthodes) — état du rôle de filtrage, demande
 *   d'activation, et récupération du dernier numéro pour l'application qui
 *   s'ouvre alors que le téléphone sonne déjà ;
 * * `trustline/appel_entrant/flux` (événements) — les numéros au fil de l'eau,
 *   pour l'application déjà à l'écran.
 */
class MainActivity : FlutterActivity() {

    private companion object {
        const val CANAL_METHODES = "trustline/appel_entrant"
        const val CANAL_FLUX = "trustline/appel_entrant/flux"
        const val CODE_DEMANDE_ROLE = 4711
    }

    private var recepteur: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messager = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messager, CANAL_METHODES).setMethodCallHandler { appel, resultat ->
            when (appel.method) {
                "estPrisEnCharge" -> resultat.success(estPrisEnCharge())
                "filtrageActif" -> resultat.success(filtrageActif())
                "demanderFiltrage" -> resultat.success(demanderFiltrage())
                "dernierNumero" -> resultat.success(AppelEntrant.dernierNumero(this))
                "oublierDernierNumero" -> {
                    AppelEntrant.oublier(this)
                    resultat.success(null)
                }
                else -> resultat.notImplemented()
            }
        }

        EventChannel(messager, CANAL_FLUX).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, evenements: EventChannel.EventSink?) {
                    recepteur = object : BroadcastReceiver() {
                        override fun onReceive(contexte: Context?, intention: Intent?) {
                            val numero = intention?.getStringExtra(AppelEntrant.EXTRA_NUMERO)
                            if (!numero.isNullOrBlank()) evenements?.success(numero)
                        }
                    }
                    val filtre = IntentFilter(AppelEntrant.ACTION_APPEL_ENTRANT)
                    // Diffusion interne à l'application : non exportée, pour que
                    // le numéro appelant ne soit pas lisible par une autre app.
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        registerReceiver(recepteur, filtre, Context.RECEIVER_NOT_EXPORTED)
                    } else {
                        @Suppress("UnspecifiedRegisterReceiverFlag")
                        registerReceiver(recepteur, filtre)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    recepteur?.let { unregisterReceiver(it) }
                    recepteur = null
                }
            }
        )
    }

    override fun onDestroy() {
        // Sans cela, quitter l'écran laisse un récepteur enregistré derrière
        // lui et Android journalise une fuite à chaque rotation.
        recepteur?.let { unregisterReceiver(it) }
        recepteur = null
        super.onDestroy()
    }

    /** Le rôle de filtrage d'appels n'existe qu'à partir d'Android 10. */
    private fun estPrisEnCharge(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            gestionnaireDeRoles()?.isRoleAvailable(RoleManager.ROLE_CALL_SCREENING) == true

    private fun filtrageActif(): Boolean =
        estPrisEnCharge() &&
            gestionnaireDeRoles()?.isRoleHeld(RoleManager.ROLE_CALL_SCREENING) == true

    /**
     * Ouvre la demande système. Le résultat n'est pas attendu ici : l'écran
     * Flutter réinterroge [filtrageActif] à son retour au premier plan, ce qui
     * couvre aussi le cas où l'utilisateur accorde le rôle depuis les réglages.
     */
    private fun demanderFiltrage(): Boolean {
        if (!estPrisEnCharge()) return false
        val gestionnaire = gestionnaireDeRoles() ?: return false
        startActivityForResult(
            gestionnaire.createRequestRoleIntent(RoleManager.ROLE_CALL_SCREENING),
            CODE_DEMANDE_ROLE,
        )
        return true
    }

    private fun gestionnaireDeRoles(): RoleManager? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            getSystemService(RoleManager::class.java)
        } else {
            null
        }
}