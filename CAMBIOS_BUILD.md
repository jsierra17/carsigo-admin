# CAMBIOS BUILD — CarSiGo móvil

Registro de cambios para volver al build local universal (arm64-v8a + armeabi-v7a + x86_64).
Fecha: 2026-11-23. Máquina: 15.4 GB RAM (7.7 GB libres al inicio).

## Paso 1 — Memoria de Gradle

- Archivo: `apps/mobile/android/gradle.properties:1`
- Antes: `org.gradle.jvmargs=-Xmx384m -XX:MaxMetaspaceSize=64m -XX:+UseSerialGC -Dfile.encoding=UTF-8`
- Después: `org.gradle.jvmargs=-Xmx1536m -XX:MaxMetaspaceSize=512m -XX:+UseSerialGC -Dfile.encoding=UTF-8`
- Motivo: los `OutOfMemoryError: Metaspace` locales venían de un Metaspace de 64m, insuficiente para el compilador de scripts Kotlin. Con 7.7 GB de RAM libre, 1536m de heap + 512m de Metaspace es viable (no hizo falta preguntar por el valor reducido).
- Resto de líneas del archivo: sin tocar (`daemon=false`, `workers.max=1`, AndroidX, Jetifier).
- Validación: `flutter analyze` → No issues found (7.3 s). `flutter build apk --debug` → `√ Built build\app\outputs\flutter-apk\app-debug.apk` (186.3 s), sin OutOfMemoryError. (El exit code 1 de PowerShell es por los avisos javac en stderr, no por el build.)
- Estado: COMPLETADO.

## Paso 2 — Sin restricción de ABI

- Archivo: `apps/mobile/android/app/build.gradle.kts` (y resto de `apps/mobile/android/`).
- Verificación: búsqueda de `abiFilters`, `splits`, `ndk {`, `target-platform` en todo el árbol Android → 0 coincidencias.
- Conclusión: no se fuerza ninguna ABI; `flutter build apk --release` produce APK universal (arm64-v8a + armeabi-v7a + x86_64). No se añadió ni quitó nada.
- Estado: COMPLETADO (solo lectura).

## Paso 3 — Licencias Android

- Comando: `flutter doctor --android-licenses` (respuestas `y` automatizadas).
- Resultado: "All SDK package licenses accepted".
- Estado: COMPLETADO.

## Paso 4 — Archivos que inyectaba el CI (solo lectura)

- `apps/mobile/android/app/google-services.json`: existe; `project_id = carsigo-9e508`, `package_name = com.carsigo.app`. Correcto.
- `apps/mobile/.env`: existe; contiene `GOOGLE_WEB_SERVICES_KEY`, `GOOGLE_WEB_CLIENT_ID` (y `GOOGLE_IOS_CLIENT_ID`). Correcto.
- No se modificó ningún archivo.
- Estado: COMPLETADO.

## Paso 5 — Workflow solo manual (plan B)

- Archivo: `.github/workflows/build_apk.yml:3-8`
- Cambio: eliminado el trigger `push: branches: [main]`; queda solo `workflow_dispatch:`.
- Motivo: el build oficial pasa a ser local; el CI queda como respaldo manual.
- Validación: `yaml.safe_load` (pyyaml 6.0.4) → YAML válido; triggers = `['workflow_dispatch']`. Resto de steps intactos.
- Estado: COMPLETADO.

## Paso 6 — Build de release universal

- Comandos (desde `apps/mobile`): `flutter clean` → `flutter pub get` → `flutter build apk --release`.
- Resultado: `√ Built build\app\outputs\flutter-apk\app-release.apk (64.6MB)` en 239.0 s. Sin OutOfMemoryError.
- APK: `C:\projects\carsigo-admin\apps\mobile\build\app\outputs\flutter-apk\app-release.apk` — 67,749,458 bytes (64.6 MB).
- ABIs verificadas con `System.IO.Compression.ZipFile` (no hay `unzip` en Windows): `lib/` contiene **arm64-v8a, armeabi-v7a y x86_64**, con 4 librerías `.so` por ABI.
- Estado: COMPLETADO.

## Paso 7 — Camino a Play Store (solo documentación)

- Archivo creado: `docs/BUILD_AND_RELEASE.md`.
- Contenido: build APK universal para pruebas; `flutter build appbundle --release` para Play Store con explicación del reparto automático por ABI; requisitos previos (keystore real pendiente, minSdk 24 y targetSdk 36 ya configurados, applicationId, versionado); plan B manual en la nube.
- No se creó keystore ni se tocó `signingConfigs`.
- Estado: COMPLETADO.

## Paso 8 — Reporte final

| Archivo | Cambio | Línea | Validación | Estado |
|---|---|---|---|---|
| `apps/mobile/android/gradle.properties` | `-Xmx384m/64m` → `-Xmx1536m/512m` | 1 | `flutter analyze` OK + `flutter build apk --debug` OK (186 s) | Hecho |
| `apps/mobile/android/app/build.gradle.kts` | Sin cambios (verificado: no hay abiFilters/splits) | — | grep en árbol Android: 0 coincidencias | Verificado |
| Licencias Android | Aceptadas | — | `flutter doctor --android-licenses`: all accepted | Hecho |
| `google-services.json` / `.env` | Sin cambios (verificados) | — | project_id `carsigo-9e508`, package `com.carsigo.app`; claves presentes | Verificado |
| `.github/workflows/build_apk.yml` | Trigger `push` eliminado; solo `workflow_dispatch` | 3-6 | pyyaml: YAML válido, triggers `['workflow_dispatch']` | Hecho |
| `CAMBIOS_BUILD.md` | Creado (este registro) | — | — | Hecho |
| `docs/BUILD_AND_RELEASE.md` | Creado | — | — | Hecho |

- `flutter analyze` final: **No issues found** (8.1 s).
- APK universal: `apps/mobile/build/app/outputs/flutter-apk/app-release.apk`, 67,749,458 bytes.
- ABIs confirmadas: arm64-v8a, armeabi-v7a, x86_64.
- `git status -- apps/admin-web apps/admin-api functions`: vacío. Panel Vue y API sin tocar.

### Riesgos residuales (solo listados, no corregidos)

1. Release firmado con clave debug (`build.gradle.kts:40`): instalable, no apto para Play Store.
2. `POST_NOTIFICATIONS` no declarado en `AndroidManifest.xml` (FCM en Android 13+ depende del request en runtime del plugin).
3. API key de Maps hardcodeada en `AndroidManifest.xml:42` (debe estar restringida por package + SHA-1 en Google Cloud).
4. `JAVA_HOME` apunta al JBR 25 de Android Studio; Gradle 8.14 solo funciona vía el JDK 17 que Flutter tiene configurado.
5. Artefacto de build versionado por error: `apps/mobile/android/.kotlin/sessions/*.salive` aparece como borrado en git (lo elimina Gradle en cada build). Conviene sacar `.kotlin/` del control de versiones en una pasada futura.
6. El CI manual sigue requiriendo los secrets `GOOGLE_SERVICES_JSON` y `MOBILE_ENV_B64` si se usa como plan B.
