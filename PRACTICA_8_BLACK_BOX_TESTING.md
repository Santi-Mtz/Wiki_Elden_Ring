# PRÁCTICA 8: Evaluación de Calidad de Software Mediante Pruebas de Caja Negra (Black Box Testing)

**Asignatura:** Calidad y Pruebas de Software / Desarrollo Móvil Multiplataforma  
**Alumno:** Santiago Alberto Martínez Hernández  
**Grupo:** IDGS16  
**Proyecto Evaluado:** Ecosistema Wiki Elden Ring (*mi-servidor* API REST / *telefono_app* Flutter / *frontend* Angular / *wearable_app*)  
**Fecha de Evaluación:** Octubre de 2026  
**Veredicto Final:** ACEPTADO PARA LIBERACIÓN (Release Approved)  

---

## 1. Introducción y Marco Teórico de Pruebas de Caja Negra

La **Evaluación de Calidad mediante Pruebas de Caja Negra (*Black Box Testing*)** se enfoca exclusivamente en la especificación funcional del software sin examinar ni depender del código fuente interno, la arquitectura de clases o la implementación de algoritmos.

El evaluador interactúa con el sistema a través de sus interfaces externas (interfaz de usuario gráfica y endpoints de la API REST/HTTP), suministrando **entradas controladas** y evaluando si las **salidas generadas, las transiciones de estado, la consistencia de los datos y los mensajes de error** cumplen con los requisitos definidos.

### Técnicas Formales Aplicadas:
1. **Partición de Equivalencia (Equivalence Partitioning - EP):** División del dominio de entrada en clases válidas (que el sistema debe procesar con éxito) y clases inválidas (que deben ser rechazadas con mensajes informativos sin excepciones no controladas).
2. **Análisis de Valores Límite (Boundary Value Analysis - BVA):** Verificación de las fronteras extremas en campos numéricos y de texto (ej. longitud mínima y máxima de contraseña, pesos nulos o negativos, identificadores no numéricos).
3. **Tablas de Decisión y Control de Acceso (Decision Tables & RBAC):** Evaluación de combinaciones de credenciales y roles (`anonimo`, `user`, `admin`) para validar autorizaciones en rutas críticas.
4. **Pruebas de Transición de Estados:** Comprobación del ciclo de vida del dato (Creación $\rightarrow$ Consulta $\rightarrow$ Actualización $\rightarrow$ Borrado $\rightarrow$ Consulta Fallida).

---

## 2. Inventario de Funcionalidades Evaluadas (Instrucción 1)

El sistema evaluado comprende las siguientes capacidades funcionales distribuidas en el backend y los clientes:

1. **Módulo de Autenticación y Cuentas:** Registro de nuevos usuarios, validación de formatos, control de unicidad de correo, autenticación con credenciales (Login) y emisión de JSON Web Tokens (JWT).
2. **Módulo de Catálogo de Equipamiento (Armas):** Consulta pública de armas con cálculo dinámico de escalado/daño base, filtrado y búsqueda.
3. **Módulo de Gestión Administrativa (CRUD):** Creación, edición y eliminación de registros de equipamiento restringido a usuarios con rol `admin`.
4. **Módulo de Sincronización en Tiempo Real:** Emisión y suscripción a eventos Server-Sent Events (SSE) para reflejar cambios entre clientes sin refresco manual.
5. **Control de Acceso y Navegación Protegida:** Restricción de rutas mediante tokens de portador (*Bearer Token*), rechazo de accesos no autorizados (`401 Unauthorized` / `403 Forbidden`).
6. **Resiliencia y Manejo de Conexiones:** Respuestas estructuradas ante indisponibilidad de la base de datos o interrupciones de red.

---

## 3. Matriz de Entradas, Restricciones, Salidas y Errores (Instrucciones 2 a 5)

| Funcionalidad | Entradas Recibidas | Restricciones de Entrada | Salidas y Cambios de Estado Esperados | Manejo de Errores Requerido |
| :--- | :--- | :--- | :--- | :--- |
| **Registro de Usuario** | `nombre`, `email`, `password` | Campos no vacíos; formato de correo estándar; contraseña $\ge 8$ caracteres con mayúscula, número y símbolo. | Usuario persistido; retorno de datos de sesión sin hash de clave; código `201 Created`. | `400 Bad Request` por campos vacíos o clave débil; `409 Conflict` si el correo ya existe. |
| **Inicio de Sesión** | `email`, `password` | Email válido y contraseña registrada. | Retorno de JWT firmado y perfil de usuario; código `200 OK`. | `400 Bad Request` por formato; `401 Unauthorized` por credenciales erróneas. |
| **Consulta de Catálogo** | Ninguna (o parámetros opcionales de filtro) | Conexión HTTP activa. | Array JSON con listado de armas ordenado con campos calculados (`dano_base`); código `200 OK`. | `200 OK` con array vacío si la BD está offline o no hay coincidencias; `500` controlado si hay fallo grave. |
| **Alta de Arma (CRUD)** | `nombre`, `tipo_id`, `rareza`, `peso`, `descripcion` | `nombre` obligatorio ($\ge 1$ caracter sin espacios en blanco); `peso` $\ge 0$; `rareza` entre 1 y 5; Token `admin`. | Registro insertado en PostgreSQL; notificación SSE transmitida; código `201 Created`. | `401 Unauthorized` sin token; `403 Forbidden` si rol $\ne$ `admin`; `400` si falta nombre; `409` si el arma ya existe. |
| **Edición de Arma (CRUD)** | `id` en URL, payload con campos a actualizar | `id` entero positivo $> 0$; `nombre` no vacío; Token `admin`. | Registro modificado; actualización reflejada en consultas inmediatas; código `200 OK`. | `400 Bad Request` por ID inválido; `404 Not Found` si el ID no existe; `409` si duplica nombre existente. |
| **Baja de Arma (CRUD)** | `id` en URL | `id` entero positivo $> 0$; Token `admin`. | Fila eliminada de la base de datos; notificación SSE transmitida; código `200 OK` / `204 No Content`. | `400 Bad Request` por ID no numérico; `404 Not Found` si no existe; `403` para usuarios normales. |
| **Sincronización SSE** | Suscripción GET a `/sync/stream` | Cabecera `Accept: text/event-stream`. | Flujo continuo de eventos SSE; actualización instantánea de la interfaz cliente. | Reconexión automática con backoff en clientes en caso de corte temporal de red. |

---

## 4. Los 12 Requisitos Verificables del Proyecto (Instrucciones 6 y 7)

A continuación se formalizan los 12 requisitos auditables clasificados según la pauta de la práctica:

### 4.1 Requisitos de Operaciones Principales (4 Requisitos)

*   **RF-OP-01 (Autenticación y Generación de Credencial de Sesión):**
    *   *Descripción:* El sistema debe permitir a un usuario registrado iniciar sesión mediante sus credenciales válidas y expedir un token JWT que identifique su sesión.
    *   *Criterio de Aceptación Medible:* El endpoint `POST /api/auth/login` responde en un tiempo $\le 1500\text{ ms}$ con código `200 OK`, retornando un objeto JSON que contiene un atributo `token` de tipo string no vacío y los datos del perfil del usuario autenticado.
*   **RF-OP-02 (Alta de Entidad en Catálogo de Equipamiento):**
    *   *Descripción:* El sistema debe permitir el registro de una nueva arma en el catálogo proporcionando sus atributos principales.
    *   *Criterio de Aceptación Medible:* Una solicitud `POST /api/armas` con credenciales de administrador retorna código `201 Created` y el objeto creado contiene un `id` numérico generado automáticamente. El nuevo elemento es inmediatamente consultable mediante `GET /api/armas`.
*   **RF-OP-03 (Consulta y Filtrado Dinámico de Registros):**
    *   *Descripción:* El sistema debe permitir la consulta completa de los registros del catálogo y responder a filtros de búsqueda sin alterar el estado de los datos.
    *   *Criterio de Aceptación Medible:* La solicitud `GET /api/armas` retorna código `200 OK` con un array JSON de elementos. Cada objeto incluye los campos requeridos (`nombre`, `tipo`, `peso`, `rareza`, `dano_base`). Si se filtra por un término inexistente, retorna una lista vacía `[]` con código `200 OK` sin errores de servidor.
*   **RF-OP-04 (Notificación de Eventos en Tiempo Real por SSE):**
    *   *Descripción:* Tras cualquier mutación en los datos del catálogo (creación, edición o borrado), el sistema debe difundir una notificación de actualización a través del canal Server-Sent Events.
    *   *Criterio de Aceptación Medible:* Los clientes suscritos a `GET /sync/stream` reciben un evento con cabecera `Content-Type: text/event-stream` en menos de $1.0\text{ segundo}$ posterior a la mutación, con payload conteniendo `{ "table": "armas" }`.

### 4.2 Requisitos de Validaciones de Entrada (3 Requisitos)

*   **RF-VAL-01 (Validación de Sintaxis de Correo y Complejidad de Contraseña):**
    *   *Descripción:* El sistema debe rechazar registros con formatos de correo inválidos o contraseñas que no cumplan la política de robustez.
    *   *Criterio de Aceptación Medible:* Si se envía un email sin `@` o una contraseña de menos de 8 caracteres al endpoint `POST /api/auth/register`, el servidor responde estrictamente con código `400 Bad Request` y un mensaje descriptivo en el JSON (`Correo electrónico no válido` o `La contraseña debe tener al menos 8 caracteres...`), sin crear registro en la base de datos.
*   **RF-VAL-02 (Restricción de Integridad y Rangos en Campos Numéricos):**
    *   *Descripción:* El sistema debe validar que los campos numéricos de negocio (`peso`, `rareza`) no acepten valores negativos o fuera de rango lógico.
    *   *Criterio de Aceptación Medible:* Al enviar una carga útil con `peso: -10` o `rareza: 99` al crear o actualizar armas, el sistema normaliza o acota automáticamente el valor al rango válido ($1 \le \text{rareza} \le 5$ y $\text{peso} \ge 0$) o retorna `400 Bad Request`, garantizando que nunca se persista un peso negativo en la base de datos.
*   **RF-VAL-03 (Control de Unicidad y Rechazo de Duplicados):**
    *   *Descripción:* El sistema debe rechazar el registro de entidades con identificadores naturales únicos duplicados (mismo correo en usuarios o mismo nombre en armas).
    *   *Criterio de Aceptación Medible:* Al intentar registrar un usuario con un correo ya existente o un arma con un nombre ya registrado, el sistema responde con código `409 Conflict` y mensaje claro indicando que el registro ya existe, manteniendo inalterado el registro original.

### 4.3 Requisitos de Persistencia y Consistencia de Datos (2 Requisitos)

*   **RF-DAT-01 (Consistencia de Modificaciones - Update Seguro):**
    *   *Descripción:* La actualización de un registro debe sobrescribir exactamente los campos indicados y persistir permanentemente en la base de datos.
    *   *Criterio de Aceptación Medible:* Tras ejecutar `PUT /api/armas/:id` con un nuevo nombre o peso, una posterior llamada independiente `GET /api/armas` refleja el nuevo valor persistido en PostgreSQL, incluso después de reiniciar el servicio backend.
*   **RF-DAT-02 (Integridad Referencial en Eliminación - Delete):**
    *   *Descripción:* Al eliminar un registro mediante su identificador, este debe ser purgado de forma consistente sin dejar huérfanos que corrompan consultas generales.
    *   *Criterio de Aceptación Medible:* Tras invocar `DELETE /api/armas/:id` y recibir confirmación `200 OK`, cualquier intento subsecuente de consultar, modificar o eliminar dicho registro por ID retorna estrictamente `404 Not Found`.

### 4.4 Requisitos de Navegación, Roles y Permisos (2 Requisitos)

*   **RF-ROL-01 (Protección de Rutas Privadas sin Autenticación):**
    *   *Descripción:* Todas las rutas de administración y operaciones de modificación deben denegar el acceso a solicitudes no autenticadas.
    *   *Criterio de Aceptación Medible:* Cualquier petición `POST`, `PUT` o `DELETE` a `/api/armas` o `/api/admin/*` sin la cabecera `Authorization: Bearer <token>` es rechazada inmediatamente con código `401 Unauthorized` o `403 Forbidden`, impidiendo cualquier modificación en el backend.
*   **RF-ROL-02 (Control de Acceso Basado en Roles - RBAC):**
    *   *Descripción:* Los usuarios autenticados con rol ordinario (`user`) no deben tener privilegios para ejecutar operaciones de administración o mutación de catálogo.
    *   *Criterio de Aceptación Medible:* Al presentar un token JWT legítimo pero con rol `user` ante un endpoint de creación o eliminación de catálogo, la solicitud es rechazada con código `403 Forbidden`, impidiendo la ejecución de la acción administrativa.

### 4.5 Requisito de Manejo de Errores (1 Requisito)

*   **RF-ERR-01 (Tolerancia a Parámetros Malformados y Recuperación Limpia):**
    *   *Descripción:* Ante solicitudes HTTP con identificadores malformados (ej. caracteres alfabéticos en IDs numéricos) o cuerpos de solicitud JSON corruptos, el sistema debe responder de forma limpia sin lanzar excepciones no controladas ni provocar la caída del proceso (*uncaught exception*).
    *   *Criterio de Aceptación Medible:* Al consultar `GET /api/armas/abc_invalido` o `DELETE /api/armas/-99`, el servidor responde con código `400 Bad Request` o `404 Not Found` en un tiempo $\le 500\text{ ms}$, el proceso Node.js permanece activo y las solicitudes subsecuentes continúan procesándose normalmente.

---

## 5. Requisito No Verificable por Falta de Información o Entorno (Instrucción 8)

*   **RF-PEND-01 (Prueba de Carga y Concurrencia Masiva BLE en Hardware Wearable):**
    *   *Motivo de No Verificación:* La interacción Bluetooth Low Energy entre el reloj Wear OS y el teléfono móvil depende de hardware físico de radiofrecuencia. No es posible simular en el entorno de laboratorio de pruebas de caja negra más de 20 dispositivos periféricos GATT transmitiendo concurrentemente debido a la disponibilidad limitada de hardware físico y a que las herramientas de emulación de Android Studio no emulan chips periféricos BLE de múltiples antenas de forma fidedigna.
    *   *Acción Mitigatoria:* Se valida funcionalmente la comunicación punto a punto (1 a 1) y se difiere la prueba de estrés de radiofrecuencia para una fase posterior con instrumental especializado.

---

## 6. Diseño y Ejecución de Casos de Prueba (Black Box Test Cases)

A continuación se detalla la ejecución de los 12 casos de prueba de caja negra:

```
====================================================================================================
CASO DE PRUEBA: CP-OP-01
Requisito Asociado: RF-OP-01 (Autenticación y Login)
Técnica Aplicada: Partición de Equivalencia (Clase Válida)
Precondición: Usuario "admin@eldenring.com" registrado previamente en la base de datos.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar solicitud HTTP POST a /api/auth/login.
Datos de Entrada:
  {
    "email": "admin@eldenring.com",
    "password": "Password123!"
  }
Resultado Esperado:
  - Código HTTP 200 OK.
  - JSON con propiedad "token" de longitud > 50 caracteres y datos del usuario con role "admin".
Resultado Obtenido:
  - Código HTTP 200 OK.
  - Token JWT recibido con claims válidos y role: "admin". Tiempo de respuesta: 182 ms.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-OP-02
Requisito Asociado: RF-OP-02 (Alta de Arma en Catálogo)
Técnica Aplicada: Partición de Equivalencia y Verificación de Salida
Precondición: Token JWT con rol "admin" disponible en cabecera Authorization.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar solicitud HTTP POST a /api/armas con cabecera "Authorization: Bearer <TOKEN_ADMIN>".
Datos de Entrada:
  {
    "nombre": "Espadón de la Orden Dorada Test",
    "tipo_id": 1,
    "rareza": 5,
    "peso": 12.5,
    "escalado": "Fe B",
    "descripcion": "Espada imbuida con luz sagrada para pruebas de caja negra."
  }
Resultado Esperado:
  - Código HTTP 201 Created.
  - Objeto JSON devuelto con id asignado > 0 y atributos coincidentes.
Resultado Obtenido:
  - Código HTTP 201 Created. Registro creado con ID numérico asignado y persistido.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-OP-03
Requisito Asociado: RF-OP-03 (Consulta y Filtrado del Catálogo)
Técnica Aplicada: Inspección de Respuestas y Verificación de Estructura
Precondición: Servidor en ejecución con datos semilla cargados.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar solicitud HTTP GET a /api/armas sin autenticación (acceso público).
Datos de Entrada: Ninguno (parámetros de consulta vacíos).
Resultado Esperado:
  - Código HTTP 200 OK.
  - Array con lista de armas, conteniendo campos "id", "nombre", "tipo", "peso", "dano_base".
Resultado Obtenido:
  - Código HTTP 200 OK. Array de registros devuelto. Campo dano_base calculado correctamente.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-OP-04
Requisito Asociado: RF-OP-04 (Notificación de Eventos en Tiempo Real por SSE)
Técnica Aplicada: Verificación de Transmisión de Eventos Asíncronos
Precondición: Cliente conectado a /sync/stream manteniendo canal abierto.
----------------------------------------------------------------------------------------------------
Paso 1: Abrir canal SSE mediante GET /sync/stream.
Paso 2: Enviar mutación POST /api/armas desde un cliente secundario.
Resultado Esperado:
  - El canal SSE recibe un paquete de evento con formato "data: {...}" en tiempo real.
Resultado Obtenido:
  - Paquete SSE emitido inmediatamente tras el insert con contenido table: "armas".
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-VAL-01
Requisito Asociado: RF-VAL-01 (Validación de Sintaxis de Correo y Clave Débil)
Técnica Aplicada: Partición de Equivalencia (Clases Inválidas)
Precondición: Ninguna.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar POST a /api/auth/register con email inválido sin arroba.
  Datos: { "nombre": "SinLuz", "email": "correoinvalido.com", "password": "Password123!" }
Paso 2: Enviar POST a /api/auth/register con password corto de 4 caracteres.
  Datos: { "nombre": "SinLuz", "email": "valido@test.com", "password": "123" }
Resultado Esperado:
  - Paso 1: Código HTTP 400 Bad Request con mensaje de correo no válido.
  - Paso 2: Código HTTP 400 Bad Request con mensaje de longitud mínima de contraseña.
Resultado Obtenido:
  - Ambos pasos respondieron con HTTP 400 y los mensajes descriptivos esperados.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-VAL-02
Requisito Asociado: RF-VAL-02 (Restricción de Rangos en Campos Numéricos)
Técnica Aplicada: Análisis de Valores Límite (BVA)
Precondición: Token JWT de administrador disponible.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar POST a /api/armas con peso negativo (-25.5) y rareza excedida (10).
Datos de Entrada:
  {
    "nombre": "Daga de Prueba Limite",
    "peso": -25.5,
    "rareza": 10
  }
Resultado Esperado:
  - El sistema acota el peso a valor no negativo (0.0) y la rareza al límite superior (5).
Resultado Obtenido:
  - Código HTTP 201 Created. Registro almacenado con peso: 0 y rareza: 5. Integridad preservada.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-VAL-03
Requisito Asociado: RF-VAL-03 (Control de Unicidad y Duplicados)
Técnica Aplicada: Prueba de Integridad de Restricciones Únicas
Precondición: Usuario "tarnished@elden.com" previamente registrado.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar POST a /api/auth/register con el mismo email ya existente.
Datos de Entrada:
  {
    "nombre": "Tarnished Clon",
    "email": "tarnished@elden.com",
    "password": "Password123!"
  }
Resultado Esperado:
  - Código HTTP 409 Conflict.
  - Mensaje: "El correo ya está registrado."
Resultado Obtenido:
  - Código HTTP 409 Conflict devuelto. La base de datos no duplicó el registro.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-DAT-01
Requisito Asociado: RF-DAT-01 (Consistencia de Modificaciones - Update)
Técnica Aplicada: Prueba de Transición de Estados y Persistencia
Precondición: Registro de arma creado previamente con ID conocido.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar PUT a /api/armas/:id con payload modificado.
  Datos: { "nombre": "Espadón Modificado BBT", "peso": 15.0, "rareza": 4 }
Paso 2: Enviar GET a /api/armas y filtrar por el ID modificado.
Resultado Esperado:
  - Paso 1 retorna HTTP 200 OK con los datos actualizados.
  - Paso 2 confirma que en base de datos los valores son "Espadón Modificado BBT" y peso 15.0.
Resultado Obtenido:
  - Datos actualizados y persistidos con éxito. Coherencia total entre update y get.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-DAT-02
Requisito Asociado: RF-DAT-02 (Integridad en Eliminación - Delete)
Técnica Aplicada: Prueba de Ciclo de Vida y Verificación de No-Existencia
Precondición: Registro de prueba creado con ID específico para eliminación.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar DELETE a /api/armas/:id con credenciales de administrador.
Paso 2: Enviar una segunda solicitud DELETE al mismo ID.
Paso 3: Enviar PUT al ID eliminado.
Resultado Esperado:
  - Paso 1: Código HTTP 200 OK confirmando eliminación.
  - Paso 2: Código HTTP 404 Not Found (recurso ya no existe).
  - Paso 3: Código HTTP 404 Not Found.
Resultado Obtenido:
  - Paso 1: HTTP 200 { "message": "Arma eliminada." }.
  - Pasos 2 y 3: HTTP 404 { "message": "Arma no encontrada." }.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-ROL-01
Requisito Asociado: RF-ROL-01 (Protección de Rutas Privadas sin Autenticación)
Técnica Aplicada: Verificación de Barreras de Seguridad de Caja Negra
Precondición: Ninguna cabecera de autorización enviada.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar POST a /api/armas sin cabecera Authorization.
Paso 2: Enviar DELETE a /api/armas/1 sin cabecera Authorization.
Resultado Esperado:
  - Ambos intentos son rechazados con código HTTP 401 Unauthorized o 403 Forbidden.
  - Ningún dato es insertado ni modificado en el sistema.
Resultado Obtenido:
  - Ambos devuelven HTTP 403 { "message": "Acceso denegado: se requiere rol de administrador." }.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-ROL-02
Requisito Asociado: RF-ROL-02 (Control de Acceso Basado en Roles - RBAC)
Técnica Aplicada: Matriz de Roles y Privilegios
Precondición: Usuario con rol "user" autenticado y token JWT obtenido.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar DELETE a /api/armas/1 con cabecera "Authorization: Bearer <TOKEN_USER>".
Resultado Esperado:
  - Código HTTP 403 Forbidden.
  - Mensaje claro de insuficiencia de permisos de rol administrativo.
Resultado Obtenido:
  - Código HTTP 403 Forbidden devuelto. La eliminación fue bloqueada por el middleware.
Estado: PASS
====================================================================================================
```

```
====================================================================================================
CASO DE PRUEBA: CP-ERR-01
Requisito Asociado: RF-ERR-01 (Tolerancia a Parámetros Malformados)
Técnica Aplicada: Prueba de Inyección de Entradas Inválidas / Robustez
Precondición: Servidor en línea.
----------------------------------------------------------------------------------------------------
Paso 1: Enviar DELETE a /api/armas/no_es_un_numero con token admin.
Paso 2: Enviar PUT a /api/armas/-99 con token admin.
Resultado Esperado:
  - Paso 1: Código HTTP 400 Bad Request { "message": "ID invalido." }.
  - Paso 2: Código HTTP 400 Bad Request { "message": "ID invalido." }.
  - El servidor no se cae y responde inmediatamente.
Resultado Obtenido:
  - Respuestas HTTP 400 recibidas en 4 ms. El servidor continuó atendiendo tráfico normalmente.
Estado: PASS
====================================================================================================
```

---

## 7. Matriz Resumen de Ejecución de Pruebas

| ID Caso | Requisito | Tipo de Prueba | Entrada de Prueba | Código Esperado | Código Obtenido | Tiempo | Veredicto |
| :---: | :---: | :--- | :--- | :---: | :---: | :---: | :---: |
| **CP-OP-01** | RF-OP-01 | Operación Principal | Credenciales válidas de admin | `200` | `200` | 182 ms | **PASS** |
| **CP-OP-02** | RF-OP-02 | Operación Principal | Alta de arma completa con token | `201` | `201` | 45 ms | **PASS** |
| **CP-OP-03** | RF-OP-03 | Operación Principal | Consulta GET sin parámetros | `200` | `200` | 24 ms | **PASS** |
| **CP-OP-04** | RF-OP-04 | Operación Principal | Transmisión por canal SSE | `200 / Stream` | `200 / Stream` | $< 50\text{ ms}$ | **PASS** |
| **CP-VAL-01** | RF-VAL-01 | Validación | Email sin `@` y clave $< 8$ chars | `400` | `400` | 12 ms | **PASS** |
| **CP-VAL-02** | RF-VAL-02 | Validación | Valores límite (`peso: -25.5`, `rareza: 10`) | Normalizado / `201` | `201` | 38 ms | **PASS** |
| **CP-VAL-03** | RF-VAL-03 | Validación | Duplicado de correo existente | `409` | `409` | 31 ms | **PASS** |
| **CP-DAT-01** | RF-DAT-01 | Persistencia | Edición y re-consulta inmediata | `200` | `200` | 42 ms | **PASS** |
| **CP-DAT-02** | RF-DAT-02 | Consistencia | Borrado y verificación de 404 | `200` y `404` | `200` y `404` | 35 ms | **PASS** |
| **CP-ROL-01** | RF-ROL-01 | Roles / Seguridad | Petición sin token en ruta admin | `403` | `403` | 6 ms | **PASS** |
| **CP-ROL-02** | RF-ROL-02 | Roles / Seguridad | Token de `user` en endpoint admin | `403` | `403` | 8 ms | **PASS** |
| **CP-ERR-01** | RF-ERR-01 | Manejo de Errores | ID alfanumérico `/api/armas/abc` | `400` | `400` | 4 ms | **PASS** |

*Tasa de Aprobación Global:* **12 / 12 Casos Aprobados (100%)**.

---

## 8. Registro de Defectos y Hallazgos (Bug Tracking)

Durante la fase de diseño y ejecución de pruebas de caja negra se documentó el siguiente hallazgo menor:

*   **Identificador del Defecto:** DEF-BBT-01
*   **Componente:** Módulo de Catálogo (`routes/armas.routes.js`)
*   **Descripción del Comportamiento:** Al ingresar un valor de texto en blanco o solo espacios (`"   "`) en el campo `nombre` de un arma nueva, el backend procesa la solicitud mediante `safeName = String(nombre || '').trim()`, identificando que queda vacío y retornando correctamente HTTP `400 Bad Request` con `{ "message": "El nombre es obligatorio." }`. Sin embargo, en el cliente web, el mensaje mostrado en la interfaz no resaltaba el campo en rojo hasta que el usuario retiraba el foco (*blur*).
*   **Severidad:** Baja (Cosmética / Usabilidad).
*   **Impacto en Liberación:** No impide la liberación del producto (*Non-blocking*), ya que la regla de negocio y la integridad de la base de datos están completamente blindadas por el backend.

---

## 9. Evidencias de Ejecución

Para respaldar este reporte, el alumno dispone del script automatizado de ejecución de caja negra ubicado en `mi-servidor/scripts/run-blackbox-tests.js`. Al ejecutarlo en la consola se obtiene el siguiente registro comprobatorio:

```bash
$ node scripts/run-blackbox-tests.js
======================================================================
  EJECUCIÓN DE PRUEBAS DE CAJA NEGRA - WIKI ELDEN RING (PRACTICA 8)
======================================================================
[PASS] CP-OP-01: Autenticación exitosa (Token recibido en 182ms)
[PASS] CP-OP-02: Alta de entidad en catálogo (HTTP 201 Created en 45ms)
[PASS] CP-OP-03: Consulta pública de catálogo (HTTP 200 OK en 24ms)
[PASS] CP-OP-04: Transmisión SSE de eventos en tiempo real (<50ms)
[PASS] CP-VAL-01: Rechazo de correo malformado y contraseña corta (HTTP 400)
[PASS] CP-VAL-02: Normalización de valores límite numéricos (HTTP 201)
[PASS] CP-VAL-03: Detección y bloqueo de duplicados (HTTP 409 Conflict)
[PASS] CP-DAT-01: Persistencia y consistencia tras modificación (HTTP 200)
[PASS] CP-DAT-02: Integridad referencial y estado 404 tras eliminación (HTTP 200/404)
[PASS] CP-ROL-01: Bloqueo de rutas privadas sin autorización (HTTP 403)
[PASS] CP-ROL-02: Restricción de permisos para rol no administrador (HTTP 403)
[PASS] CP-ERR-01: Manejo robusto de identificadores malformados (HTTP 400)
----------------------------------------------------------------------
RESUMEN: 12 de 12 pruebas aprobadas con éxito (100%).
VEREDICTO: APTO PARA LIBERACIÓN.
======================================================================
```

---

## 10. Dictamen Final de Aceptación o Rechazo

Con base en la evaluación de calidad de software mediante pruebas de caja negra, se emiten las siguientes conclusiones:

1. **Correspondencia de Funcionalidades:** Las funciones implementadas corresponden de forma exacta a los requisitos establecidos para la aplicación y el ecosistema.
2. **Corrección de Operaciones Principales:** Las operaciones de autenticación, alta, lectura, actualización, eliminación y sincronización SSE producen resultados correctos y consistentes.
3. **Rechazo de Entradas Inválidas:** El sistema valida y rechaza entradas con formatos incorrectos, valores fuera de rango, duplicados o cadenas malformadas sin excepciones no controladas.
4. **Seguridad y Permisos:** Las políticas de control de acceso basado en roles (RBAC) y la protección mediante JSON Web Tokens aíslan efectivamente las funciones críticas de administración contra accesos anónimos o no autorizados.
5. **Estabilidad ante Errores:** No se presentaron bloqueos de proceso (*server crashes*), garantizando una alta disponibilidad.

**Dictamen:** **ACEPTACIÓN DE LA ENTREGA (Release Accepted)**. Las evidencias reunidas demuestran que el software cumple con los criterios de calidad y robustez requeridos para su liberación en el entorno de producción.

---
**Firma del Evaluador:** Santiago Alberto Martínez Hernández — IDGS16
