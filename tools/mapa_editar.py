"""Abre o mapa com salvamento: o que a pessoa responde ou edita vai para tools/mapa_edicoes.json.

python tools/mapa_editar.py --abrir     abre no navegador (so neste computador)
python tools/mapa_editar.py --lista     mostra as edicoes com a posicao no jogo
"""
import http.server
import json
import math
import os
import pathlib
import sys
import webbrowser

ROOT = pathlib.Path(__file__).resolve().parent.parent
PAGE = ROOT / "docs/mapa/mapa.html"
SAVED = pathlib.Path(os.environ.get("MAPA_EDICOES", ROOT / "tools/mapa_edicoes.json"))
PORT = int(os.environ.get("PORT", 8765))
LIMIT = 2_000_000


def valid(data):
    """So aceita o formato da pagina: respostas em texto e edicoes com 3 numeros e giro."""
    number = lambda v: isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(v) and abs(v) < 1000
    return (isinstance(data, dict) and set(data) == {"ans", "edits"} and all(isinstance(v, dict) for v in data.values())
            and all(isinstance(v, str) for v in data["ans"].values())
            and all(isinstance(e, dict) and isinstance(e.get("d"), list) and len(e["d"]) == 3 and all(map(number, e["d"])) and number(e.get("yaw"))
                    for e in data["edits"].values()))


class Handler(http.server.BaseHTTPRequestHandler):
    def reply(self, code, body=b"", kind="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", kind + "; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def local(self):
        """Outro site aberto no navegador nao pode ler nem gravar aqui."""
        hosts = {f"localhost:{PORT}", f"127.0.0.1:{PORT}"}
        origin = self.headers.get("Origin")
        return self.headers.get("Host") in hosts and (not origin or origin.removeprefix("http://") in hosts)

    def do_GET(self):
        if not self.local():
            return self.reply(403)
        if self.path.split("?")[0] == "/":
            return self.reply(200, PAGE.read_bytes(), "text/html")
        if self.path == "/edicoes":
            return self.reply(200, SAVED.read_bytes() if SAVED.exists() else b"null")
        self.reply(404)

    def do_PUT(self):
        size = int(self.headers.get("Content-Length") or 0)
        if not self.local() or self.path != "/edicoes" or not 0 < size < LIMIT:
            return self.reply(403)
        try:
            data = json.loads(self.rfile.read(size))
        except ValueError:
            return self.reply(400)
        if not valid(data):
            return self.reply(400)
        part = SAVED.with_suffix(".tmp")
        part.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
        part.replace(SAVED)
        self.reply(200, b"{}")

    def log_message(self, *_):
        pass


def listing():
    """Cada edicao com a peca do jogo e o centro antes e depois, em coordenadas do jogo."""
    text = PAGE.read_text(encoding="utf-8")
    data = json.JSONDecoder().raw_decode(text[text.index("const D=") + 8:])[0]
    objects = {o["id"]: o for o in data["obj"]["objects"]}
    saved = json.loads(SAVED.read_text(encoding="utf-8")) if SAVED.exists() else {"ans": {}, "edits": {}}
    for key, value in saved["ans"].items():
        print(f"resposta {value}: {key}")
    for key, e in saved["edits"].items():
        o = objects.get(key)
        if not o:
            print(f"NAO ACHEI (ja aplicada ou peca mudou): {key}")
            continue
        x, y, z = e["d"]
        step = [z, y, -x] if o["l"] == 2 else [x, y, z]  # subsolo desenhado de lado: inverso de mapa_objetos.TURN
        new = [round(a + b, 3) for a, b in zip(o["c"], step)]
        print(f"{o['n']} | {o['r']} | feita no mapa {e.get('mapa')}\n  peca: {o['p']}\n  centro {o['c']} -> {new} "
              f"(andou {step}, girou {e['yaw']} graus)")


if __name__ == "__main__":
    if "--lista" in sys.argv:
        sys.stdout.reconfigure(encoding="utf-8")
        listing()
        sys.exit()
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    print(f"Mapa em http://localhost:{PORT}/#revisao  (Ctrl+C fecha)", flush=True)
    if "--abrir" in sys.argv:
        webbrowser.open(f"http://localhost:{PORT}/#revisao")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
