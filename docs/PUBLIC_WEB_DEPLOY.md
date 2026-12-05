# Deploy de la web pública (apps/public-web)

Sitio 100% estático (HTML + CSS + JS puros). No usa Firebase Auth, Firestore ni
ningún SDK: es independiente de `apps/mobile` y `apps/admin-web`.

Contenido: historia de CarSiGo, política de privacidad (Ley 1581 de 2012 /
Decreto 1377 de 2013) y contacto. Antes de publicar, reemplazar los placeholders
`[NOMBRE_RESPONSABLE]`, `[CEDULA_NIT]`, `[DIRECCION]`, `[EMAIL_CONTACTO]`,
`[TELEFONO_CONTACTO]`, `[FECHA_ACTUALIZACION]`, `[Tu nombre]` y las imágenes de
`assets/`.

## Opción A — Firebase Hosting (sitio aparte)

Se publica como un sitio INDEPENDIENTE del panel admin, con su propio target.
Desde la raíz del monorepo:

```bash
# 1. Crear el sitio en el proyecto Firebase (carsigo-9e508)
firebase hosting:sites:create carsigo-public

# 2. Registrar el target y asociarlo al sitio
firebase target:apply hosting carsigo-public carsigo-public

# 3. Añadir el bloque de hosting en firebase.json (si no existe):
#    {
#      "hosting": [
#        { ...sitio del panel admin existente... },
#        {
#          "target": "carsigo-public",
#          "public": "apps/public-web",
#          "ignore": ["firebase.json", "**/.*", "**/node_modules/**"],
#          "rewrites": [{ "source": "**", "destination": "/index.html" }]
#        }
#      ]
#    }

# 4. Desplegar SOLO este sitio
firebase deploy --only hosting:carsigo-public
```

Resultado esperado: https://carsigo-public.web.app

Nota: el paso 3 requiere editar `firebase.json`; hacerlo en una pasada de
deploy autorizada (regla de oro: nada de deploy sin orden explícita).

## Opción B — GitHub Pages (gratuita)

1. En GitHub: Settings > Pages.
2. Source: "Deploy from a branch" (o GitHub Actions).
3. Si se usa rama: crear una rama `gh-pages` cuyo contenido sea la carpeta
   `apps/public-web` en la raíz (o configurar Pages para publicar desde
   `/apps/public-web` si la opción está disponible en el repo).
4. Guardar; la URL quedará como `https://<usuario>.github.io/<repo>/`.

Alternativa con Actions: un workflow que copie `apps/public-web` al artifact
de Pages (`actions/upload-pages-artifact` + `actions/deploy-pages`).

## Validación local

```bash
cd apps/public-web
python -m http.server 8000
# Abrir http://localhost:8000
```

Comprobar: navegación por anclas (#inicio, #historia, #privacidad, #contacto),
menú móvil, diseño responsive y que NO hay peticiones a Firebase ni a ningún
SDK externo (pestaña Network del navegador).
