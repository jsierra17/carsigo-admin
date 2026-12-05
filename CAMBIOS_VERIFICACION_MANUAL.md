# CAMBIOS — Verificación manual de conductores + web pública

Fecha: 2026-11-23. Decisiones confirmadas con el usuario:
- Los campos de verificación van en `driver_applications` (la colección `drivers` no existe).
- El formulario de conductor pasa a solo texto; los campos/funciones de fotos quedan deprecated (no se borran).
- Se añaden campos de identidad de texto: fecha de nacimiento, fecha de expedición de cédula, dirección y número de licencia.
- URL pública esperada para enlaces: `https://carsigo-public.web.app` (deploy pendiente, documentado).

## Paso 1 — Modelo de datos y reglas de Firestore

- Archivo: `firebase/firestore.rules` (bloque `driver_applications`).
- Campos nuevos en `driver_applications`: `verificationStatus` (pending|verified|rejected, default pending), `verificationNotes`, `verifiedAt`, `verifiedBy`, `dataAuthorizationAccepted`, `dataAuthorizationDate`, `dataAuthorizationVersion`, `birth_date`, `id_issue_date`, `address`, `license_number`.
- Reglas: el postulante crea/edita solo sus datos personales (y solo mientras `status == 'pending'`); `verificationStatus/Notes/verifiedAt/verifiedBy` y `status` solo los cambia el admin (custom claim role admin/superadmin). La creación exige `dataAuthorizationAccepted == true` y `verificationStatus == 'pending'`. Límites de tamaño por campo. Campos de foto permitidos pero marcados DEPRECATED.
- Índice nuevo: `firebase/firestore.indexes.json` → `driver_applications (user_id ASC, created_at DESC)` para la pantalla de estado en tiempo real.
- Validación: JSON de índices parseado OK. Reglas pendientes de deploy manual (`firebase deploy --only firestore:rules,firestore:indexes`).
- Estado: COMPLETADO (código; deploy pendiente de orden del usuario).

## Paso 2 — Pantalla de estado del conductor (Flutter)

- Archivo nuevo: `apps/mobile/lib/screens/driver/verification_status_screen.dart`.
- Lee la última `driver_applications` del usuario en tiempo real (`snapshots`, índice user_id+created_at). Documentos antiguos sin `verificationStatus` se tratan como pending.
- Estados: pending ("Tu solicitud está en revisión. Te contactaremos pronto."), verified ("¡Bienvenido a CarSiGo! Tu cuenta ha sido verificada."), rejected (muestra `verificationNotes` + enlace a la página pública de contacto con url_launcher).
- Archivo nuevo: `apps/mobile/lib/data/public_urls.dart` (URL pública `https://carsigo-public.web.app`, anclas #privacidad y #contacto). Sin URLs del Estado en la app.
- Entrada: `apps/mobile/lib/screens/profile_screen.dart` — botón "Estado de verificación" visible para conductores y para cualquier usuario con postulación (widget `_VerificationEntry`); tras enviar la solicitud se navega a la pantalla de estado.
- Dependencia nueva: `url_launcher: ^6.3.1` en `apps/mobile/pubspec.yaml`.
- Validación: `flutter analyze` → No issues found.
- Estado: COMPLETADO.

## Paso 3 — Panel admin: VerificacionesView.vue

- Archivo nuevo: `apps/admin-web/src/views/VerificacionesView.vue`.
- Lista postulaciones pendientes (filtro por `status='pending'` para incluir documentos legacy; muestra `verificationStatus` efectivo). Muestra nombre, cédula, nacimiento, expedición, dirección, licencia, vehículo, teléfono, fecha de postulación y badge de autorización de datos.
- Aprobar (modal de confirmación) / Rechazar (modal con motivo obligatorio). Guarda `verifiedBy` (nombre + uid del admin) y `verifiedAt` (serverTimestamp). Al aprobar activa rol driver y crea `driver_profiles` (igual que el flujo existente).
- Enlaces rápidos a Registraduría, Policía, Procuraduría y Contraloría (target=_blank, rel=noopener). Consulta 100% manual.
- Servicio nuevo: `verificacionesService` en `apps/admin-web/src/services/data.js` (listPending/approve/reject).
- Ruta `/dashboard/verificaciones` en `apps/admin-web/src/router/index.js`; icono `BadgeCheck` registrado en `apps/admin-web/src/layouts/AdminLayout.vue`.
- Validación: `npm run build` (admin-web) → built in 4.15s, sin errores.
- Estado: COMPLETADO.

## Paso 4 — Checkbox de autorización legal (Flutter)

- `apps/mobile/lib/screens/profile_screen.dart`: formulario de conductor reescrito a SOLO TEXTO (se eliminó la captura de fotos del formulario). Campos nuevos: fecha de nacimiento y fecha de expedición (showDatePicker), dirección, número de licencia.
- Checkbox OBLIGATORIO con el texto legal completo; "Política de Privacidad" es un enlace (TapGestureRecognizer + url_launcher) a `kPrivacyPolicyUrl`. Sin checkbox marcado no se envía.
- `apps/mobile/lib/services/auth_service.dart`: `createDriverApplication` guarda `dataAuthorizationAccepted: true`, `dataAuthorizationDate: Timestamp.now()`, `dataAuthorizationVersion: 'v1'`, `verificationStatus: 'pending'` y los campos de identidad. Parámetros de URLs de fotos marcados `@Deprecated` (default ''); `uploadDriverDocument` marcado `@Deprecated`. No se borró ningún campo de Firestore.
- Validación: `flutter analyze` → No issues found (19.9s).
- Estado: COMPLETADO.

## Paso 5 — Documentación del proceso manual

- Archivo nuevo: `docs/PROCESO_VERIFICACION_MANUAL.md`.
- Contenido: URLs oficiales (Registraduría, Policía/antecedentes, Procuraduría/webcert, Contraloría), qué se busca en cada una, criterios de aceptación/rechazo (nombre no coincide → rechazo; antecedente penal grave → rechazo; sanción menor → evaluar), plantillas de bienvenida y rechazo, y tabla de campos de verificación en Firestore.
- Estado: COMPLETADO.

## Paso 6 — Web pública estática (apps/public-web)

- Archivos nuevos: `apps/public-web/index.html`, `styles.css`, `script.js`, `assets/founder.jpg`, `assets/project-1.jpg`, `assets/project-2.jpg`, `assets/project-3.jpg` (placeholders generados, el usuario los reemplaza).
- HTML/CSS/JS puros, sin frameworks, sin npm, sin dependencias externas (tipografía del sistema). Mobile-first, paleta verde/azul, modo claro.
- Secciones con anclas: #inicio (hero + botón descargar placeholder), #historia (misión/visión, fundador "[Tu nombre]", galería), #privacidad (Ley 1581/2012 + Decreto 1377/2013 con los 9 bloques obligatorios y placeholders [NOMBRE_RESPONSABLE], [CEDULA_NIT], [DIRECCION], [EMAIL_CONTACTO], [TELEFONO_CONTACTO]), #contacto, footer © 2026.
- Deploy documentado en `docs/PUBLIC_WEB_DEPLOY.md` (Firebase Hosting sitio aparte `carsigo-public` + alternativa GitHub Pages). NO ejecutado (regla de oro).
- Validación en navegador (python -m http.server 8000 + browser):
  - 0 errores de consola; red: solo 7 peticiones a localhost (html, css, js, 4 imágenes). Ningún SDK de Firebase ni petición externa.
  - Las 4 secciones existen; navegación por anclas verificada (#privacidad y #contacto con scroll real).
  - Menú móvil: abre (display flex, aria-expanded=true) y se cierra al elegir enlace.
  - Responsive verificado con iframes de 375 px y 1000 px: a 375 → hamburguesa visible, nav oculta, galería 1 columna; a 1000 → nav inline, hamburguesa oculta, galería 3 columnas.
- Estado: COMPLETADO.

## Reporte final

| Archivo | Cambio | Validación | Estado |
|---|---|---|---|
| `firebase/firestore.rules` | driver_applications: campos de verificación solo admin; create exige autorización; update del postulante limitado a datos personales | Revisión de sintaxis; deploy manual pendiente | Hecho |
| `firebase/firestore.indexes.json` | Índice driver_applications (user_id, created_at desc) | JSON parseado OK | Hecho |
| `apps/mobile/lib/screens/driver/verification_status_screen.dart` | Nuevo: estado en tiempo real (pending/verified/rejected + enlace contacto) | flutter analyze OK | Hecho |
| `apps/mobile/lib/data/public_urls.dart` | Nuevo: URL pública y anclas | flutter analyze OK | Hecho |
| `apps/mobile/lib/screens/profile_screen.dart` | Formulario solo texto + campos identidad + checkbox legal con enlace; entrada a estado de verificación | flutter analyze OK | Hecho |
| `apps/mobile/lib/services/auth_service.dart` | createDriverApplication con autorización + verificación pending; fotos @Deprecated | flutter analyze OK | Hecho |
| `apps/mobile/pubspec.yaml` | url_launcher ^6.3.1 | pub get + analyze OK | Hecho |
| `apps/admin-web/src/views/VerificacionesView.vue` | Nuevo: lista pendientes, aprobar/rechazar con motivo, enlaces del Estado | npm run build OK | Hecho |
| `apps/admin-web/src/services/data.js` | verificacionesService (listPending/approve/reject con verifiedBy/verifiedAt) | npm run build OK | Hecho |
| `apps/admin-web/src/router/index.js` + `layouts/AdminLayout.vue` | Ruta /verificaciones + icono BadgeCheck | npm run build OK | Hecho |
| `docs/PROCESO_VERIFICACION_MANUAL.md` | Nuevo | — | Hecho |
| `apps/public-web/*` | Nuevo sitio estático | Navegador: anclas, menú, responsive, sin Firebase | Hecho |
| `docs/PUBLIC_WEB_DEPLOY.md` | Nuevo | — | Hecho |

- `flutter analyze` final: No issues found.
- `apps/admin-api` y `functions`: SIN cambios en git status.
- Pendiente de deploy manual (solo con orden del usuario): `firebase deploy --only firestore:rules,firestore:indexes` y hosting del sitio público.
- Riesgos residuales: placeholders legales sin rellenar antes de publicar; fotos deprecated aún en esquema; el panel SolicitudesView sigue aprobando sin pasar por verificación manual (convive con VerificacionesView; decidir si se unifica en una pasada futura).
