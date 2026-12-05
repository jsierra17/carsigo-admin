# Proceso de verificación MANUAL de conductores — CarSiGo

La verificación de identidad y antecedentes de los conductores es 100% MANUAL:
un administrador consulta las páginas públicas gratuitas del Estado colombiano
y registra la decisión en el panel (sección "Verificaciones"). La app NO
automatiza ninguna consulta ni integra APIs de estas entidades.

Flujo:
1. El conductor envía su postulación de texto desde la app (perfil > "Quiero
   ser conductor"), aceptando el checkbox de autorización de tratamiento de
   datos (Ley 1581 de 2012). Se guarda `dataAuthorizationAccepted/Date/Version`.
2. La postulación queda en `driver_applications` con `status='pending'` y
   `verificationStatus='pending'`. El conductor ve "Tu solicitud está en
   revisión" en su pantalla de estado (tiempo real).
3. El administrador abre el panel > Verificaciones, consulta las páginas del
   Estado con los datos de la postulación y decide:
   - Aprobar: `verificationStatus='verified'`, `status='approved'`,
     `verifiedBy`, `verifiedAt`; el usuario pasa a rol `driver`.
   - Rechazar: `verificationStatus='rejected'` + `verificationNotes` (motivo
     obligatorio, visible para el conductor).

## Páginas oficiales de consulta

| Entidad | URL principal | Qué se busca |
|---|---|---|
| Registraduría Nacional del Estado Civil | https://www.registraduria.gov.co | Validación de cédula: que el número de cédula exista y el nombre coincida. Consulta de certificados y vigencia de cédulas en la sede electrónica (https://sede.registraduria.gov.co). |
| Policía Nacional — Antecedentes judiciales | https://www.policia.gov.co | Consulta de antecedentes judiciales por cédula en el portal de consultas (https://antecedentes.policia.gov.co:7005/ConsultaJudicialWeb/). Se busca que no existan anotaciones penales vigentes. |
| Procuraduría General de la Nación | https://www.procuraduria.gov.co | Certificado de antecedentes disciplinarios por cédula (https://apps.procuraduria.gov.co/webcert/). Se busca que no haya inhabilidades disciplinarias vigentes. |
| Contraloría General de la República | https://www.contraloria.gov.co | Boletín de responsables fiscales / consulta de fallos con responsabilidad fiscal (https://www.contraloria.gov.co). Se busca que la persona no aparezca como responsable fiscal. |

Notas:
- Las URLs de los trámites pueden cambiar; si un enlace no responde, entrar al
  dominio principal y buscar "consulta de antecedentes" / "certificados".
- Registrar en `verificationNotes` qué se consultó y el resultado (aunque sea
  aprobación, para trazabilidad).
- Nunca pedir al conductor claves ni accesos a estas páginas; la consulta la
  hace el admin con los datos de texto de la postulación.

## Criterios de aceptación y rechazo

Aprobar cuando:
- El nombre completo coincide con el registrado para la cédula en la
  Registraduría.
- La cédula está vigente y la fecha de expedición es coherente.
- Sin antecedentes penales graves vigentes (Policía).
- Sin inhabilidades disciplinarias (Procuraduría) ni responsabilidad fiscal
  (Contraloría).
- Datos de contacto y vehículo completos y coherentes.

Rechazar cuando:
- El nombre NO coincide con el de la cédula → rechazo con motivo
  "El nombre no coincide con el registrado en la Registraduría".
- Cédula inválida, cancelada o no verificable → rechazo.
- Antecedente penal GRAVE vigente (delitos contra la vida, integridad sexual,
  hurto, violencia, etc.) → rechazo.
- Inhabilidad disciplinaria o responsabilidad fiscal vigente → rechazo.

Evaluar caso por caso (no rechazo automático):
- Sanciones MENORES o antecedentes antiguos/rehabilitados: valorar gravedad,
  antigüedad y relevancia para la conducción; dejar constancia en
  `verificationNotes` y decidir.
- Dudas de coincidencia parcial de nombres (segundo apellido, tildes):
  contrastar con fecha de nacimiento y expedición antes de rechazar.

## Plantillas de mensajes

Bienvenida (aprobación):
> ¡Bienvenido a CarSiGo! Tu cuenta ha sido verificada. Ya puedes activarte
> como conductor y recibir solicitudes de viaje. Recuerda mantener tus datos
> actualizados y conducir con precaución.

Rechazo — nombre no coincide:
> No pudimos verificar tu solicitud. Motivo: el nombre registrado no coincide
> con el de tu cédula en la Registraduría. Revisa tus datos y vuelve a
> postularte, o contáctanos desde la página de contacto.

Rechazo — antecedentes:
> No pudimos verificar tu solicitud. Motivo: se encontraron antecedentes que
> impiden la activación como conductor según nuestras políticas de seguridad.
> Si crees que es un error, contáctanos desde la página de contacto.

Rechazo — datos incompletos:
> No pudimos verificar tu solicitud. Motivo: faltan datos o no fueron
> verificables (cédula, licencia o contacto). Corrige la información y vuelve
> a enviar tu postulación.

## Registro en Firestore (colección driver_applications)

| Campo | Tipo | Quién lo escribe |
|---|---|---|
| verificationStatus | 'pending' \| 'verified' \| 'rejected' | admin (creación: pending) |
| verificationNotes | string | admin |
| verifiedAt | timestamp | admin |
| verifiedBy | string (nombre + uid) | admin |
| dataAuthorizationAccepted | bool (true) | conductor (obligatorio) |
| dataAuthorizationDate | timestamp | conductor |
| dataAuthorizationVersion | 'v1' | conductor |

Los campos de fotos (`cedula_frente_url`, etc.) están DEPRECATED: se conservan
por compatibilidad con postulaciones antiguas, pero el registro actual es solo
texto.
