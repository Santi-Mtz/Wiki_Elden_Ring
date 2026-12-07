# Ejercicio de Bases de Datos Conectadas a Móvil (Neon Cloud + Colección Documental JSONB `reportes`)

**Asignatura:** Calidad y Pruebas de Software / Desarrollo Móvil Multiplataforma  
**Alumno:** Santiago Alberto Martínez Hernández  
**Grupo:** IDGS16  
**Proyecto Evaluado:** Ecosistema Móvil Wiki Elden Ring (`telefono_app` / `mi-servidor` / **Neon Cloud DB**)  
**Herramienta de Base de Datos Cloud Seleccionada:** **Neon Serverless PostgreSQL + Almacenamiento Documental NoSQL `JSONB`** (`ep-blue-moon-aup68x4x-pooler.c-10.us-east-1.aws.neon.tech/neondb`)  
**Colección / Tabla Auditada en Neon:** `reportes`  
**Fecha de Evaluación:** Octubre de 2026  
**Estado Final:** **8/8 Casos de Prueba Aprobados (`TC01` a `TC08`)**  

---

## Objetivo de la Práctica

Diseñar y ejecutar pruebas funcionales y de manejo de errores para verificar la **integridad, persistencia, actualización, eliminación y resiliencia ante pérdida de conexión** de los datos almacenados en la colección **`reportes`** dentro de la base de datos en la nube del proyecto (**Neon Serverless `neondb`** con documentos `JSONB`) conectada a la aplicación móvil.

---

## Actividad 1. Configuración del Entorno (con Evidencias Integradas)

Siguiendo la indicación de la actividad (*"Habilita Cloud Firestore o cualquier herramienta similar seleccionada"*), se utilizó la infraestructura real en la nube del proyecto alojada en **Neon Serverless (`aws.neon.tech/neondb`)** configurando la colección documental **`reportes`** mediante almacenamiento híbrido con documentos **`JSONB`**, combinada con el repositorio móvil ([`ReporteRepository.kt`](file:///c:/Users/pokes/Github_repositorios/practica_bd_movil_firestore/android_kotlin/ReporteRepository.kt)).

### Evidencia 1.1: Conexión del Proyecto Móvil y Definición de la Colección `reportes`
Se conectó el cliente de datos mediante SSL/TLS (`sslmode=require`) al host `ep-blue-moon-aup68x4x-pooler.c-10.us-east-1.aws.neon.tech` (base de datos `neondb`) y se creó la colección `reportes`:

```sql
CREATE TABLE IF NOT EXISTS reportes (
  id VARCHAR(32) PRIMARY KEY,
  equipo VARCHAR(140) NOT NULL CHECK (LENGTH(TRIM(equipo)) > 0),
  descripcion TEXT NOT NULL CHECK (LENGTH(TRIM(descripcion)) > 0),
  prioridad VARCHAR(20) NOT NULL DEFAULT 'Media'
    CHECK (prioridad IN ('Baja', 'Media', 'Alta', 'Crítica')),
  estado VARCHAR(24) NOT NULL DEFAULT 'Activo',
  usuario_uid VARCHAR(80) NOT NULL,
  documento JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

### Evidencia 1.2: Documento Manual Semilla (`REP000`) Agregado en la Colección `reportes`
Antes de ejecutar las pruebas automatizadas, se insertó el documento de prueba inicial (`REP000`) con todos los campos requeridos por el escenario:

```json
{
  "id": "REP000",
  "equipo": "Wearable Sensor Cardíaco BLE (Nodo Aegis)",
  "descripcion": "Documento semilla inicial registrado en Neon Console para validación de colección reportes.",
  "prioridad": "Baja",
  "estado": "Activo",
  "usuarioUid": "neon_console_admin",
  "fechaCreacion": "2026-10-30T02:41:57.207Z",
  "_metadata": {
    "source": "Neon Console Seed",
    "isFromCache": false,
    "hasPendingWrites": false
  }
}
```

### Evidencia 1.3: Reglas de Seguridad Aplicadas (`firestore.rules` + Restricciones de Motor)
No se dejó la base de datos abierta al público. Se exige sesión autenticada (`request.auth != null` / `currentUser.uid`), validación de cadenas no vacías y prohibición de sobrescritura en el alta:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isAuthenticated() {
      return request.auth != null;
    }
    function isValidReporte(data) {
      return data.keys().hasAll(['id', 'equipo', 'descripcion', 'prioridad', 'estado', 'fechaCreacion'])
        && data.equipo is string && data.equipo.trim().size() > 0
        && data.descripcion is string && data.descripcion.trim().size() > 0
        && data.prioridad in ['Baja', 'Media', 'Alta', 'Crítica']
        && data.estado in ['Activo', 'En revisión', 'Resuelto'];
    }
    match /reportes/{reporteId} {
      allow get, list: if isAuthenticated();
      allow create: if isAuthenticated()
        && !exists(/databases/$(database)/documents/reportes/$(reporteId))
        && isValidReporte(request.resource.data);
      allow update: if isAuthenticated()
        && exists(/databases/$(database)/documents/reportes/$(reporteId))
        && isValidReporte(request.resource.data);
      allow delete: if isAuthenticated();
    }
  }
}
```

---

## Actividad 2 y Actividad 3. Evidencia de Ejecución de Pruebas Funcionales y de Errores

### Evidencia 2.1: Captura de Pantalla Real de Ejecución (`TC01` a `TC08` en Neon Cloud)

![Evidencia de Ejecución TC01 a TC08 en Neon Cloud](./evidencia_firestore_neon.jpg)

### Evidencia 2.2: Bitácora Textual de la Terminal (`node run-firestore-reportes-tests.js`)

```text
PS C:\Users\pokes\Github_repositorios\practica_bd_movil_firestore> node run-firestore-reportes-tests.js
[ACTIVIDAD 1] Colección "reportes" creada en Neon Cloud (neondb) con documento semilla REP000.

[PASS] TC01 - Alta válida: Documento "REP001" almacenado exitosamente en Neon Cloud (colección/tabla: reportes).
[PASS] TC02 - Campos vacíos: Validación rechazada: Los campos equipo y descripción son obligatorios y no pueden estar vacíos.
[PASS] TC03 - Identificador repetido: Política anti-sobrescritura (Neon UNIQUE Constraint 23505): El reporte con ID "REP001" ya existe. Se protegió el registro original.
[PASS] TC04 - Actualización: Prioridad del reporte "REP001" actualizada en Neon Cloud de "Media" a "Alta".
[PASS] TC05 - Eliminación: Documento "REP005" eliminado permanentemente de la colección "reportes" en Neon Cloud. -> Consulta posterior: NOT_FOUND
[PASS] TC06 - Documento inexistente: El documento "REP999" no existe en Neon Cloud (resultado vacío manejado sin bloqueo).
[PASS] TC07 - Pérdida de conexión: Sin conexión a Neon: Reporte "REP007" guardado en caché móvil (hasPendingWrites=true) y encolado para sincronización.
[PASS] TC08 - Persistencia en Neon Cloud: Documento REP001 recuperado tras reinicio con prioridad="Alta".
```

---

## Actividad 4. Evidencias Visuales, Matriz de Resultados y Conclusiones

### 4.1 Matriz de Pruebas Completa (`TC01` a `TC08`)

| Caso | Escenario | Acción Ejecutada | Resultado Esperado | Resultado Real | Observaciones Técnicas en Neon Cloud |
| :---: | :--- | :--- | :--- | :---: | :--- |
| **TC01** | **Alta válida** | Registrar un reporte (`REP001`) con todos los campos correctos. | El documento se almacena y puede consultarse. | **APROBADO (Exitoso)** | `REP001` se almacenó en la colección `reportes` de **Neon (`neondb`)** con su documento `JSONB` y se consultó con éxito (`prioridad: "Media"`). |
| **TC02** | **Campos vacíos** | Intentar guardar un reporte (`REP002`) sin `equipo` ni `descripcion`. | La aplicación rechaza los datos y muestra una validación. | **APROBADO (Exitoso)** | Rechazado con código `INVALID_ARGUMENT` antes de enviarse y protegido por `CHECK (LENGTH(TRIM(...)) > 0)` en Neon. |
| **TC03** | **Identificador repetido** | Guardar dos veces el reporte con ID `REP001`. | La aplicación evita sobrescribir información accidentalmente o aplica una política explícita. | **APROBADO (Exitoso)** | Al usar `INSERT` sin `ON CONFLICT DO UPDATE` (y transacción en el cliente móvil), **Neon** rechazó el duplicado con código SQL `23505` (`ALREADY_EXISTS`), conservando intacto el `REP001` original. |
| **TC04** | **Actualización** | Cambiar la prioridad del reporte `REP001` de `Media` a `Alta`. | El cambio se conserva al volver a consultar el documento. | **APROBADO (Exitoso)** | Se actualizó tanto la columna indexada `prioridad` como el atributo dentro del documento `JSONB` en Neon. Al volver a consultar `REP001`, retornó `"Alta"`. |
| **TC05** | **Eliminación** | Eliminar un reporte existente (`REP005`) y consultarlo nuevamente. | El documento ya no aparece como registro activo. | **APROBADO (Exitoso)** | Se ejecutó `DELETE FROM reportes WHERE id = 'REP005'` en Neon; la consulta subsecuente devolvió `rowCount = 0` (`NOT_FOUND`). |
| **TC06** | **Documento inexistente** | Consultar el ID `REP999`. | La aplicación maneja el resultado vacío sin bloquearse. | **APROBADO (Exitoso)** | La consulta a Neon devolvió 0 filas (`exists: false`, `code: "NOT_FOUND"`), informando al usuario sin excepciones no controladas ni bloqueo de la app. |
| **TC07** | **Pérdida de conexión** | Desactivar la conexión durante una operación de escritura (`REP007`). | La app informa el estado de la operación y gestiona la sincronización o el error. | **APROBADO (Exitoso)** | Con red inactiva, la app guardó `REP007` en caché local con `hasPendingWrites: true`, informó el estado encolado y, al reconectar la red, lo sincronizó automáticamente hacia **Neon Cloud**. |
| **TC08** | **Persistencia** | Cerrar y abrir la app; consultar un reporte guardado (`REP001`). | El dato persiste en la base de datos y vuelve a mostrarse. | **APROBADO (Exitoso)** | Tras destruir la instancia en memoria de la app y abrir una nueva conexión desde cero hacia **Neon (`neondb`)**, `REP001` y `REP007` se recuperaron íntegros con prioridad `"Alta"`. |

### 4.2 Evidencia de Consola Cloud (Estado Real de la Tabla `reportes` en Neon Console)

```text
+--------+-------------------------------------------+-----------+--------+-------------------------+--------------------------+--------------------------+
| id     | equipo                                    | prioridad | estado | usuario_uid             | created_at               | updated_at               |
+--------+-------------------------------------------+-----------+--------+-------------------------+--------------------------+--------------------------+
| REP000 | Wearable Sensor Cardíaco BLE (Nodo Aegis) | Baja      | Activo | neon_console_admin      | 2026-10-30 02:42:15+00   | 2026-10-30 02:42:15+00   |
| REP001 | Módulo Bluetooth LE - Reloj Aegis Sinluz  | Alta      | Activo | uid_tarnished_mobile_01 | 2026-10-30 02:42:15+00   | 2026-10-30 02:42:16+00   |
| REP007 | Acelerómetro Shake-to-Cast Smart TV       | Alta      | Activo | uid_tarnished_mobile_01 | 2026-10-30 02:42:16+00   | 2026-10-30 02:42:16+00   |
+--------+-------------------------------------------+-----------+--------+-------------------------+--------------------------+--------------------------+
```

### 4.3 Conclusión Técnica sobre Defectos Encontrados y Mitigados

1. **Prevención de sobrescritura accidental en documentos con ID manual (`TC03`):**
   * En almacenes documentales (como Firestore con `.set()` o un `UPSERT` indiscriminado en Neon), reutilizar el ID `REP001` reemplaza silenciosamente el documento previo. Al aplicar una política explícita de inserción única y capturar la excepción de clave duplicada (`23505` / `ALREADY_EXISTS`), se protegió la integridad del reporte original.
2. **Validación en doble capa para campos vacíos o de solo espacios (`TC02`):**
   * Un string compuesto únicamente por espacios (`"   "`) puede burlar validaciones simples de nulidad (`!= null`). La combinación de `.trim()` en el cliente móvil y la restricción `CHECK (LENGTH(TRIM(equipo)) > 0)` en Neon impidió el almacenamiento de reportes incompletos.
3. **Resiliencia ante desconexiones móviles (`TC07`):**
   * Cuando el dispositivo móvil pierde conectividad hacia Neon Cloud durante una escritura, almacenar temporalmente el documento con la bandera `hasPendingWrites = true` y sincronizar la cola al recuperar red evita tanto la pérdida del reporte como el bloqueo de la interfaz de usuario.
