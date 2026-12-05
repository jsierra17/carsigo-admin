# CarSiGo — Play Console / App Store Compliance Checklist

> Generado a partir de la salida de `app-store-compliance guard` (BLOCKED: 3 critical, 5 high, 3 medium).  
> **Regla de oro:** No ejecutar `firebase deploy` ni conectar la página pública a Firebase; validar todo localmente.

---

## ⚠️ RIESGOS CRÍTICOS (BLOQUEAN PUBLICACIÓN)

| ID | Requisito | Plazo / Deadline | Estado | Acción requerida |
|---|---|---|---|---|
| CR-001 | **Android Developer Verification** (Google Play requiere verificación de identidad del desarrollador: DNI, selfie, dirección) | 2027‑01‑01 | Pendiente | Iniciar verificación en Play Console → "Configuración de la cuenta" → "Verificación del desarrollador". Reunir: documento identidad, selfie, factura servicios. |
| CR-002 | **California AB 1043** (Ley de transparencia de precios para apps de transporte/entrega en California) | 2027‑01‑01 | Pendiente | Si la app opera en California: publicar desglose de tarifa (base, por km, por min, comisión, propina) antes de confirmar viaje. Implementar en `passenger_home_screen.dart` y `pricing_engine.dart`. |
| CR-003 | **Trader Status EEA/UK** (Para apps con compras o suscripciones en Espacio Económico Europeo/Reino Unido: declarar status de comerciante, IVA, política reembolsos) | 2027‑02‑01 | Pendiente | En Play Console → "Configuración de pagos" → "Perfil de pagos" → declarar trader status. Si no hay compras in-app, marcar "No vendo bienes/servicios digitales". Documentar en `docs/TRADER_STATUS.md`. |

> **Nota:** El guard permite override local con `APP_STORE_GUARD_OK=1` para builds de desarrollo, pero **no** para release a tienda.

---

## 🔴 RIESGOS ALTOS (DEBEN RESOLVERSE ANTES DE RELEASE)

| ID | Requisito | Plazo | Estado | Acción |
|---|---|---|---|---|
| HI-001 | **Política de privacidad / Data Safety** (Play Console Data Safety form completo: qué datos se recogen, propósito, compartición, retención, encriptación) | 2027‑01‑15 | Pendiente | Completar formulario Data Safety. Datos: ubicación (GPS), contactos (opcional), cámara (foto perfil opcional), micrófono (no usado), almacenamiento (caché mapas). Compartición: Firebase (backend), Google Maps (Places/Geocoding). |
| HI-002 | **Permisos de ubicación en primer y segundo plano** (Android 14+ exige justificación clara para `ACCESS_FINE_LOCATION` y `ACCESS_BACKGROUND_LOCATION`; iOS exige `NSLocationAlwaysAndWhenInUseUsageDescription`) | 2027‑01‑15 | Pendiente | Revisar `android/app/src/main/AndroidManifest.xml` y `ios/Runner/Info.plist`. Añadir justificaciones: "CarSiGo usa tu ubicación para mostrar conductores cercanos y calcular rutas". |
| HI-003 | **Consentimiento de publicidad / IDFA / GAID** (Si se usa Firebase Analytics, AdMob, o cualquier SDK que lea ID publicitario, se requiere consentimiento GDPR/CCPA) | 2027‑01‑15 | Pendiente | Verificar `pubspec.yaml`: `firebase_analytics` está, pero no AdMob. Implementar banner de consentimiento (o confirmar que Analytics está en modo "sin consentimiento" hasta aceptación). |
| HI-004 | **Accesibilidad (WCAG 2.1 AA)** (Contraste, etiquetas semánticas, navegación por teclado/lector de pantalla) | 2027‑02‑01 | Pendiente | Ejecutar `flutter analyze --watch` + Accessibility Scanner. Añadir `semanticLabel` en botones críticos, contraste ≥ 4.5:1. |
| HI-005 | **Eliminación de cuenta / Derecho al olvido** (Play Console exige flujo en-app para borrar cuenta y datos; iOS App Store Review Guideline 5.1.1) | 2027‑02‑15 | Pendiente | Implementar pantalla "Eliminar cuenta" en `profile_screen.dart` → llama `FirebaseAuth.instance.currentUser?.delete()` + borrar docs en `users/{uid}`, `driver_profiles/{uid}`, `wallets/{uid}`. |

---

## 🟡 RIESGOS MEDIOS (RECOMENDADOS ANTES DE RELEASE)

| ID | Requisito | Estado | Acción |
|---|---|---|---|
| ME-001 | **Cifrado en tránsito y en reposo** (Firestore/Storage ya usan TLS; verificar que no se guardan claves en código) | Pendiente | `grep -r "API_KEY\|secret" apps/mobile/lib --include="*.dart"` → confirmar 0 resultados. Claves en `.env` / `--dart-define`. |
| ME-002 | **Actualizaciones de seguridad de dependencias** (`flutter pub upgrade --major-versions` + `npm audit fix` en admin-web/admin-api) | Pendiente | Ejecutar y resolver vulnerabilidades `high`/`critical`. |
| ME-003 | **Logs sin PII** (Asegurar que no se loguean emails, UIDs, tokens, coordenadas exactas en producción) | Pendiente | Revisar `print()` / `debugPrint()` / `console.log` en mobile/web/api. Sustituir por logger con nivel configurable. |

---

## ✅ CHECKLIST DE VALIDACIÓN LOCAL (PRE-RELEASE)

Ejecuta **antes** de cualquier build de release (`flutter build apk --release` / `npm run build`):

```bash
# 1. Análisis estático Flutter
cd apps/mobile && flutter analyze --no-fatal-infos
# → Debe salir 0 errors, 0 warnings críticos

# 2. Build web admin
cd apps/admin-web && npm run build
# → Debe compilar sin errores TypeScript/ESLint

# 3. Tests API (si existen)
cd apps/admin-api && npm run test:api 2>/dev/null || echo "No test script"

# 4. Security audit (skill instalado)
security audit C:\projects\carsigo-admin
# → Confirmar 0 findings críticos nuevos

# 5. App-store-compliance guard (override SOLO local)
APP_STORE_GUARD_OK=1 app-store-compliance guard
# → Debe mostrar solo warnings, no BLOCKED por critical (si CR-001/002/003 resueltos)
```

---

## 📌 PRÓXIMOS PASOS INMEDIATOS

1. **CR-001**: Iniciar verificación de desarrollador en Play Console (puede tardar días).
2. **CR-002**: Si la app NO opera en California, documentar exención en `docs/AB1043_EXEMPTION.md`.
3. **CR-003**: Declarar trader status "No vendo bienes digitales" en Play Console pagos.
4. **HI-001**: Completar Data Safety form (15-30 min una vez claros los flujos de datos).
5. **HI-002**: Añadir justificaciones de permisos en `AndroidManifest.xml` / `Info.plist`.
6. **HI-005**: Implementar "Eliminar cuenta" en perfil de usuario (mobile).
7. Ejecutar validaciones locales (sección anterior) y confirmar `flutter analyze` + `npm run build` limpios.

---

## 📂 ARCHIVOS RELACIONADOS

| Archivo | Descripción |
|---|---|
| `apps/mobile/android/app/src/main/AndroidManifest.xml` | Permisos Android + justificaciones |
| `apps/mobile/ios/Runner/Info.plist` | Permisos iOS + descripciones de uso |
| `apps/mobile/lib/screens/profile_screen.dart` | Implementar "Eliminar cuenta" |
| `apps/mobile/lib/services/pricing_engine.dart` | Desglose tarifa para AB 1043 |
| `docs/PROCESO_VERIFICACION_MANUAL.md` | Verificación manual conductores (Colombia) |
| `docs/SECURITY_FINDINGS.md` | Hallazgos de security audit |
| `docs/SECURITY_REPORT.md` | Informe completo security audit |

---

*Última actualización: 2026-12-05 — Generado automáticamente tras ejecutar `app-store-compliance guard`.*