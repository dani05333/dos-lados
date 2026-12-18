# Cuenta, perfiles y guardado en la nube

## Cómo funciona
- Cada **perfil** tiene su propia partida (`user://perfiles/<id>.json`). Lo maneja el autoload `Cuenta`
  (`game/scripts/autoload/cuenta.gd`); `Juego` solo guarda en el archivo del perfil elegido.
- La primera vez, la partida de antes (`user://partida.json`) pasa sola al primer perfil.
- **Sin cuenta**: los perfiles viven solo en ese aparato.
- **Con cuenta de Google** (solo en la versión web): los perfiles se guardan también en Supabase,
  tabla `perfiles`, y se ven desde cualquier aparato. Al guardar, el juego sube la partida 2 s después.
  Sin internet guarda en el aparato y sube la próxima vez (gana lo del aparato si no alcanzó a subir).
- La primera vez que entras, si tu cuenta no tiene perfiles, se suben los de ese aparato.
- Al salir, los perfiles de la cuenta se quitan del aparato (siguen en la nube).
- La configuración está en `game/data/nube.json`: dirección del proyecto y **clave pública**.
  La clave secreta nunca va en el repo: la seguridad la dan las reglas de `docs/nube/supabase.sql`.

## Poner en marcha (una sola vez)
Los nombres de los menús pueden cambiar un poco.

### Supabase (la base de datos, gratis)
1. Entra a supabase.com > **Start your project** (puedes entrar con tu GitHub).
2. **New project**: nombre `dos-lados`, plan Free, región South America (São Paulo).
   Inventa una contraseña de base de datos y guárdala tú (el juego no la usa).
3. **SQL Editor** > New query > pega todo `docs/nube/supabase.sql` > **Run**.
4. **Authentication > URL Configuration**:
   - Site URL: `https://dani05333.github.io/dos-lados/`
   - Redirect URLs: agrega `https://dani05333.github.io/dos-lados/**`
5. **Authentication > Sign In / Providers > Google**: deja esta página abierta; ahí sale la
   *Callback URL* (`https://<tu-proyecto>.supabase.co/auth/v1/callback`) que pide Google.

### Google (el botón «Entrar con Google»)
6. Entra a console.cloud.google.com > crea un proyecto `dos-lados`.
7. **Google Auth Platform** (pantalla de consentimiento): nombre «Dos lados del frente», tu correo,
   tipo External. En **Audience**, agrega tu Gmail como usuario de prueba (o publica la app).
8. **Clients > Create client > Web application**:
   - Authorized JavaScript origins: `https://dani05333.github.io`
   - Authorized redirect URIs: la Callback URL del paso 5.
9. Copia el **Client ID** y el **Client secret** en la página de Google de Supabase (paso 5),
   activa Google y guarda. El secret va solo ahí.

### El juego
10. En Supabase, **Project Settings > API Keys** (o Data API): copia la **Project URL** y la
    **publishable key** (`sb_publishable_...`, o la `anon` antigua) en `game/data/nube.json`.

## Para saber
- El plan gratis de Supabase pausa el proyecto si pasa una semana sin uso; se reactiva desde su página.
- Probar sin internet: `python3 tools/nube/supabase_falso.py 8765` y después
  `godot --headless --path game --script res://tests/probar_nube.gd -- http://127.0.0.1:8765`.
- Si la nube rechaza algo, la hoja «Perfiles» lo dice debajo de «Conectado como», con el código y el
  mensaje de Supabase (por ejemplo «La nube respondió 403: new row violates row-level security policy»).
  Con eso se sabe si falta algo en Supabase (tabla, reglas) o si es otra cosa.
- Cada perfil que sube a la nube lleva un id elegido por el juego antes de pedir. Si la respuesta se
  pierde, el segundo intento cambia esa misma fila (no la repite).
- En la web, el nombre del perfil nuevo se pide con la ventanita del navegador: en el iPhone el teclado
  tapaba el campo y el botón de crear.
- Lo mismo con el nombre de la bienvenida (`bienvenida.gd`): en la web el campo no se puede escribir
  directo y, al tocarlo, se abre la ventanita del navegador. Así le aparece el teclado al celular.
