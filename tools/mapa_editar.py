"""Abre o mapa com salvamento: o que a pessoa responde ou edita vai para tools/mapa_edicoes.json.

python tools/mapa_editar.py --abrir     abre no navegador (so neste computador)
python tools/mapa_editar.py --lista     mostra as edicoes com a posicao no jogo
python tools/mapa_editar.py --conferir  depois de aplicar, medir e gerar a pagina: confere e arquiva as que ja estao no jogo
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
APPLIED = pathlib.Path(os.environ.get("MAPA_APLICADAS", ROOT / "tools/mapa_aplicadas.json"))  # edicoes que ja estao no jogo
NEAR = 0.03  # metros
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
        done = read(APPLIED, {})  # uma pagina aberta desde antes ainda manda as edicoes ja aplicadas
        write(SAVED, data | {"edits": {k: e for k, e in data["edits"].items() if k not in done}})
        self.reply(200, b"{}")

    def log_message(self, *_):
        pass


def read(path, empty):
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else empty


def write(path, data):
    part = path.with_suffix(".tmp")
    part.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    part.replace(path)


def page_objects():
    text = PAGE.read_text(encoding="utf-8")
    return json.JSONDecoder().raw_decode(text[text.index("const D=") + 8:])[0]["obj"]["objects"]


def step(e, level):
    """Passo da edicao nos eixos do jogo. Subsolo desenhado de lado: inverso de mapa_objetos.TURN."""
    x, y, z = e["d"]
    return [z, y, -x] if level == 2 else [x, y, z]


def listing():
    """Cada edicao com a peca do jogo e o centro antes e depois, em coordenadas do jogo."""
    objects = {o["id"]: o for o in page_objects()}
    saved = read(SAVED, {"ans": {}, "edits": {}})
    for key, value in saved["ans"].items():
        print(f"resposta {value}: {key}")
    for key, e in saved["edits"].items():
        o = objects.get(key)
        if not o:
            print(f"NAO ACHEI (ja aplicada? rode --conferir): {key}")
            continue
        d = step(e, o["l"])
        new = [round(a + b, 3) for a, b in zip(o["c"], d)]
        print(f"{o['n']} | {o['r']} | feita no mapa {e.get('mapa')}\n  peca: {o['p']}\n  centro {o['c']} -> {new} (andou {d}, girou {e['yaw']} graus)")


def settle(objects, edits, applied):
    """Separa as edicoes que a medicao nova confirma. Devolve (pendentes, aplicadas, problemas)."""
    today = {o["id"] for o in objects}
    left, done, bad = {}, {k: v for k, v in applied.items() if k not in today}, []  # voltou ao lugar antigo: pode editar de novo
    for key, e in edits.items():
        kind, name, _, box = key.split("|")
        box = [float(v) for v in box.split(",")]
        goal = [(box[i] + box[i + 3]) / 2 + e["d"][i] for i in range(3)]
        middle = lambda o: [(o["b"][i] + o["b"][i + 3]) / 2 for i in range(3)]
        there = [o for o in objects if o["id"].split("|")[:2] == [kind, name] and math.dist(middle(o), goal) <= NEAR]
        if key in today or not there:
            left[key] = e
            bad.append(f"{'ainda no lugar antigo' if key in today else 'saiu do lugar, mas nao esta onde a pessoa pos'}: {key}")
        else:
            done[key] = e | {"agora": there[0]["id"]}
    return left, done, bad


def check():
    saved = read(SAVED, {"ans": {}, "edits": {}})
    left, done, bad = settle(page_objects(), saved["edits"], read(APPLIED, {}))
    write(APPLIED, done)
    write(SAVED, saved | {"edits": left})
    print(f"{len(saved['edits']) - len(left)} no lugar certo, arquivadas em {APPLIED.name}")
    print(*bad, sep="\n")
    return bool(bad)


def selfcheck():
    thing = lambda x: {"id": f"T|n|s|{x:.2f},0.00,0.00,{x + 1:.2f},1.00,1.00", "b": [x, 0, 0, x + 1, 1, 1]}
    edit, old = {"d": [2, 0, 0], "yaw": 0}, thing(0)["id"]
    left, done, bad = settle([thing(2)], {old: edit}, {})
    assert not left and not bad and done[old]["agora"] == thing(2)["id"], "aplicada nao foi reconhecida"
    assert settle([thing(0)], {old: edit}, {})[2], "peca parada passou"
    assert settle([thing(1)], {old: edit}, {})[2], "peca no lugar errado passou"
    assert not settle([thing(0)], {}, done)[1], "peca que voltou ficou travada"


if __name__ == "__main__":
    if "--lista" in sys.argv:
        sys.stdout.reconfigure(encoding="utf-8")
        listing()
        sys.exit()
    if "--conferir" in sys.argv:
        sys.stdout.reconfigure(encoding="utf-8")
        selfcheck()
        sys.exit(check())
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    print(f"Mapa em http://localhost:{PORT}/#revisao  (Ctrl+C fecha)", flush=True)
    if "--abrir" in sys.argv:
        webbrowser.open(f"http://localhost:{PORT}/#revisao")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
