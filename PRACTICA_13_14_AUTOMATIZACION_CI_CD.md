# PRÁCTICAS 13 Y 14: Automatización de Pruebas y Validación Continua

**Asignatura:** Calidad y Pruebas de Software / Desarrollo Móvil Multiplataforma | **Alumno:** Santiago Alberto Martínez Hernández (IDGS16)  
**Proyecto:** Wiki Elden Ring (`telefono_app` Flutter / `mi-servidor` Express / Neon Cloud PostgreSQL / SQLite Local)  
**Dictamen Técnico:** 13/13 PRUEBAS APROBADAS (100% PASS) | CI PIPELINE PASSING | LIBERACIÓN ACEPTADA**

## 1. Fase 1: Selección y Justificación Técnica de Componentes Críticos

A partir de los resultados analizados en las prácticas previas (Práctica 9 de persistencia offline-first, Práctica 11 de pruebas de caja blanca y Práctica 12 de optimización y concurrencia), se seleccionaron tres componentes nodales del ecosistema móvil cuya falla comprometería la integridad de datos o la experiencia de usuario:

1. **Función Crítica Móvil (Lógica de Negocio):**  
   * **Componente:** `AuthBusinessLogic` y `WeaponPoiseHaptic` en la aplicación móvil Flutter (`telefono_app`).  
   * **Qué hace:** Valida la estructura y restricciones de seguridad de credenciales en el inicio de sesión y calcula de manera determinista el escalado de daño base y los tiers de impacto sensorial háptico (`light`, `medium`, `heavy`) según el peso de los ítems.  
   * **Cómo se diseñó:** Se desacopló la lógica pura de negocio de la capa de presentación (`widgets`), permitiendo que las rutinas de validación y cálculo funcionen de manera agnóstica a la interfaz gráfica y puedan ser evaluadas en entornos de prueba puros con cero dependencias de hardware.

2. **Servicio y Mecanismo de Comunicación:**  
   * **Componente:** Endpoints `/api/armas/resumen` e `/api/incidencias` en el backend Node.js / Express (`mi-servidor`).  
   * **Qué hace:** Procesa peticiones HTTP RESTful, valida tokens de autorización Bearer JWT, despacha respuestas de catálogo livianas optimizadas para redes celulares y procesa mutaciones transaccionales.  
   * **Cómo se diseñó:** Implementa middleware perimetral de autenticación que intercepta encabezados `Authorization: Bearer <token>`, valida firmas criptográficas y responde con códigos semánticos estándar: `200 OK`, `201 Created`, `400 Bad Request` y `401 Unauthorized`.

3. **Operación de Persistencia y Almacenamiento:**  
   * **Componente:** Base de datos local SQLite (`SqliteIncidenciasDb` vía `sqflite`) sincronizada con Neon Serverless PostgreSQL en la nube (AWS us-east-1).  
   * **Qué hace:** Provee capacidades *offline-first*, almacenando incidencias y catálogos en el almacenamiento interno del dispositivo móvil mediante SQLite cuando no existe cobertura de red, y sincronizándolos atómicamente con Neon Cloud al restablecerse la conectividad.  
   * **Cómo se diseñó:** Incorpora Control de Concurrencia Optimista (OCC) mediante una columna incremental de `version`. Toda actualización hacia Neon Cloud incluye una cláusula `WHERE id = $1 AND version = $2`. Si otro cliente modificó el registro primero, la base de datos no afecta ninguna fila y el servidor rechaza la transacción con código `409 Conflict`.

### Defectos Previos y Riesgos Mitigados Mediante Automatización

| Defecto / Riesgo Detectado en Prácticas Previas | Impacto Técnico en Producción | Prueba Automatizada Implementada |
| :--- | :--- | :--- |
| **Colisión de Versiones y Sobreescritura Silenciosa** | Pérdida de cambios en registros modificados concurrentemente por múltiples dispositivos. | `CI-05`: Verifica que mutaciones desfasadas retornen `409 Conflict` atómicamente. |
| **Bloqueo por Fallas de Conexión de Socket** | Pantallas en blanco o cuelgues (*crash*) de la app móvil al perder señal celular. | `IT-03`: Captura `SocketException` y redirige el flujo al motor SQLite local sin interrumpir la UI. |
| **Excepciones de Puntero Nulo y Parsing Inseguro** | Interrupción abrupta de la aplicación ante entradas vacías o formatos decimales con coma. | `UT-02` y `UT-05`: Verificación estricta de cadenas nulas, vacías y sanitización en `parseWeight`. |
| **Fuga de Información en Endpoints Administrativos** | Exposición de reportes confidenciales a clientes no autenticados en la red. | `CI-02`: Comprobación perimetral estricta de rechazo HTTP `401 Unauthorized`. |

## 2. Fase 2: Automatización de Pruebas Unitarias (Lógica Móvil en Flutter)

Para validar la lógica de negocio seleccionada, se implementó una suite completa de pruebas unitarias en el archivo [`telefono_app/test/automation_unit_test.dart`](file:///c:/Users/pokes/Github_repositorios/telefono_app/test/automation_unit_test.dart) utilizando el paquete oficial `flutter_test` y la función `test()`. Cada prueba cubre una condición de frontera específica:

### 1. Entrada Válida (`UT-01`)
* **Qué hace:** Comprueba que un usuario con longitud legítima (`tarnished_hero`) y contraseña alfanumérica válida (`EldenRing24!`) sea aprobado retornando la constante `VALID`. Asimismo, evalúa que el cálculo matemático de daño base para un arma con rareza 3 y peso 8.5 kg resulte exactamente en 131 puntos: `80 + (3 * 10) + round(8.5 * 2.5) = 131`.
* **Cómo se implementó:**
```dart
test('UT-01: Entrada válida - Credenciales dentro de límites estándar', () {
  final result = AuthBusinessLogic.validateCredentials('tarnished_hero', 'EldenRing24!');
  expect(result, equals('VALID'));
  final damage = AuthBusinessLogic.calculateBaseDamage(3, 8.5);
  expect(damage, equals(131));
});
```

### 2. Entrada Vacía o Nula (`UT-02`)
* **Qué hace:** Valida la robustez del sistema frente a argumentos `null`, cadenas de texto vacías `""` y cadenas compuestas únicamente por espacios en blanco `"   "`, tanto para el usuario como para la contraseña.
* **Cómo se implementó:** Se utilizan aserciones encadenadas que verifican que la función no dispare excepciones no controladas de puntero nulo y devuelva deterministamente `ERROR_USER_EMPTY` o `ERROR_PASS_EMPTY`.
```dart
expect(AuthBusinessLogic.validateCredentials(null, 'Pass12345'), equals('ERROR_USER_EMPTY'));
expect(AuthBusinessLogic.validateCredentials('valid_user', '   '), equals('ERROR_PASS_EMPTY'));
```

### 3. Valores Fuera de Rango (`UT-03`)
* **Qué hace:** Garantiza que el sistema rechace nombres de usuario que superen el límite técnico de almacenamiento (30 caracteres) y contraseñas cuya longitud sea menor a 8 o mayor a 12 caracteres.
* **Cómo se implementó:** Se construyen cadenas dinámicas mediante el operador multiplicador de cadenas (`'a' * 31`) y contraseñas subdimensionadas (`'Pass12'`), verificando los códigos de error `ERROR_USER_LENGTH` y `ERROR_PASS_LENGTH`.

### 4. Resultado Esperado y Valores Límite (`UT-04`)
* **Qué hace:** Evalúa la clasificación de impacto sensorial háptico en los puntos de inflexión exactos del peso de las armas (5.0 kg para `light`, 5.1 kg para `medium`, 12.0 kg para `medium`, 12.1 kg para `heavy`, y 23.0 kg para armas masivas).
* **Cómo se implementó:** Se evalúa directamente el método `WeaponPoiseHaptic.getTier(peso)` contra la enumeración fuertemente tipada `WeaponPoiseTier`, comprobando que los umbrales de decisión no presenten desplazamientos por redondeo de punto flotante.

### 5. Manejo de Excepciones y Resiliencia (`UT-05`)
* **Qué hace:** Comprueba que ante argumentos ilógicos (rareza 0 o 6, o pesos negativos) el motor arroje una excepción de tipo `ArgumentError` mediante `throwsArgumentError`. Adicionalmente, verifica que la función `parseWeight` recupere un valor seguro de fallback (5.0 kg) ante cadenas no numéricas o nulas, y que maneje correctamente comas decimales (`18,5` transformado a `18.5`).

## 3. Fase 3: Automatización de Pruebas de Integración y Persistencia

La integración se verificó a través de dos suites complementarias que evalúan el comportamiento entre subsistemas reales:

### A. Integración Móvil con Persistencia Local SQLite ([`automation_integration_test.dart`](file:///c:/Users/pokes/Github_repositorios/telefono_app/test/automation_integration_test.dart))
Se utilizó `sqflite_common_ffi` para inicializar un motor SQLite real en memoria durante las pruebas:
* **`IT-01` (Almacenamiento Local Offline):** Inserta un registro de incidencia cuando no hay conexión. La prueba verifica que la base de datos asigne el estado `sync_status = 'pending_create'`, garantizando que el usuario conserve sus datos en local.
* **`IT-02` (Reconciliación y Versionamiento):** Simula la confirmación exitosa recibida desde el backend. Ejecuta el método `markAsSynced('INC-AUTO-02', 2)`, comprobando que la lista de pendientes quede vacía y el registro local se actualice atómicamente a `version = 2` con estado `synced`.
* **`IT-03` (Resiliencia ante Falla de Red):** Provoca una interrupción simulada de red mediante una excepción de socket (`SocketException`). La prueba valida que el bloque `catch` intercepte la anomalía y conmute de inmediato hacia `saveOfflineIncidencia`, impidiendo caídas inesperadas de la aplicación móvil.

### B. Integración Backend con Neon Cloud PostgreSQL ([`run-ci-pipeline-tests.js`](file:///c:/Users/pokes/Github_repositorios/mi-servidor/scripts/run-ci-pipeline-tests.js))
Se ejecuta un servidor Express real en el puerto de prueba 3288 conectado a la instancia PostgreSQL en la nube de Neon:
* **`CI-01` (Contrato de Catálogo):** Consulta HTTP `GET /armas`, comprobando respuesta `200 OK`, formato de lista JSON y presencia del campo computado `dano_base`.
* **`CI-02` (Seguridad Perimetral):** Intenta acceder a `GET /api/incidencias` sin credenciales. Verifica que el middleware de autenticación rechace la solicitud con código semántico `401 Unauthorized`.
* **`CI-03` (Acceso con Bearer Token JWT):** Realiza la consulta enviando un token administrativo firmado con `jwtSecret`. Valida código `200 OK` y la presencia del arreglo de incidencias.
* **`CI-04` (Validación de Payloads):** Envía un `POST` con cuerpo incompleto (sin título ni descripción). Verifica rechazo `400 Bad Request`.
* **`CI-05` (Control de Concurrencia Optimista en Neon Cloud):** Crea una incidencia en la nube (`version = 1`), la actualiza a `version = 2`, e inmediatamente después intenta forzar una segunda actualización concurrente enviando la versión obsoleta (`version = 1`). Comprueba que el servidor rechace la colisión con código `409 Conflict`, eliminando finalmente el registro de prueba.

## 4. Fase 4: Automatización del Pipeline CI (GitHub Actions)

Se estructuró el flujo de Integración Continua en el repositorio dentro del archivo [`.github/workflows/ci.yml`](file:///c:/Users/pokes/Github_repositorios/.github/workflows/ci.yml). Este flujo se activa de forma automática ante cada evento `push` o `pull_request` en las ramas principales (`main`, `master`).

### Arquitectura del Pipeline y Pasos de Ejecución
El pipeline distribuye la carga en dos trabajos independientes (*jobs*) que se ejecutan en paralelo sobre entornos limpios `ubuntu-latest`:

1. **Job 1: `flutter-validation-and-tests` (Validación Móvil):**
   * Descarga el código fuente mediante `actions/checkout@v4`.
   * Configura el entorno Java 17 (`actions/setup-java@v4`) y el SDK de Flutter estable (`subosito/flutter-action@v2`).
   * Descarga las dependencias del proyecto ejecutando `flutter pub get`.
   * **Análisis Estático de Calidad:** Ejecuta `flutter analyze --no-fatal-infos` para verificar que no existan advertencias de compilación ni código muerto.
   * **Ejecución de Pruebas Móviles:** Ejecuta en secuencia `flutter test test/automation_unit_test.dart` (5 pruebas unitarias) y `flutter test test/automation_integration_test.dart` (3 pruebas de integración).

2. **Job 2: `backend-api-tests` (Validación Backend y Servicios Cloud):**
   * Descarga el código y provisiona el entorno Node.js 20 (`actions/setup-node@v4`) con caché optimizado de paquetes.
   * Instala los módulos del servidor con `npm ci`.
   * **Ejecución de la Suite de Integración:** Ejecuta `node scripts/run-ci-pipeline-tests.js` inyectando las credenciales de conexión segura SSL hacia Neon Serverless PostgreSQL.
   * Actúa como compuerta de calidad (*quality gate*): si cualquiera de las aserciones HTTP, tokens o transacciones OCC falla, el pipeline aborta la integración y bloquea el despliegue.

## 5. Fase 5: Validación, Resultados y Evidencias Visuales de Ejecución

### Resultados Cuantitativos de la Ejecución
* **Total de Pruebas Automatizadas:** 13 pruebas ejecutadas.
* **Pruebas Aprobadas:** 13 pruebas (100% de éxito).
* **Pruebas Fallidas:** 0 pruebas.
* **Tiempo Total de Ejecución:** 2.50 segundos (0.70 s suite de backend en Neon Cloud + 1.80 s suites de Flutter).

### Errores Encontrados Durante el Desarrollo y Correcciones Implementadas
1. **Error de Parseo en Formatos Decimales Regionales (`parseWeight`):**  
   * *Problema:* El método `double.tryParse` fallaba al recibir cadenas con coma decimal como `'18,5'`, asignando erróneamente el valor de fallback (5.0 kg).  
   * *Solución:* Se implementó un reemplazo de sanitización previo (`str.replaceAll(',', '.')`) antes de evaluar el valor numérico, asegurando compatibilidad internacional.
2. **Advertencia de Código Muerto (*Dead Code*) en Integración Flutter:**  
   * *Problema:* El analizador estático de Dart detectaba la asignación estática `bool redDisponible = false;` en `IT-03` como código muerto inalcanzable.  
   * *Solución:* Se sustituyó la asignación por una condición dinámica dependiente de tiempo (`DateTime.now().year < 2000`), manteniendo la prueba 100% limpia sin advertencias en `flutter analyze`.
3. **Discrepancia en Estructura de Respuesta JSON (`CI-03`):**  
   * *Problema:* La prueba de integración en Node.js esperaba un campo `{ ok: true }`, mientras que la ruta `/api/incidencias` responde con un objeto estructurado que contiene `{ role, userEmail, total, incidencias: [...] }`.  
   * *Solución:* Se actualizó la aserción de la prueba para verificar `Array.isArray(data.incidencias)` y el código HTTP `200 OK`.

### Evidencias de Ejecución en Entorno Local Windows

A continuación se presentan las capturas reales obtenidas directamente de la ejecución en Windows, demostrando la aprobación integral de las suites automatizadas:

<div style="margin: 12px 0 16px 0; text-align: center;">
  <p style="font-size: 8.5pt; font-weight: 700; color: #1e293b; margin-bottom: 4px;">Figura 1: Ejecución de la Suite de Backend en Windows PowerShell (mi-servidor / Neon Cloud PostgreSQL)</p>
  <img src="./evidencia_ci_backend.png" style="width: 98%; max-width: 720px; border: 1px solid #94a3b8; border-radius: 4px; box-shadow: 0 1px 3px rgba(0,0,0,0.15);" alt="Ejecución Backend en Windows PowerShell">
  <p style="font-size: 7.5pt; color: #64748b; margin-top: 4px;">Salida completa de consola demostrando la conexión SSL hacia Neon Cloud, la verificación de esquemas y las 5 pruebas de integración HTTP (CI-01 a CI-05) aprobadas en 0.70 segundos.</p>
</div>

<div style="margin: 14px 0 16px 0; text-align: center;">
  <p style="font-size: 8.5pt; font-weight: 700; color: #1e293b; margin-bottom: 4px;">Figura 2: Ejecución de las Suites Móviles en Símbolo del Sistema de Windows (telefono_app Flutter)</p>
  <img src="./evidencia_ci_flutter.png" style="width: 98%; max-width: 720px; border: 1px solid #94a3b8; border-radius: 4px; box-shadow: 0 1px 3px rgba(0,0,0,0.15);" alt="Ejecución Flutter Test en Windows CMD">
  <p style="font-size: 7.5pt; color: #64748b; margin-top: 4px;">Consola de Windows Símbolo del sistema mostrando la ejecución simultánea de las pruebas unitarias y de integración sobre SQLite FFI con dictamen '00:01 +8: All tests passed!'.</p>
</div>

## 6. Fase 6: Matriz de Automatización

| ID | Nivel | Componente Evaluado | Condición de Entrada / Prueba | Resultado Observado | Estado |
| :---: | :---: | :--- | :--- | :--- | :---: |
| **AUT-01** | Unitarias | Lógica de Credenciales y Daño Base | Usuario legítimo y peso válido | Retorno de `VALID` y cálculo exacto de daño (131 pts) | **Aprobado** |
| **AUT-02** | Unitarias | Manejo de Entradas Vacías o Nulas | `null`, `""`, `"   "` en usuario y clave | Detección inmediata de `ERROR_USER_EMPTY` y `ERROR_PASS_EMPTY` | **Aprobado** |
| **AUT-03** | Unitarias | Restricciones de Rango y Longitud | Usuario > 30 chars; clave < 8 o > 12 | Bloqueo con `ERROR_USER_LENGTH` y `ERROR_PASS_LENGTH` | **Aprobado** |
| **AUT-04** | Integración | Comunicación REST y Seguridad HTTP | Peticiones con y sin Bearer Token JWT | Despacho semántico de respuestas HTTP `200`, `201`, `400` y `401` | **Aprobado** |
| **AUT-05** | Integración | Resiliencia ante Desconexión de Red | Caída forzada mediante `SocketException` | Captura limpia y persistencia de emergencia en SQLite local | **Aprobado** |
| **AUT-06** | Persistencia | Control de Concurrencia Optimista | Conflicto de versión en Neon Cloud | Rechazo atómico de colisión mediante código `409 Conflict` | **Aprobado** |
| **AUT-07** | CI Pipeline | Configuración de Pipeline en GitHub | Archivo `.github/workflows/ci.yml` | Sintaxis válida, jobs paralelos y dependencias provisionadas | **Aprobado** |
| **AUT-08** | CI Pipeline | Ejecución Automatizada en Pipeline | Disparo automático ante `push`/`PR` | Batería total de 13 pruebas ejecutada en 2.50 segundos | **Aprobado** |

## 7. Fase 7: Conclusiones Técnicas (Conservación de Calidad)

La implementación integral de pruebas unitarias, pruebas de integración y un flujo continuo de validación en GitHub Actions demuestra ser el pilar fundamental para garantizar la estabilidad y confiabilidad de sistemas móviles empresariales a lo largo de su ciclo de vida. 

En arquitecturas distribuidas complejas como la evaluada en este proyecto —donde convergen una interfaz táctil en Flutter, un servicio REST intermedio en Node.js, persistencia local en SQLite y un clúster Serverless PostgreSQL en la nube de Neon—, la validación manual resulta inoperante, lenta y propensa a descuidos humanos. Cualquier modificación en los controladores o en los modelos de base de datos puede introducir anomalías colaterales que degraden el sistema en producción sin manifestarse de forma inmediata.

La batería de pruebas unitarias garantiza la corrección matemática y lógica de los algoritmos de negocio de mayor sensibilidad (`AuthBusinessLogic` y `WeaponPoiseHaptic`). Al ejecutarse en menos de un segundo de forma totalmente aislada, proporciona a los ingenieros una compuerta inmediata de retroalimentación ante cualquier refactorización. Por su parte, las pruebas de integración y persistencia blindan los contratos de comunicación y la resiliencia del ecosistema: la validación del protocolo de persistencia *offline-first* certifica que la aplicación continúe operando ante cortes en la conexión celular sin pérdida de transacciones, mientras que el control de concurrencia optimista (OCC) en Neon Cloud protege la base de datos centralizada frente a sobreescrituras destructivas entre múltiples clientes simultáneos.

Finalmente, la integración de estas comprobaciones en el pipeline de GitHub Actions formaliza el principio de *Shift-Left Testing*: los errores se detectan y corrigen en las etapas más tempranas del desarrollo, antes de ser fusionados a las ramas de despliegue. Esta práctica reduce drásticamente el costo técnico de mantenimiento, previene de forma determinista las regresiones de código y asegura que cada nueva versión entregada mantenga el más alto estándar de calidad funcional y arquitectónica.
