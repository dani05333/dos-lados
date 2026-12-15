"""Un Supabase de mentira, solo para probar el guardado en la nube sin internet.

Imita lo que usa el juego: renovar el pase, leer el usuario y la tabla «perfiles»
(leer, crear, cambiar y borrar), cada usuario viendo solo lo suyo.

Uso:  python3 tools/nube/supabase_falso.py 8765
Después: godot --headless --path game --script res://tests/probar_nube.gd -- http://127.0.0.1:8765
"""
import json
import sys
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

CLAVE = "clave-de-prueba"
PASES = {"pase-1": "u1", "pase-2": "u1"}        # pase -> usuario
REFRESCOS = {"refresco-bueno": "pase-2"}
USUARIOS = {"u1": "dani@ejemplo.cl"}
filas = []       # {"id", "usuario", "nombre", "partida", "creado", "actualizado"}
reloj = [0]


def ahora() -> str:
    reloj[0] += 1
    return "2026-12-15T00:00:%02d+00:00" % reloj[0]


class Manejador(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def _responder(self, codigo, datos=None):
        cuerpo = b"" if datos is None else json.dumps(datos).encode()
        self.send_response(codigo)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(cuerpo)))
        self.end_headers()
        self.wfile.write(cuerpo)

    def _cuerpo(self):
        largo = int(self.headers.get("Content-Length", 0))
        return json.loads(self.rfile.read(largo) or b"null") if largo else None

    def _usuario(self):
        pase = self.headers.get("Authorization", "").removeprefix("Bearer ")
        return PASES.get(pase)

    def _manejar(self, metodo):
        url = urlparse(self.path)
        consulta = parse_qs(url.query)
        if url.path == "/__prueba/editar" and metodo == "POST":
            datos = self._cuerpo()
            for f in filas:
                if f["id"] == datos["id"]:
                    f["partida"] = datos["partida"]
                    f["actualizado"] = ahora()
            return self._responder(200, {})
        if url.path == "/__prueba/vaciar" and metodo == "POST":
            filas.clear()
            return self._responder(200, {})
        if url.path == "/__prueba/filas":
            return self._responder(200, filas)
        if self.headers.get("apikey") != CLAVE:
            return self._responder(401, {"message": "falta apikey"})
        if url.path == "/auth/v1/token" and metodo == "POST":
            nuevo = REFRESCOS.get((self._cuerpo() or {}).get("refresh_token"))
            if not nuevo:
                return self._responder(400, {"error": "invalid_grant"})
            return self._responder(200, {"access_token": nuevo, "refresh_token": "refresco-bueno", "expires_in": 3600})
        usuario = self._usuario()
        if usuario is None:
            return self._responder(401, {"message": "JWT expired"})
        if url.path == "/auth/v1/user":
            return self._responder(200, {"id": usuario, "email": USUARIOS[usuario]})
        if url.path == "/auth/v1/logout":
            return self._responder(204)
        if url.path != "/rest/v1/perfiles":
            return self._responder(404, {})
        mias = [f for f in filas if f["usuario"] == usuario]
        id_buscado = consulta.get("id", [""])[0].removeprefix("eq.")
        if metodo == "GET":
            return self._responder(200, [{k: f[k] for k in ("id", "nombre", "partida", "actualizado")} for f in mias])
        if metodo == "POST":
            datos = self._cuerpo()
            fila = {"id": str(uuid.uuid4()), "usuario": usuario, "nombre": datos["nombre"],
                    "partida": datos.get("partida", {}), "creado": ahora()}
            fila["actualizado"] = fila["creado"]
            filas.append(fila)
            return self._responder(201, [fila])
        if metodo == "PATCH":
            cambiadas = []
            for f in mias:
                if f["id"] == id_buscado:
                    f.update(self._cuerpo())
                    f["actualizado"] = ahora()
                    cambiadas.append(f)
            return self._responder(200, cambiadas)
        if metodo == "DELETE":
            filas[:] = [f for f in filas if not (f["usuario"] == usuario and f["id"] == id_buscado)]
            return self._responder(204)
        return self._responder(405, {})

    def do_GET(self):
        self._manejar("GET")

    def do_POST(self):
        self._manejar("POST")

    def do_PATCH(self):
        self._manejar("PATCH")

    def do_DELETE(self):
        self._manejar("DELETE")


if __name__ == "__main__":
    puerto = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    ThreadingHTTPServer(("127.0.0.1", puerto), Manejador).serve_forever()
