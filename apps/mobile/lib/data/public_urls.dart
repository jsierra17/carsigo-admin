/// Public URLs used by the app (no government URLs here: those are for
/// manual admin use only, documented in docs/PROCESO_VERIFICACION_MANUAL.md).
library;

/// Public, static website (privacy policy + project history + contact).
/// Deploy target documented in docs/PUBLIC_WEB_DEPLOY.md.
const String kPublicWebUrl = 'https://carsigo-public.web.app';

/// Anchors within the public website.
const String kPrivacyPolicyUrl = '$kPublicWebUrl/#privacidad';
const String kPublicContactUrl = '$kPublicWebUrl/#contacto';
