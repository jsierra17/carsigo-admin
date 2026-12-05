# Build y Release — CarSiGo móvil

Guía de compilación de `apps/mobile`. El build oficial de pruebas es LOCAL.
El workflow de GitHub Actions (`.github/workflows/build_apk.yml`) queda solo
como respaldo manual (`workflow_dispatch`).

## Requisitos del entorno

- Flutter 3.38.7 / Dart 3.10.7 (channel stable).
- JDK 17 (Temurin) configurado en Flutter (`flutter config --jdk-dir`).
  No usar el JBR 25 de Android Studio para invocaciones directas de Gradle:
  Gradle 8.14 no lo soporta.
- Android SDK 36 con licencias aceptadas (`flutter doctor --android-licenses`).
- Archivos locales obligatorios (no versionados / inyectados antes por el CI):
  - `apps/mobile/android/app/google-services.json` (proyecto `carsigo-9e508`,
    paquete `com.carsigo.app`).
  - `apps/mobile/.env` con `GOOGLE_WEB_SERVICES_KEY` y `GOOGLE_WEB_CLIENT_ID`
    (declarado como asset en `pubspec.yaml`; sin él el build falla).
- Memoria de Gradle (`apps/mobile/android/gradle.properties`):
  `-Xmx1536m -XX:MaxMetaspaceSize=512m`. Con menos Metaspace el compilador de
  scripts Kotlin muere con `OutOfMemoryError: Metaspace`.

## APK universal para pruebas (instalación directa)

```bash
cd apps/mobile
flutter clean
flutter pub get
flutter build apk --release
```

Salida: `apps/mobile/build/app/outputs/flutter-apk/app-release.apk`.

El APK es UNIVERSAL: incluye `arm64-v8a`, `armeabi-v7a` y `x86_64`. Instala en
el mayor número de dispositivos posible, incluidos teléfonos de 32 bits
(p. ej. Xiaomi Redmi 9A). No se fuerza ninguna ABI en el Gradle del proyecto.

Verificar las ABIs del APK (Windows, sin unzip):

```powershell
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead("build\app\outputs\flutter-apk\app-release.apk")
$zip.Entries | Where-Object { $_.FullName -like "lib/*" } |
  ForEach-Object { ($_.FullName -split '/')[1] } | Sort-Object -Unique
$zip.Dispose()
```

Instalación por adb:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Nota: el release actual firma con la clave DEBUG
(`signingConfig = signingConfigs.getByName("debug")` en
`android/app/build.gradle.kts`). Sirve para pruebas e instalación directa,
NO para Play Store.

## AAB para Play Store (cuando toque)

```bash
cd apps/mobile
flutter build appbundle --release
```

Salida: `apps/mobile/build/app/outputs/bundle/release/app-release.aab`.

Google Play reparte automáticamente la arquitectura correcta por dispositivo
(arm64-v8a / armeabi-v7a / x86_64) a partir del AAB: genera y entrega APKs
split por ABI en el momento de la instalación. Por eso en Play Store NO se
necesita un APK universal; el AAB es más ligero para el usuario final.

### Requisitos previos para subir a Play Store

1. Keystore de release REAL (aún no creado). Pasos futuros:
   - `keytool -genkey -v -keystore carsigo-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias carsigo`
   - Guardar el keystore y sus contraseñas fuera del repo (secret o almacén seguro).
   - Crear `android/key.properties` y un `signingConfigs { release { ... } }`
     en `android/app/build.gradle.kts` que lo lea, y apuntar el buildType
     release a esa config.
2. `minSdk = 24` (ya configurado vía default de Flutter; ningún plugin exige más).
3. `targetSdk = 36` (ya configurado vía default de Flutter; cumple el requisito
   actual de Play Store).
4. `applicationId = com.carsigo.app` (ya configurado; debe coincidir con el
   registro de la app en Play Console y con `google-services.json`).
5. Versión: subir `version:` en `pubspec.yaml` (versionCode/versionName) en cada subida.

## Respaldo manual en la nube (plan B)

Si el equipo local no puede compilar, ejecutar el workflow manualmente:
GitHub → Actions → "Build Android APK" → Run workflow. Requiere los secrets
`GOOGLE_SERVICES_JSON` y `MOBILE_ENV_B64` (base64 de los archivos locales).
El artifact resultante se llama `carsigo-apk`.
