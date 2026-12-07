package com.eldenring.telefono_app.data.firestore

import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.FirebaseFirestoreSettings
import com.google.firebase.firestore.PersistentCacheSettings
import com.google.firebase.firestore.Source
import kotlinx.coroutines.tasks.await

/**
 * Modelo de documento NoSQL para la colección "reportes" en Cloud Firestore.
 */
data class ReporteDocumento(
    val id: String = "",
    val equipo: String = "",
    val descripcion: String = "",
    val prioridad: String = "Media",
    val estado: String = "Activo",
    val usuarioUid: String = "",
    val fechaCreacion: Long = System.currentTimeMillis()
)

sealed class OperacionResultado<out T> {
    data class Exito<T>(val datos: T, val mensaje: String, val desdeCacheOffline: Boolean = false) : OperacionResultado<T>()
    data class Error(val codigo: String, val mensaje: String) : OperacionResultado<Nothing>()
}

/**
 * Repositorio Android en Kotlin conectado a Cloud Firestore (Colección: "reportes").
 * Implementa validaciones locales, control de IDs duplicados mediante transacción,
 * y soporte de persistencia offline.
 */
class ReporteRepository(
    private val firestore: FirebaseFirestore = FirebaseFirestore.getInstance()
) {
    private val coleccion = firestore.collection("reportes")

    init {
        // Habilitar persistencia local para TC07 (Pérdida de conexión) y TC08 (Persistencia al cerrar app)
        val settings = FirebaseFirestoreSettings.Builder()
            .setLocalCacheSettings(PersistentCacheSettings.newBuilder().build())
            .build()
        firestore.firestoreSettings = settings
    }

    /**
     * TC01 (Alta válida), TC02 (Campos vacíos) y TC03 (Identificador repetido).
     */
    suspend fun crearReporte(reporte: ReporteDocumento): OperacionResultado<ReporteDocumento> {
        // Validación TC02: Rechazar campos vacíos antes de enviar a la red
        if (reporte.id.isBlank() || reporte.equipo.isBlank() || reporte.descripcion.isBlank()) {
            return OperacionResultado.Error(
                codigo = "VALIDATION_EMPTY_FIELDS",
                mensaje = "Validación fallida: Los campos ID, equipo y descripción son obligatorios."
            )
        }

        val docRef = coleccion.document(reporte.id.trim())

        return try {
            // TC03: Transacción atómica para evitar sobrescribir un ID existente (ej. REP001)
            firestore.runTransaction { transaction ->
                val snapshot = transaction.get(docRef)
                if (snapshot.exists()) {
                    throw IllegalStateException("DUPLICATE_ID: El reporte con ID ${reporte.id} ya existe.")
                }
                transaction.set(docRef, reporte)
            }.await()

            OperacionResultado.Exito(
                datos = reporte,
                mensaje = "Reporte ${reporte.id} almacenado correctamente en la colección 'reportes'."
            )
        } catch (e: IllegalStateException) {
            OperacionResultado.Error(
                codigo = "DUPLICATE_ID",
                mensaje = "Política de integridad: No se permite sobrescribir el ID existente '${reporte.id}'."
            )
        } catch (e: Exception) {
            OperacionResultado.Error(
                codigo = "FIRESTORE_WRITE_ERROR",
                mensaje = "Operación encolada o con error de red: ${e.localizedMessage}"
            )
        }
    }

    /**
     * TC01, TC06 (Documento inexistente REP999) y TC08 (Persistencia).
     */
    suspend fun consultarReportePorId(id: String, source: Source = Source.DEFAULT): OperacionResultado<ReporteDocumento> {
        return try {
            val snapshot = coleccion.document(id.trim()).get(source).await()
            if (!snapshot.exists()) {
                return OperacionResultado.Error(
                    codigo = "DOCUMENT_NOT_FOUND",
                    mensaje = "No se encontró ningún documento activo con el ID '$id'."
                )
            }
            val doc = snapshot.toObject(ReporteDocumento::class.java)!!
            val esOffline = snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites()
            OperacionResultado.Exito(
                datos = doc,
                mensaje = "Reporte '$id' consultado con éxito.",
                desdeCacheOffline = esOffline
            )
        } catch (e: Exception) {
            OperacionResultado.Error(
                codigo = "QUERY_ERROR",
                mensaje = "Error al consultar el documento '$id': ${e.localizedMessage}"
            )
        }
    }

    /**
     * TC04 (Actualización de prioridad Media -> Alta).
     */
    suspend fun actualizarPrioridad(id: String, nuevaPrioridad: String): OperacionResultado<ReporteDocumento> {
        val docRef = coleccion.document(id.trim())
        return try {
            val snapshot = docRef.get().await()
            if (!snapshot.exists()) {
                return OperacionResultado.Error(
                    codigo = "DOCUMENT_NOT_FOUND",
                    mensaje = "No se puede actualizar '$id' porque no existe."
                )
            }
            docRef.update("prioridad", nuevaPrioridad).await()
            val actualizado = docRef.get().await().toObject(ReporteDocumento::class.java)!!
            OperacionResultado.Exito(
                datos = actualizado,
                mensaje = "Prioridad de '$id' actualizada a '$nuevaPrioridad'."
            )
        } catch (e: Exception) {
            OperacionResultado.Error(
                codigo = "UPDATE_ERROR",
                mensaje = "Error al actualizar prioridad: ${e.localizedMessage}"
            )
        }
    }

    /**
     * TC05 (Eliminación de reporte existente y verificación).
     */
    suspend fun eliminarReporte(id: String): OperacionResultado<Unit> {
        val docRef = coleccion.document(id.trim())
        return try {
            val snapshot = docRef.get().await()
            if (!snapshot.exists()) {
                return OperacionResultado.Error(
                    codigo = "DOCUMENT_NOT_FOUND",
                    mensaje = "El documento '$id' no existe."
                )
            }
            docRef.delete().await()
            OperacionResultado.Exito(
                datos = Unit,
                mensaje = "Reporte '$id' eliminado permanentemente de la colección 'reportes'."
            )
        } catch (e: Exception) {
            OperacionResultado.Error(
                codigo = "DELETE_ERROR",
                mensaje = "Error al eliminar reporte '$id': ${e.localizedMessage}"
            )
        }
    }
}

