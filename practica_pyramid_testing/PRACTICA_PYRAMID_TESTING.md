# Evaluación de Calidad Técnica Mediante la Pirámide de Pruebas (*Testing Pyramid*)

**Asignatura:** Calidad y Pruebas de Software / Desarrollo Móvil Multiplataforma  
**Alumno:** Santiago Alberto Martínez Hernández  
**Grupo:** IDGS16  
**Proyecto Personal Evaluado:** Ecosistema Wiki Elden Ring (`mi-servidor` API REST / **Neon Cloud DB** `neondb` / `telefono_app` Flutter / `frontend` Angular / `wearable_app`)  
**Base de Datos en la Nube:** Neon Serverless PostgreSQL (`ep-blue-moon-aup68x4x-pooler.c-10.us-east-1.aws.neon.tech/neondb`)  
**Fecha de Evaluación:** Octubre de 2026  
**Script Ejecutable de la Práctica:** [`practica_pyramid_testing/run-pyramid-tests.js`](file:///c:/Users/pokes/Github_repositorios/practica_pyramid_testing/run-pyramid-tests.js)  

---

## Fase 1. Diagnóstico de la Estrategia Actual (con Evidencias)

### 1.1 Funcionalidad Crítica Seleccionada
Se seleccionó el flujo transversal de **Autenticación, Control de Acceso Basado en Roles (RBAC) y Persistencia del Catálogo de Equipamiento en Neon Cloud con Cálculo de Indicadores (`dano_base` y `WeaponPoise`)**.

Esta funcionalidad es crítica para el proyecto porque:
1. **Concentra reglas de negocio deterministas:** validación criptográfica de contraseñas (`isStrongPassword`), sanitización de perfiles de sesión (`buildSessionUser`), expiración temporal de desafíos MFA (`createMfaChallenge` / `readMfaChallenge`), cálculo de daño base ($80 + \text{rareza} \times 10 + \text{round}(\text{peso} \times 2.5)$) y clasificación háptica por peso (`WeaponPoiseHaptic`).
2. **Interactúa con componentes reales en la nube y locales:** controladores HTTP Express (`auth.routes.js`, `armas.routes.js`), middleware de autorización JWT (`auth.middleware.js`), motor de hashing `bcryptjs`, **base de datos en la nube Neon Serverless PostgreSQL (`neondb`)** y caché local SQLite (`SqliteWeaponsDb`).

### 1.2 Evidencia de Fase 1: Tabla de Diagnóstico Inicial de Pruebas en el Repositorio

| Archivo en el Repositorio | Componente Evaluado | Casos Registrados | Nivel en la Pirámide | Ejecución Automática | Estado Inicial |
| :--- | :--- | :---: | :---: | :---: | :--- |
| `telefono_app/test/hardware_firmware_test.dart` (Grupo 1) | `WeaponPoiseHaptic`: cálculo de categoría de impacto (`light`, `medium`, `heavy`), conteo de pulsos y `parseWeight`. | 5 | **Unitaria** | Sí (`flutter test`) | Funcional |
| `telefono_app/test/hardware_firmware_test.dart` (Grupo 2) | `SqliteWeaponsDb`: inserción por lotes (`batch`) y lectura SQLite FFI con `ConflictAlgorithm.replace`. | 2 | **Integración** (Servicio + BD SQLite) | Sí (`flutter test`) | Funcional |
| `telefono_app/test/login_screen_test.dart` | `LoginScreen` + `EcosystemState`: validación de formulario, longitudes máximas y acceso simulado en UI. | 5 | **Integración** (Widget UI + Provider) | Sí (`flutter test`) | Funcional |
| `telefono_app/test/device_messaging_test.dart` | `DeviceMessagingCard` + `EcosystemState`: cambio reactivo de emisor, bloqueo de vacíos y transmisión. | 4 | **Integración** (Widget UI + Estado) | Sí (`flutter test`) | Funcional |
| `telefono_app/test/widget_test.dart` | Arranque completo de `EldenPhoneApp` y verificación de pantalla inicial de seguridad. | 1 | **E2E (UI Humo)** | Sí (`flutter test`) | Funcional |
| `wearable_app/test/widget_test.dart` | Plantilla por defecto de contador de Flutter (`MyApp` inexistente en `wearable_app`). | 1 | **Unitaria / Widget** | No (Desactualizada) | Rota (Plantilla) |
| `frontend/src/app/app.spec.ts` | Pruebas generadas por defecto de Angular (`Hello, frontend`) que no coinciden con la vista actual. | 2 | **Unitaria / Componente** | No (Desactualizada) | Rota (Plantilla) |
| `mi-servidor/` (Backend API + Neon DB) | `validators.js`, `in-memory-store.service.js`, `auth.routes.js`, `armas.routes.js`, conexión a **Neon**. | 0 | **N/A (Brecha detectada)** | No tenía suite piramidal | Sin cobertura base |

---

## Fase 2. Validación de la Base: Pruebas Unitarias (con Evidencias)

Se diseñaron y ejecutaron **tres grupos de pruebas unitarias** sobre los módulos de lógica de negocio [`mi-servidor/utils/validators.js`](file:///c:/Users/pokes/Github_repositorios/mi-servidor/utils/validators.js) y [`mi-servidor/services/in-memory-store.service.js`](file:///c:/Users/pokes/Github_repositorios/mi-servidor/services/in-memory-store.service.js), aislados de la red y de Neon DB:

1. **`UT-01` (Caso Válido):** Comprueba `isValidEmail`, `isStrongPassword` con entradas legítimas y verifica que `buildSessionUser` transforme una fila de base de datos excluyendo estrictamente credenciales sensibles (`password_hash` y `mfa_secret`).
2. **`UT-02` (Caso Límite / Boundary + Doble de Prueba):**
   * Evalúa la frontera exacta de longitud mínima en `isStrongPassword`: `7` caracteres con todos los requisitos (`Ab1!xyz` $\rightarrow$ `false`) frente a `8` caracteres exactos (`Ab1!xyzw` $\rightarrow$ `true`).
   * Utiliza un **Doble de Prueba (*Stub* de reloj sobre `Date.now`)** para aislar la dependencia del tiempo del sistema en `createMfaChallenge` y `readMfaChallenge`, comprobando el límite exacto de vigencia en $t = +120\,000\text{ ms}$ (activo) y su expiración inmediata en $t = +120\,001\text{ ms}$ (`null`).
3. **`UT-03` (Caso Inválido o de Error):** Evalúa 10 entradas vacías, `null`, `undefined`, correos con espacios intermedios o sin `@`, contraseñas sin mayúsculas, sin números o sin símbolos especiales, y tokens MFA inexistentes.

### 2.1 Evidencia: Captura Real de Ejecución de Fase 2 (Pruebas Unitarias)

![Evidencia de Ejecución Fase 2 - Pruebas Unitarias](./evidencia_pyramid_fase2.jpg)

### 2.2 Evidencia: Salida Textual de Fase 2

```text
PS C:\Users\pokes\Github_repositorios\practica_pyramid_testing> node run-pyramid-tests.js
--- FASE 2: PRUEBAS UNITARIAS (Lógica de Negocio y Dobles de Prueba) ---
[PASS] [UNITARIA] UT-01 - Caso válido: Validación de credenciales fuertes y sanitización de sesión (buildSessionUser) (0.64ms)
       ↳ Evidencia: isValidEmail=true, isStrongPassword=true, campos sensibles excluidos de sesión.
[PASS] [UNITARIA] UT-02 - Caso límite: Frontera exacta de 8 caracteres en clave y expiración MFA (Stub de Date.now) (0.33ms)
       ↳ Evidencia: Frontera 7 vs 8 chars verificada; Stub Date.now validó t=+120000ms (activo) y t=+120001ms (expirado).
[PASS] [UNITARIA] UT-03 - Caso inválido/error: Rechazo de entradas nulas, correos malformados y claves sin complejidad (0.08ms)
       ↳ Evidencia: 10 entradas inválidas/nulas rechazadas sin lanzar excepciones no controladas.
```

---

## Fase 3 y Fase 4. Pruebas de Integración y Flujo Completo E2E en Neon PostgreSQL (con Evidencias)

### 3.1 Configuración y Resultados de Integración (`IT-01`, `IT-02`) y E2E (`E2E-01`) en Neon

| ID Prueba | Nivel | Componentes Reales Conectados | Flujo Evaluado | Resultado Obtenido |
| :---: | :---: | :--- | :--- | :---: |
| **`IT-01`** | **Integración** | `authRouter` + `validators` + `bcryptjs` + Tabla `usuarios` en **Neon DB** | **Flujo Correcto:** Alta de usuario vía `POST /auth/register` y verificación en **Neon** (`Fila ID=5`) con hash `bcrypt` válido. | **PASS** (`398.04ms`) |
| **`IT-02`** | **Integración** | `authRouter` + **Neon DB** + `jwt` + `ensureAdmin` + `armasRouter` | **Manejo de Errores:** Duplicado en Neon rechazado con `HTTP 409 Conflict` y rol `user` bloqueado en `/armas` con `HTTP 403 Forbidden`. | **PASS** (`347.50ms`) |
| **`E2E-01`** | **E2E** | Registro Admin $\rightarrow$ Login JWT $\rightarrow$ `POST /armas` $\rightarrow$ `GET /armas` en **Neon DB** | **Flujo Completo:** Usuario Admin creado $\rightarrow$ JWT emitido $\rightarrow$ Arma `ID=29` persistida en Neon $\rightarrow$ `GET /armas` verificó `dano_base=155`. | **PASS** (`661.12ms`) |

### 3.2 Evidencia: Capturas Reales de Ejecución de Fases 3, 4 y Resumen en Neon PostgreSQL

![Evidencia de Ejecución Fase 3 y Fase 4 en Neon PostgreSQL](./evidencia_pyramid_fase3_fase4.jpg)

![Evidencia de Resumen Final de la Suite Pirámide de Pruebas](./evidencia_pyramid_resumen.png)

### 3.3 Bitácora Textual de Fases 3 y 4

```text
--- FASE 3: PRUEBAS DE INTEGRACIÓN (Express + Controladores + Neon PostgreSQL) ---
[AUDIT] User: pyramid_blaidd_test@carian.org | IP: 127.0.0.1 | Action: Registro de usuario
[PASS] [INTEGRACIÓN] IT-01 - Flujo correcto: Registro HTTP persiste en tabla "usuarios" de Neon PostgreSQL con hash bcrypt (398.04ms)
       ↳ Evidencia: HTTP 201 (284.28ms) -> Fila ID=5 verificada en Neon PostgreSQL con hash bcrypt válido.
[AUDIT] User: pyramid_blaidd_test@carian.org | IP: 127.0.0.1 | Action: Inicio de sesión
[PASS] [INTEGRACIÓN] IT-02 - Manejo de errores: Duplicado en Neon PostgreSQL (409 Conflict) y bloqueo RBAC a rol user (403) (347.50ms)
       ↳ Evidencia: Neon rechazó duplicado con HTTP 409; Middleware RBAC bloqueó rol 'user' con HTTP 403.

--- FASE 4: PRUEBA E2E AUTOMATIZADA (Flujo Completo en Neon PostgreSQL) ---
[AUDIT] User: pyramid_admin_marika@aegis.com | IP: 127.0.0.1 | Action: Registro de usuario
[AUDIT] User: pyramid_admin_marika@aegis.com | IP: 127.0.0.1 | Action: Inicio de sesión
[PASS] [E2E] E2E-01 - Flujo completo en Neon: Registro -> Elevación Admin -> Login JWT -> Alta Arma -> Consulta Catálogo + Eliminación (661.12ms)
       ↳ Evidencia: Flujo E2E en Neon exitoso: Usuario Admin creado -> JWT emitido -> Arma ID=29 persistida en Neon -> GET /armas verificó dano_base=155.

[PASS] TODAS LAS PRUEBAS DE LA PIRÁMIDE (CONECTADAS A NEON POSTGRESQL) PASARON EXITOSAMENTE.
```

---

## Fase 5. Auditoría y Conclusión Técnica

### 5.1 Consolidación de Resultados de los Tres Niveles

Sumando las pruebas funcionales preexistentes del proyecto (`telefono_app`) y la nueva suite piramidal conectada a Neon (`practica_pyramid_testing/run-pyramid-tests.js`), el ecosistema cuenta con **23 pruebas funcionales automatizadas activas**:

| Nivel de la Pirámide | Pruebas Antes (Diagnóstico) | Nuevas Pruebas Implementadas | Total Actual Funcional | Distribución Porcentual Actual | Tiempo Medido en Ejecución |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **3. Cima: E2E (Flujo Completo en Neon)** | 1 (`telefono_app/test/widget_test.dart`) | 1 (`E2E-01` en Neon) | **2** | **8.70%** | $661.12\text{ ms}$ (red cloud SSL) |
| **2. Capa Media: Integración (Neon / SQLite / UI)** | 11 (`SqliteWeaponsDb` + Widgets con Estado) | 2 (`IT-01`, `IT-02` en Neon) | **13** | **56.52%** | $347.50\text{ ms}$ – $398.04\text{ ms}$ (Neon) |
| **1. Base: Unitarias (Aisladas)** | 5 (`WeaponPoiseHaptic`) | 3 (`UT-01`, `UT-02`, `UT-03`) | **8** | **34.78%** | $0.08\text{ ms}$ – $0.64\text{ ms}$ |
| **TOTAL** | **17** | **+6** | **23** | **100.00%** | — |

### 5.2 Evidencia Visual: Pirámide de Pruebas Actual

```
                   /\
                  /  \              Nivel E2E: 2 pruebas (8.70% | 661.12 ms en Neon Cloud)
                 / E2E\             [E2E-01 Flujo Completo API+Neon DB + App Smoke Test]
                /------\
               /        \
              /   INTE-  \          Nivel Integración: 13 pruebas (56.52% | ~372 ms en Neon)
             /  GRACIÓN   \         [IT-01, IT-02 con Neon PostgreSQL, SQLite Batch, UI+State]
            /--------------\
           /   UNITARIAS    \       Nivel Unitario: 8 pruebas (34.78% | 0.08 - 0.64 ms)
          /  (Base Lógica)   \      [UT-01, UT-02, UT-03 + 5 pruebas WeaponPoiseHaptic]
         /____________________\
```

### 5.3 Identificación y Justificación de la Capa Más Débil

* **Capa más débil identificada:** **La Base de Pruebas Unitarias en los clientes secundarios (`frontend` Angular y `wearable_app` Flutter) y utilidades de transformación de datos** ($34.78\%$ frente al $\ge 60\%$ recomendado teóricamente).
* **Justificación técnica:**
  1. Como se observa en los tiempos reales capturados, una prueba que viaja hasta **Neon Cloud (`us-east-1.aws.neon.tech`)** toma entre $347.50\text{ ms}$ y $661.12\text{ ms}$ por la latencia TLS/SSL y el cómputo de `bcrypt`, mientras que las pruebas unitarias (`UT-01` a `UT-03`) se ejecutan en **$0.08\text{ ms}$ a $0.64\text{ ms}$**.
  2. En `telefono_app`, muchas reglas de validación están acopladas a los árboles de widgets (`testWidgets`), y en `frontend` y `wearable_app` permanecían las pruebas de plantilla iniciales.

### 5.4 Plan de Mejora: Dos Mejoras Priorizadas por Riesgo

1. **Prioridad Alta (Riesgo Crítico - Seguridad y Regresión en Clientes Web/Wearable):**
   * **Acción:** Reemplazar las pruebas de plantilla rotas en `frontend/src/app/app.spec.ts` y `wearable_app/test/widget_test.dart` por pruebas unitarias reales sobre el cálculo de telemetría cardíaca (umbrales de alerta BPM $> 140$) y el formateo de eventos SSE en Angular.
2. **Prioridad Media (Riesgo Moderado - Velocidad de Suite y Desacoplamiento):**
   * **Acción:** Extraer el cálculo de `dano_base` de `mi-servidor/routes/armas.routes.js` hacia una función pura en `mi-servidor/utils/validators.js` (`calculateWeaponDamage(rareza, peso)`) para evaluar todos los valores límite en $< 1\text{ ms}$ sin requerir viajes de red hacia Neon.

### 5.5 Estrategia de Ejecución en el Ciclo de Desarrollo (CI/CD)

* **En cada cambio de código (`git commit` / `git push`):** Ejecutar las **Pruebas Unitarias** (`UT-01` a `UT-03` y `WeaponPoiseHaptic`), ya que tardan menos de $2\text{ ms}$ y no consumen tiempo de cómputo del *pooler* de Neon.
* **Antes de una entrega (*Release / Deploy*):** Ejecutar la **Pirámide Completa (Unitarias + Integración `IT-01`/`IT-02` + `E2E-01`)** conectada a la rama de pruebas de **Neon PostgreSQL (`neondb`)** para certificar los contratos SQL, restricciones `UNIQUE` y permisos RBAC de principio a fin.
