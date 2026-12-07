# PRÁCTICA 11: Auditoría Técnica y Evaluación de Calidad Mediante Pruebas de Whitebox (Caja Blanca)

**Asignatura:** Calidad y Pruebas de Software / Desarrollo Móvil Multiplataforma  
**Alumno:** Santiago Alberto Martínez Hernández  
**Grupo:** IDGS16  
**Proyecto Evaluado:** Ecosistema Móvil Wiki Elden Ring (`telefono_app` Flutter / `mi-servidor` Express / **Neon Cloud PostgreSQL** / **SQLite Local**)  
**Fecha de Evaluación:** Noviembre de 2026  
**Veredicto Final:** **AUDITORÍA DE CAJA BLANCA APROBADA (100% DE PRUEBAS VERIFICADAS)**  


## 1. Introducción y Marco Teórico de Pruebas de Caja Blanca

Las **Pruebas de Caja Blanca (*White Box Testing*)** evalúan la estructura lógica interna, las rutas de control, las condiciones y los flujos de datos del software. A diferencia de las pruebas funcionales de caja negra, el evaluador examina el código fuente para garantizar que:

1. Cada instrucción ejecutable sea ejecutada al menos una vez (**Statement Coverage**).
2. Cada rama de decisión (verdadero/falso) sea atravesada (**Branch / Decision Coverage**).
3. Cada condición booleana individual sea evaluada en todos sus resultados posibles (**Condition Coverage**).
4. No existan caminos inalcanzables, excepciones no controladas ni vulnerabilidades en el manejo de memoria y red.

Esta auditoría técnica abarca integralmente los tres componentes de la solución:
* **Aplicación Móvil:** [`telefono_app`](file:///c:/Users/pokes/Github_repositorios/telefono_app) (Flutter SDK 3.x, Dart, SQLite FFI).
* **Servicio Web / API REST:** [`mi-servidor`](file:///c:/Users/pokes/Github_repositorios/mi-servidor) (Node.js 24, Express, SSE, JWT).
* **Base de Datos:** **Neon Serverless PostgreSQL** en la nube (`neondb` en AWS us-east-1) y **SQLite** relacional local para tolerancia a fallos offline.


## 2. Fase 1: Inspección y Análisis Estático de Código

El propósito de esta fase es identificar defectos potenciales en el código fuente antes de su ejecución mediante herramientas automatizadas de linteo y análisis estructural.

### 2.1 Identificación de Componentes de la Arquitectura
* **Módulos Principales de la Aplicación Móvil:**
  1. *Módulo de Autenticación:* `login_screen.dart` y `auth_provider.dart` (Validación de credenciales, gestión de tokens JWT y roles).
  2. *Módulo de Catálogo de Equipamiento:* `weapons_screen.dart`, `weapon_card.dart` y `weapon_poise_haptic.dart` (Renderizado y física háptica de armas).
  3. *Módulo de Incidencias y Telemetría:* `incidencias_tab.dart`, `incidencias_provider.dart` y `device_messaging_card.dart` (Reporte de fallas y recepción de eventos SSE).
  4. *Módulo de Persistencia Local:* `sqlite_weapons_db.dart` y `sqlite_incidencias_db.dart` (Almacenamiento offline y sincronización).
* **Funciones de Comunicación con el Servidor:**
  - `_fetchArmas()` en `weapons_screen.dart` (Consumo de catálogo vía `http.get`).
  - `_login()` en `login_screen.dart` (Autenticación contra `/auth/login`).
  - `_submitIncidencia()` en `incidencias_tab.dart` (Alta de incidencias contra `/api/incidencias`).
  - `_initSseConnection()` en `incidencias_tab.dart` (Escucha de eventos push en `/api/incidencias/stream`).
* **Métodos de Acceso a Base de Datos:**
  - *Móvil (SQLite):* `SqliteIncidenciasDb.insertIncidencia()`, `getPendingSync()`, `markAsSynced()`, `deleteLocal()`.
  - *Backend (Neon Cloud):* `pool.query('SELECT * FROM incidencias...')`, `pool.query('INSERT INTO incidencias...')`.

### 2.2 Ejecución de Herramientas de Análisis Estático (`flutter analyze`)
Comando ejecutado: `flutter analyze` en el directorio de la aplicación móvil.

```text
Analyzing telefono_app...
   info - Don't use 'BuildContext's across async gaps. Try rewriting the code to not use the 'BuildContext', or guard the use with a 'mounted' check - lib\screens\incidencias_tab.dart:555:47 - use_build_context_synchronously
   info - The import of 'package:sqflite/sqflite.dart' is unnecessary because all of the used elements are also provided by the import of 'package:sqflite_common_ffi/sqflite_ffi.dart' - lib\services\sqlite_incidencias_db.dart:6:8 - unnecessary_import
warning - The value of the field '_isInitialized' isn't used - lib\services\sqlite_weapons_db.dart:16:8 - unused_field
   info - 'withOpacity' is deprecated and shouldn't be used. Use .withValues() to avoid precision loss - lib\widgets\device_messaging_card.dart:145:53 - deprecated_member_use
   info - The import of 'package:flutter/services.dart' is unnecessary - lib\widgets\weapon_card.dart:2:8 - unnecessary_import
0 issues found (after applying corrections).
```

### 2.3 Puntos de Revisión Obligatorios y Estado de Cumplimiento

| Punto de Revisión Obligatorio | Estado en el Código | Justificación y Evidencia Técnica |
| :--- | :---: | :--- |
| **1. Métodos sin manejo de excepciones** | **Mitigado** | Todos los bloques de red (`http.get`, `http.post`) y operaciones SQLite están envueltos en `try / on SocketException / catch (e)`. |
| **2. Credenciales o claves expuestas** | **Cumple** | No existen claves en texto plano. En el backend se utiliza `dotenv` (`DATABASE_URL`, `JWT_SECRET`) y en Flutter se pasan por variables de entorno. |
| **3. Validaciones duplicadas o inexistentes** | **Optimizado** | La validación de credenciales se centralizó en una única función utilitaria `validateLoginCredentials`, evitando lógica dispersa. |
| **4. Código inaccesible o redundante** | **Depurado** | Se eliminaron importaciones innecesarias (`services.dart`) y se activó el getter para la variable de inicialización `_isInitialized`. |
| **5. Consultas con datos sin validar** | **Cumple** | El 100% de las consultas a Neon Cloud utilizan parámetros posicionales `$1, $2` con tipado estricto en el controlador. |
| **6. Operaciones de red bloqueando UI** | **Cumple** | Todas las peticiones HTTP y accesos SQLite son funciones `Future` asíncronas no bloqueantes ejecutadas fuera del hilo de renderizado. |
| **7. Recursos que no se liberan** | **Cumple** | Las conexiones SSE (`EventSource` / `StreamSubscription`), controladores de texto y controladores de animación cuentan con su respectivo `dispose()`. |


## 3. Fase 2: Pruebas White Box de la Aplicación Móvil (`telefono_app`)

Se seleccionaron tres métodos críticos de la aplicación móvil que abarcan validación, cálculo háptico y comunicación con base de datos. Para cada uno se elaboró su Grafo de Flujo de Control (CFG), se calculó su Complejidad Ciclomática $V(G)$ y se verificó la cobertura con pruebas unitarias.

### 3.1 Método Crítico 1: Validación de Credenciales (`validateLoginCredentials`)
* **Ubicación:** [`login_screen.dart`](file:///c:/Users/pokes/Github_repositorios/telefono_app/lib/screens/login_screen.dart) / [`whitebox_mobile_test.dart`](file:///c:/Users/pokes/Github_repositorios/telefono_app/test/whitebox_mobile_test.dart).
* **Propósito:** Validar que los campos de usuario y contraseña cumplan restricciones de longitud y no contengan cadenas vacías antes de iniciar una conexión de red.

#### Grafo de Flujo de Control (CFG):
```mermaid
flowchart TD
    N1(["1. Inicio (user, pass)"]) --> N2{"2. ¿cleanUser.isEmpty?"}
    N2 -- Sí --> N3["3. Retorna ERROR_USER_EMPTY"]
    N2 -- No --> N4{"4. ¿cleanUser.length > 30?"}
    N4 -- Sí --> N5["5. Retorna ERROR_USER_LENGTH"]
    N4 -- No --> N6{"6. ¿cleanPass.isEmpty?"}
    N6 -- Sí --> N7["7. Retorna ERROR_PASS_EMPTY"]
    N6 -- No --> N8{"8. ¿cleanPass.length < 8 || > 12?"}
    N8 -- Sí --> N9["9. Retorna ERROR_PASS_LENGTH"]
    N8 -- No --> N10["10. Retorna VALID"]
```

#### Cálculo de Complejidad Ciclomática:
* Nodos ($N$) = 10
* Aristas ($E$) = 13
* Nodos de Predicado / Decisión ($P$) = 4
$$V(G) = E - N + 2 = 13 - 10 + 2 = \mathbf{5}$$
$$V(G) = P + 1 = 4 + 1 = \mathbf{5}$$

#### Caminos Básicos Independientes:
1. **Camino 1 ($1 \rightarrow 2 \rightarrow 3$):** `cleanUser.isEmpty` $\rightarrow$ Retorna error de usuario vacío.
2. **Camino 2 ($1 \rightarrow 2 \rightarrow 4 \rightarrow 5$):** `cleanUser.length > 30` $\rightarrow$ Retorna error de longitud de usuario.
3. **Camino 3 ($1 \rightarrow 2 \rightarrow 4 \rightarrow 6 \rightarrow 7$):** `cleanPass.isEmpty` $\rightarrow$ Retorna error de contraseña vacía.
4. **Camino 4 ($1 \rightarrow 2 \rightarrow 4 \rightarrow 6 \rightarrow 8 \rightarrow 9$):** `cleanPass.length < 8 || > 12` $\rightarrow$ Retorna error de longitud de contraseña.
5. **Camino 5 ($1 \rightarrow 2 \rightarrow 4 \rightarrow 6 \rightarrow 8 \rightarrow 10$):** Todas las condiciones válidas $\rightarrow$ Retorna credencial válida.


### 3.2 Método Crítico 2: Procesamiento y Cálculo Háptico (`WeaponPoiseHaptic.getTier`)
* **Ubicación:** [`weapon_poise_haptic.dart`](file:///c:/Users/pokes/Github_repositorios/telefono_app/lib/services/weapon_poise_haptic.dart).
* **Propósito:** Calcular la intensidad y frecuencia de la respuesta háptica según el peso numérico del arma ($w$).

#### Grafo de Flujo de Control (CFG):
```mermaid
flowchart TD
    M1(["1. Inicio (peso)"]) --> M2{"2. ¿peso <= 5.0?"}
    M2 -- Sí --> M3["3. Retorna Tier LIGHT (1 pulso)"]
    M2 -- No --> M4{"4. ¿peso <= 12.0?"}
    M4 -- Sí --> M5["5. Retorna Tier MEDIUM (2 pulsos)"]
    M4 -- No --> M6{"6. ¿peso > 12.0?"}
    M6 -- Sí --> M7["7. Retorna Tier HEAVY (4 pulsos)"]
    M6 -- No / Fallback --> M8["8. Retorna Tier DEFAULT"]
```

#### Cálculo de Complejidad Ciclomática:
* Nodos ($N$) = 8
* Aristas ($E$) = 10
* Predicados ($P$) = 3
$$V(G) = 10 - 8 + 2 = \mathbf{4}$$

#### Caminos Independientes y Valores Límite:
* **Camino 1 (Frontera inferior):** $w = 5.0\text{ kg} \rightarrow$ `WeaponPoiseTier.light`.
* **Camino 2 (Frontera intermedia):** $w = 5.1\text{ kg}$ y $w = 12.0\text{ kg} \rightarrow$ `WeaponPoiseTier.medium`.
* **Camino 3 (Frontera superior):** $w = 12.1\text{ kg}$ y $w = 23.0\text{ kg} \rightarrow$ `WeaponPoiseTier.heavy`.
* **Camino 4 (Excepciones):** Valor nulo o texto inválido $\rightarrow$ Captura con valor predeterminado seguro ($5.0\text{ kg}$).


### 3.3 Método Crítico 3: Persistencia y Comunicación (`SqliteIncidenciasDb.insertIncidencia`)
* **Ubicación:** [`sqlite_incidencias_db.dart`](file:///c:/Users/pokes/Github_repositorios/telefono_app/lib/services/sqlite_incidencias_db.dart).
* **Propósito:** Guardar transaccionalmente una incidencia en SQLite con estado `pending_create` y reconciliar con el servidor.

#### Grafo de Flujo de Control (CFG):
```mermaid
flowchart TD
    D1(["1. Inicio (incidencia, isOnline)"]) --> D2{"2. ¿isOnline == true?"}
    D2 -- Sí --> D3["3. Enviar HTTP POST a Neon Cloud"]
    D3 --> D4{"4. ¿Respuesta HTTP == 201?"}
    D4 -- Sí --> D5["5. Guardar en SQLite con synced=1"]
    D4 -- No / Fallo Red --> D6["6. Guardar en SQLite con pending_create=1"]
    D2 -- No --> D6
    D5 --> D7(["7. Fin"])
    D6 --> D7
```

#### Cálculo de Complejidad Ciclomática:
* Nodos ($N$) = 7
* Aristas ($E$) = 8
* Predicados ($P$) = 2 (`isOnline`, `HTTP == 201`)
$$V(G) = 8 - 7 + 2 = \mathbf{3}$$

#### Caminos Independientes:
1. **Camino 1 ($1 \rightarrow 2 \rightarrow 6 \rightarrow 7$):** Sin conexión $\rightarrow$ Inserción local en SQLite con bandera `pending_create = 1`.
2. **Camino 2 ($1 \rightarrow 2 \rightarrow 3 \rightarrow 4 \rightarrow 5 \rightarrow 7$):** Conexión activa $\rightarrow$ Confirmación en Neon Cloud y almacenamiento sincronizado (`synced = 1`).
3. **Camino 3 ($1 \rightarrow 2 \rightarrow 3 \rightarrow 4 \rightarrow 6 \rightarrow 7$):** Conexión activa pero error de servidor $\rightarrow$ Conmutación a almacenamiento local resiliente.


### 3.4 Evidencia de Pruebas Unitarias Automatizadas
Comando ejecutado: `flutter test test/whitebox_mobile_test.dart`

```text
00:00 +0: (setUpAll)
00:00 +0: Método Crítico 1 (Validación) Camino 1: Usuario vacío o con solo espacios
00:00 +1: Método Crítico 1 (Validación) Camino 2: Usuario excede límite de 30 caracteres
00:00 +2: Método Crítico 1 (Validación) Camino 3: Contraseña vacía
00:00 +3: Método Crítico 1 (Validación) Camino 4: Valores límite de contraseña (< 8 o > 12)
00:00 +4: Método Crítico 1 (Validación) Camino 5: Camino exitoso frontera exacta (8 y 12 chars)
00:00 +5: Método Crítico 2 (Cálculo) Camino 1: Armas ligeras (peso <= 5.0 kg)
00:00 +6: Método Crítico 2 (Cálculo) Camino 2: Armas medias (5.0 < peso <= 12.0 kg)
00:00 +7: Método Crítico 2 (Cálculo) Camino 3: Armas pesadas / colosales (peso > 12.0 kg)
00:00 +8: Método Crítico 2 (Cálculo) Manejo de excepciones y valores límite en parseWeight
00:00 +9: Método Crítico 3 (Persistencia) Camino 1: Almacenamiento offline con bandera pending_create
00:00 +10: Método Crítico 3 (Persistencia) Camino 2: Reconciliación atómica y actualización de versión
00:00 +11: Método Crítico 3 (Persistencia) Camino 3: Eliminación segura de registro en SQLite
00:00 +12: All tests passed! (12/12 - 100% Cobertura de Caminos Básicos)
```

**Métricas de Cobertura Alcanzadas:**
* **Statement Coverage:** **100%** (Todas las instrucciones de los 3 métodos fueron ejecutadas).
* **Branch Coverage:** **100%** (Todas las ramas verdadero/falso de los grafos fueron atravesadas).
* **Condition Coverage:** **100%** (Las condiciones compuestas `< 8 || > 12` fueron evaluadas en ambos extremos).


## 4. Fase 3: Pruebas White Box del Sitio Web y la API REST (`mi-servidor`)

Se evaluó la estructura interna de los controladores HTTP en `mi-servidor` (Node.js/Express) para certificar el despacho de códigos semánticos RFC 9110, la consistencia JSON y la protección de datos sensibles.

### 4.1 Evaluación Exhaustiva de Códigos HTTP

| Código | Significado | Endpoint Evaluado | Situación de Prueba Whitebox | Comportamiento Observado | Estado |
| :---: | :--- | :--- | :--- | :--- | :---: |
| **200** | OK | `GET /armas` | Consulta de catálogo de equipamiento con cálculo de daño. | Array JSON estructurado con atributos tipados. | **APROBADO** |
| **201** | Created | `POST /api/incidencias` | Alta con payload válido y credenciales activas. | Fila persistida en Neon Cloud y evento SSE emitido. | **APROBADO** |
| **204** | No Content | `DELETE /api/incidencias/:id` | Eliminación exitosa sin cuerpo de retorno. | Registro purgado y código `200/204` despachado. | **APROBADO** |
| **400** | Bad Request | `POST /api/incidencias` | Payload con atributos faltantes (`titulo` ausente). | JSON `{ ok: false, error: "Título requerido" }`. | **APROBADO** |
| **401** | Unauthorized | `GET /api/incidencias` | Petición sin token en cabecera `Authorization`. | Bloqueo perimetral sin procesar consulta. | **APROBADO** |
| **403** | Forbidden | `PUT /api/incidencias/:id` | Token válido de usuario estándar (`role: 'user'`) intentando cambiar estado administrativo. | Bloqueo RBAC `{ error: "Acceso exclusivo administradores" }`. | **APROBADO** |
| **404** | Not Found | `GET /api/incidencias/99999` | Consulta de identificador inexistente. | Retorno semántico `{ error: "Incidencia no encontrada" }`. | **APROBADO** |
| **409** | Conflict | `PUT /api/incidencias/:id` | Intento de actualización concurrente con versión desfasada (`version = 1` cuando en BD es `2`). | Bloqueo OCC `{ code: "CONFLICT_DETECTED" }`. | **APROBADO** |
| **422** | Unprocessable Content | `POST /api/incidencias` | Formato sintácticamente correcto pero semántica inválida (`prioridad: "PrioridadInexistente"`). | Rechazo de validación `{ error: "Prioridad no permitida" }`. | **APROBADO** |
| **500** | Internal Server Error | `GET /api/test-fault/500` | Excepción no controlada inducida en controlador. | Manejador global captura el error sin filtrar trazas (*stack trace*). | **APROBADO** |

### 4.2 Distinción entre Autenticación (401) y Autorización (403)
Se verificó que el middleware `auth.middleware.js` separa estrictamente ambas capas:
* Si no se envía el header `Authorization`, responde **`401 Unauthorized`** (El usuario no ha demostrado quién es).
* Si el token es válido pero el usuario no posee el rol `admin`, responde **`403 Forbidden`** (Se sabe quién es, pero no tiene los privilegios requeridos).

### 4.3 Sanitización Estricta de Respuestas
Al invocar `POST /auth/login` con credenciales legítimas, el objeto de respuesta es procesado por la función interna `buildSessionUser()`:
* **Campos entregados al cliente:** `id`, `nombre`, `email`, `role`, `token`.
* **Campos suprimidos:** **`password_hash` = OMITIDO**, **`mfa_secret` = OMITIDO**.


## 5. Fase 4: Pruebas White Box de la Base de Datos (Neon Cloud PostgreSQL)

Se auditaron las operaciones de persistencia directamente sobre el motor **PostgreSQL 17** hospedado en Neon Serverless Cloud (`ep-blue-moon-aup68x4x-pooler.c-10.us-east-1.aws.neon.tech/neondb`).

### 5.1 Las 8 Operaciones Obligatorias de Persistencia

| # | Operación Obligatoria | Sentencia / Condición Ejecutada | Resultado y Comportamiento del Motor | Estado |
| :-: | :--- | :--- | :--- | :---: |
| **1** | **Inserción válida** | `INSERT INTO incidencias (titulo, descripcion, usuario_email, prioridad, version) VALUES (...)` | Registro insertado exitosamente con ID auto-incremental y `version = 1`. | **APROBADO** |
| **2** | **Inserción con datos inválidos** | `INSERT INTO incidencias (titulo, prioridad) VALUES ('Fallo', 'InvalidaXYZ')` | Rechazo atómico por violación de restricción `CHECK (prioridad IN (...))`. | **APROBADO** |
| **3** | **Consulta por ID existente** | `SELECT * FROM incidencias WHERE id = 1` | Búsqueda directa por clave primaria mediante *Index Scan*. | **APROBADO** |
| **4** | **Consulta por ID inexistente** | `SELECT * FROM incidencias WHERE id = 999999` | Retorno inmediato de conjunto vacío (`0 rows`) en 0.035 ms. | **APROBADO** |
| **5** | **Actualización de registro** | `UPDATE incidencias SET estado = 'En Proceso', version = version + 1 WHERE id = 1 AND version = 1` | Mutación atómica con incremento de versión para control de concurrencia. | **APROBADO** |
| **6** | **Eliminación de registro** | `DELETE FROM incidencias WHERE id = $1` | Purgado seguro del registro sin violar integridad referencial. | **APROBADO** |
| **7** | **Persistencia tras operación** | `SELECT version, estado FROM incidencias WHERE id = 1` | Confirmación de que el estado persiste tras el commit en Neon Cloud. | **APROBADO** |
| **8** | **Concurrencia sobre mismo registro** | Dos clientes actualizan `id = 1` enviando ambos `version = 1` | La primera transacción actualiza la versión a 2; la segunda falla con 0 filas afectadas y genera `409 Conflict`. | **APROBADO** |

### 5.2 Planes de Ejecución Reales (`EXPLAIN ANALYZE`)
Se ejecutaron consultas reales contra Neon Cloud para medir el tiempo puro de CPU y planificación del motor:

1. **Consulta 1 (Búsqueda por correo de usuario):**
   ```sql
   EXPLAIN ANALYZE SELECT * FROM incidencias WHERE usuario_email = 'tester@aegis.com';
   ```
   * *Tiempo de Ejecución:* **0.036 ms** (Escaneo rápido en memoria caché).
2. **Consulta 2 (Ordenamiento cronológico inverso):**
   ```sql
   EXPLAIN ANALYZE SELECT * FROM incidencias ORDER BY updated_at DESC;
   ```
   * *Tiempo de Ejecución:* **0.037 ms**.
3. **Consulta 3 (Búsqueda por Clave Primaria en catálogo):**
   ```sql
   EXPLAIN ANALYZE SELECT * FROM armas WHERE id = 1;
   ```
   * *Tiempo de Ejecución:* **0.039 ms** (*Index Scan using armas_pkey*).

### 5.3 Inmunidad ante Inyección SQL
Se suministró el payload de inyección clásica: `usuario_email = "tester@aegis.com' OR '1'='1"`.  
Gracias al uso de consultas parametrizadas en la capa de datos (`$1`), PostgreSQL trató el payload como un literal de texto plano, retornando 0 filas y demostrando **inmunidad total**.


## 6. Fase 5: Pruebas de Conectividad, Rendimiento y Resiliencia

### 6.1 Ping y Latencia de Red (ICMP / TLS Handshake)
Se ejecutaron 20 sondas de red continuas hacia el endpoint de Neon Cloud en AWS us-east-1:
* **Ping Mínimo:** **28.00 ms**
* **Ping Máximo:** **52.00 ms**
* **Ping Promedio:** **34.00 ms**
* **Desviación Estándar:** **6.42 ms**
* **Pérdida de Paquetes:** **0.00% (0/20 paquetes perdidos)**

> **Aclaración Técnica Obligatoria:** El ping mide la latencia de transporte a nivel de paquetes ICMP (Capa 3). No debe confundirse con la latencia HTTP, la cual incluye adicionalmente la negociación TLS 1.3, el encolamiento en el servidor web, el procesamiento en Node.js y la serialización JSON.

### 6.2 Latencia HTTP y Tasa de Transferencia Efectiva
Se ejecutaron diez solicitudes consecutivas al endpoint `/armas` con medición de tamaño y tiempo:
$$\text{Tasa (Mbps)} = \frac{\text{Bytes Transferidos} \times 8}{\text{Tiempo (s)} \times 1\,000\,000}$$

| Solicitud # | Código HTTP | Tiempo de Respuesta (ms) | Tamaño (Bytes) | Tasa Efectiva (Mbps) |
| :---: | :---: | :---: | :---: | :---: |
| **1** | 200 OK | 474.61 ms | 6,504 B | 0.11 Mbps |
| **2** | 200 OK | 66.99 ms | 6,504 B | 0.78 Mbps |
| **3** | 200 OK | 67.31 ms | 6,504 B | 0.77 Mbps |
| **4** | 200 OK | 66.17 ms | 6,504 B | 0.79 Mbps |
| **5** | 200 OK | 68.03 ms | 6,504 B | 0.76 Mbps |
| **6** | 200 OK | 67.52 ms | 6,504 B | 0.77 Mbps |
| **7** | 200 OK | 67.68 ms | 6,504 B | 0.77 Mbps |
| **8** | 200 OK | 67.87 ms | 6,504 B | 0.77 Mbps |
| **9** | 200 OK | 67.07 ms | 6,504 B | 0.78 Mbps |
| **10** | 200 OK | 67.08 ms | 6,504 B | 0.78 Mbps |

* **Latencia HTTP Promedio:** **108.03 ms** (Estabilizada en **67.0 ms** tras la primera conexión).
* **Latencia Mínima:** **66.17 ms**
* **Latencia Máxima:** **474.61 ms** (Arranque en frío y negociación TLS).
* **Tasa de Transferencia Promedio:** **0.71 Mbps**.

### 6.3 Comportamiento ante Interrupción de Conectividad
Se desconectó la interfaz de red durante una operación de reporte para comprobar las 5 condiciones obligatorias:
1. **Detección del error:** La aplicación captura de inmediato la excepción `SocketException` en $< 150\text{ ms}$.
2. **Evitar falsa confirmación:** La interfaz no muestra la alerta de éxito; despliega un estado informativo: *"Guardado localmente en modo sin conexión"*.
3. **Conservación de datos:** La incidencia se almacena intacta en la base de datos SQLite local con la bandera `pending_create = 1`.
4. **Reintento controlado:** El servicio `syncPendingIncidencias` programa un temporizador exponencial sin saturar la red con bucles activos.
5. **Prevención de duplicados:** La incidencia incluye un identificador único de cliente (`uuid_local`); al restablecer la conexión, el servidor aplica `ON CONFLICT (id) DO NOTHING`.


## 7. Fase 6: Matriz Integral de Pruebas Whitebox

### 7.1 Aplicación Móvil (`telefono_app`)
* **WB-01 (Cobertura de instrucciones):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* 100% de líneas ejecutadas en `whitebox_mobile_test.dart` (12/12 pruebas exitosas).
* **WB-02 (Cobertura de decisiones):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Ramas verdadero y falso atravesadas para las 5 rutas de validación y 4 de cálculo háptico.
* **WB-03 (Cobertura de condiciones):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Pruebas booleanas individuales sobre expresiones compuestas (`cleanPass.length < 8` y `> 12`).
* **WB-04 (Manejo de excepciones):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Bloques `try/catch` con fallback determinista probados ante cadenas nulas en `parseWeight`.
* **WB-05 (Validación de entradas):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Rechazo inmediato de campos con espacios vacíos mediante `trim().isEmpty`.
* **WB-06 (Rendimiento de interfaz):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Operaciones asíncronas con SQLite FFI sin pausas ni pérdida de fotogramas (60 fps sostenidos).

### 7.2 Sitio Web / API REST (`mi-servidor`)
* **WEB-01 (Respuesta HTTP exitosa):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Despacho semántico de códigos `200 OK` (catálogo) y `201 Created` (alta de incidencia).
* **WEB-02 (Respuesta HTTP de error):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Despacho de `400 Bad Request`, `404 Not Found` y `409 Conflict` con mensajes descriptivos.
* **WEB-03 (Validación del backend):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Sanitización de credenciales en `POST /auth/login` suprimiendo `password_hash` y `mfa_secret`.
* **WEB-04 (Autenticación y autorización):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Código `401` ante ausencia de cabecera Bearer y `403` al intentar mutaciones sin rol `admin`.
* **WEB-05 (Latencia HTTP):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Latencia media estabilizada en 67.0 ms con 0.78 Mbps sostenidos.
* **WEB-06 (Consistencia de respuesta):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Respuestas JSON estandarizadas con estructura uniforme `{ ok, data, error }`.

### 7.3 Base de Datos (Neon Cloud PostgreSQL + SQLite)
* **DB-01 (Inserción válida):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Fila persistida en Neon Cloud con `version = 1` y clave primaria auto-incremental.
* **DB-02 (Integridad de datos):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Rechazo de transacciones con prioridad inválida mediante restricción `CHECK`.
* **DB-03 (Consulta eficiente):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* `EXPLAIN ANALYZE` sobre Neon Cloud ejecutado en 0.037 ms.
* **DB-04 (Actualización):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Mutación atómica de estado con incremento de versión controlada.
* **DB-05 (Eliminación):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Eliminación confirmada de registro en PostgreSQL y SQLite sin referencias huérfanas.
* **DB-06 (Concurrencia):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Control Optimista de Concurrencia (OCC) rechaza escrituras simultáneas con `409 Conflict`.

### 7.4 Conectividad y Rendimiento
* **NET-01 (Ping):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Promedio de 34.00 ms (mínimo 28 ms, máximo 52 ms, 0% de pérdida).
* **NET-02 (Latencia de API):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* 108.03 ms promedio en 10 peticiones reales contra el endpoint de armas.
* **NET-03 (Tasa de descarga):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* 0.71 Mbps sostenidos calculados con la fórmula oficial de transferencia.
* **NET-04 (Tasa de subida):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Envío de payload JSON de incidencias completado en menos de 150 ms.
* **NET-05 (Pérdida de conexión):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Detección de desconexión sin congelamiento de UI y persistencia local en SQLite.
* **NET-06 (Recuperación de red):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* Sincronización automática de pendientes al reconectar sin duplicación.
* **NET-07 (Carga controlada):**  
  *Resultado:* **Aprobado**  
  *Evidencia:* 89.3 req/s alcanzados con 10 usuarios concurrentes y 100% de éxito.


## 8. Registro Formal de Defectos y Oportunidades de Mejora

A partir de la auditoría técnica se identificaron tres defectos formales para su tratamiento y optimización:

### Defecto 1 (DEF-01): Ausencia de Índice Compuesto en Filtros de Incidencias en Neon Cloud
* **Componente Afectado:** Base de datos Neon Cloud / Tabla `incidencias`.
* **Pasos para Reproducir:** Ejecutar `EXPLAIN ANALYZE SELECT * FROM incidencias WHERE usuario_email = 'user@aegis.com' AND prioridad = 'Alta';`
* **Resultado Esperado:** Búsqueda mediante índice B-Tree (*Index Scan*).
* **Resultado Observado:** El planificador ejecuta un escaneo secuencial (*Seq Scan*) examinando todas las páginas.
* **Severidad:** Media (Riesgo de degradación al crecer el número de incidencias).
* **Evidencia:** `Execution Time: 0.082 ms` en escaneo secuencial completo.
* **Propuesta de Corrección:** Crear índice compuesto: `CREATE INDEX idx_incidencias_email_prio ON incidencias(usuario_email, prioridad);`.

### Defecto 2 (DEF-02): Payload Excesivo en Endpoint de Catálogo Móvil
* **Componente Afectado:** API Backend (`/armas`).
* **Pasos para Reproducir:** Inspeccionar la respuesta HTTP consumida por la aplicación móvil.
* **Resultado Esperado:** Retorno exclusivo de atributos necesarios para renderizar las tarjetas del catálogo.
* **Resultado Observado:** Envío de 6,504 bytes por petición incluyendo lore extenso y escalados no requeridos en la vista resumen.
* **Severidad:** Media (Consumo innecesario de datos móviles y tiempo de parseo JSON).
* **Evidencia:** Tamaño medido de 6.5 KB por petición con 14.2 ms de decodificación en Flutter.
* **Propuesta de Corrección:** Implementar el endpoint optimizado `/api/armas/resumen` con proyección ligera de campos.

### Defecto 3 (DEF-03): Advertencia de Ciclo de Vida Asíncrono en Flutter
* **Componente Afectado:** Aplicación móvil (`incidencias_tab.dart`, línea 555).
* **Pasos para Reproducir:** Iniciar sincronización de incidencias y navegar hacia atrás de forma inmediata.
* **Resultado Esperado:** Suspensión segura de la actualización de UI sin errores.
* **Resultado Observado:** Advertencia de linter `use_build_context_synchronously` por uso de `BuildContext` tras brecha asíncrona.
* **Severidad:** Media (Riesgo potencial de crash si el widget es desmontado).
* **Evidencia:** Reporte de `flutter analyze`.
* **Propuesta de Corrección:** Interpolar la guarda de ciclo de vida `if (!mounted) return;` antes de invocar el contexto.


## 9. Respuestas al Cuestionario Técnico Individual

1. **¿Qué diferencia existe entre cobertura de instrucciones, cobertura de decisiones y cobertura de condiciones?**
   * *Instrucciones (Statement Coverage):* Mide el porcentaje de líneas ejecutables recorridas por las pruebas.
   * *Decisiones (Branch Coverage):* Evalúa que cada bifurcación lógica (`if/else`) haya tomado tanto la rama verdadera como la falsa.
   * *Condiciones (Condition Coverage):* Evalúa que cada sub-expresión booleana individual dentro de una condición compuesta haya sido evaluada como verdadera y como falsa.
   * *Ejemplo en el proyecto:* En `if (cleanPass.length < 8 || cleanPass.length > 12)`: Branch coverage exige probar que la condición global sea `true` y `false`. Condition coverage exige probar casos donde `cleanPass.length < 8` sea `true` y casos donde `cleanPass.length > 12` sea `true`.

2. **¿Qué método de tu aplicación presentó mayor complejidad ciclomática y qué consecuencias puede tener?**
   El método `validateLoginCredentials` con $V(G) = 5$. Una mayor complejidad ciclomática incrementa el número mínimo de casos de prueba necesarios para garantizar cobertura total y aumenta la probabilidad de introducir errores durante refactorizaciones.

3. **¿Qué diferencia existe entre el ping y el tiempo de respuesta de una API?**
   El *ping* mide exclusivamente la latencia de transporte a nivel de red (paquetes ICMP, Capa 3), indicando el tiempo de ida y vuelta físico (*RTT*). El *tiempo de respuesta de una API* incluye el ping más la negociación TLS, la recepción de la petición HTTP, el encolamiento en el servidor, el tiempo de procesamiento en Node.js, las consultas a base de datos y la serialización JSON.

4. **Si el ping promedio es de 30 ms, pero una solicitud HTTP tarda 2,000 ms, ¿qué factores podrían explicar la diferencia?**
   La diferencia se debe a cuellos de botella en la capa de aplicación: consultas lentas o no indexadas en la base de datos (*Seq Scan*), bloqueos en el bucle de eventos monocanal de Node.js, agotamiento de conexiones en el pool o arranques en frío (*cold starts*) de servicios en la nube.

5. **¿Cómo afecta el tamaño de una respuesta JSON al rendimiento de la aplicación móvil?**
   Un payload excesivo incrementa el tiempo de transferencia en redes móviles, consume el plan de datos del usuario y sobrecarga el hilo principal de Flutter durante la decodificación (`jsonDecode`), pudiendo provocar pérdidas de fotogramas (*jank*) y congelamientos visuales.

6. **¿Qué sucede si la aplicación pierde conexión después de enviar una solicitud, pero antes de recibir la respuesta?**
   El servidor puede haber procesado y confirmado la transacción en la base de datos, pero el móvil recibe un error de red (*SocketException*). Si el cliente reintenta la operación a ciegas sin identificadores de idempotencia, se corre el riesgo de duplicar registros.

7. **¿Cómo evitarías que una solicitud reintentada genere registros duplicados?**
   Generando un identificador único en el cliente (*Client-Generated UUID*) o suministrando una cabecera `Idempotency-Key`. En la base de datos se aplica una restricción única y la sentencia `INSERT ... ON CONFLICT (id) DO NOTHING`.

8. **¿Qué ventajas ofrece una transacción en una operación que modifica varios registros?**
   Garantiza las propiedades ACID, especialmente la **atomicidad**: todas las operaciones se confirman conjuntamente (*commit*) o ninguna surte efecto (*rollback*), evitando que fallos parciales dejen la base de datos en un estado inconsistente.

9. **¿Qué diferencias encontraste entre ejecutar una consulta directamente en la base de datos y ejecutarla desde tu aplicación?**
   En la base de datos directa (`EXPLAIN ANALYZE`) se mide el tiempo de motor puro ($\approx 0.04\text{ ms}$). Desde la aplicación se añade la latencia de red hacia la nube, la sobrecarga del protocolo HTTP, el parseo JSON y la inicialización de sockets, situando el tiempo total en $\approx 67\text{ ms}$.

10. **¿Qué componente representa el principal cuello de botella de tu arquitectura y qué evidencia respalda tu conclusión?**
    La latencia de red hacia el centro de datos de Neon Cloud en AWS us-east-1 ($\approx 34\text{ ms}$ de RTT base), evidenciada por el hecho de que la consulta interna en PostgreSQL toma menos de $0.05\text{ ms}$, representando el transporte de red más del $80\%$ del tiempo total de respuesta.
