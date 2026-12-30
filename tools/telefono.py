#!/usr/bin/env python3
"""Alibi sul telefono: lo apre in Safari (o Chrome) attraverso il Wi-Fi di casa.

Uso: python3 tools/telefono.py [porta]     poi sul telefono l'indirizzo che scrive. Ctrl+C per chiudere.

Il motore di Godot parte solo su una pagina https, quindi serve un certificato: lo si crea qui la prima volta e resta in
`.telefono/`. Il telefono non lo conosce e avvisa: e' normale, si va avanti lo stesso. Si vedono solo i file di `build/web`,
letti all'avvio: dopo una nuova esportazione va riavviato.
"""
import gzip
import http.server
import mimetypes
import os
import pathlib
import ssl
import subprocess
import sys
import urllib.parse

GIOCO = pathlib.Path(__file__).resolve().parent.parent
PORTA = 3153
GIORNI = "365"
ATTESA = 60                 # secondi: oltre, chi non parla viene lasciato andare
TIPI = {".wasm": "application/wasm", ".js": "text/javascript", ".html": "text/html; charset=utf-8", ".pck": "application/octet-stream"}
RICHIESTA = """[req]
distinguished_name = nome
x509_extensions = uso
prompt = no
[nome]
CN = Alibi sul telefono
[uso]
subjectAltName = IP:{indirizzo},DNS:{nome}
extendedKeyUsage = serverAuth
basicConstraints = critical,CA:FALSE
"""


def contenuti(cartella):
    """I soli file che si possono chiedere: via -> (tipo, intero, compresso)."""
    if not (cartella / "index.html").is_file():
        raise SystemExit(f"Manca la versione web in {cartella}: va esportata prima (vedi LEGGIMI.md).")
    trovati = {}
    for file in sorted(f for f in cartella.iterdir() if f.is_file() and not f.name.startswith(".")):
        tipo = TIPI.get(file.suffix) or mimetypes.guess_type(file.name)[0] or "application/octet-stream"
        intero = file.read_bytes()
        trovati = {**trovati, "/" + file.name: (tipo, intero, gzip.compress(intero, 6))}
    return {**trovati, "/": trovati["/index.html"]}


def certificato(cartella, indirizzo, nome):
    """(certificato, chiave) per questo indirizzo; si rifa' solo se l'indirizzo e' cambiato."""
    pem, chiave, richiesta = cartella / "certificato.pem", cartella / "chiave.pem", cartella / "richiesta.cnf"
    testo = RICHIESTA.format(indirizzo=indirizzo, nome=nome)
    if pem.is_file() and chiave.is_file() and richiesta.is_file() and richiesta.read_text() == testo and _ancora_buono(pem):
        return pem, chiave
    cartella.mkdir(mode=0o700, parents=True, exist_ok=True)
    richiesta.unlink(missing_ok=True)       # torna solo a lavoro finito: se ci si ferma a meta', la prossima volta si rifa'
    bozza = cartella / "bozza.cnf"
    bozza.write_text(testo)
    esito = subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-sha256", "-days", GIORNI, "-config", str(bozza),
                            "-keyout", str(chiave), "-out", str(pem)], capture_output=True, text=True)
    if esito.returncode:
        raise SystemExit("Certificato non creato:\n" + esito.stderr)
    chiave.chmod(0o600)
    bozza.replace(richiesta)
    return pem, chiave


def _ancora_buono(pem):
    return subprocess.run(["openssl", "x509", "-checkend", "86400", "-noout", "-in", str(pem)], capture_output=True).returncode == 0


def apri(indirizzo, porta, file, chiavi):
    """Il server, gia' in ascolto. L'accordo https si fa nel filo di ogni telefono, cosi' uno lento non ferma gli altri."""
    class Sportello(http.server.BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"
        timeout = ATTESA

        def do_GET(self):
            self._rispondi(True)

        def do_HEAD(self):
            self._rispondi(False)

        def _rispondi(self, col_corpo):
            tipo, intero, compresso = file.get(urllib.parse.urlsplit(self.path).path, (None, b"", b""))
            corto = tipo and len(compresso) < len(intero) and "gzip" in self.headers.get("Accept-Encoding", "")
            corpo = compresso if corto else intero
            self.send_response(200 if tipo else 404)
            self.send_header("Content-Type", tipo or "text/plain")
            self.send_header("Content-Length", str(len(corpo)))
            self.send_header("Cache-Control", "no-cache")
            if corto:
                self.send_header("Content-Encoding", "gzip")
            self.end_headers()
            if col_corpo:
                self.wfile.write(corpo)

    class Server(http.server.ThreadingHTTPServer):
        def handle_error(self, richiesta, da):
            errore = sys.exc_info()[1]
            if not isinstance(errore, (ssl.SSLError, ConnectionError, TimeoutError)):
                super().handle_error(richiesta, da)
                return
            print(f"{da[0]}: collegamento chiuso ({errore})", flush=True)   # succede quando il telefono avvisa del certificato

    regole = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    regole.load_cert_chain(*map(str, chiavi))
    server = Server((indirizzo, porta), Sportello)
    server.socket = regole.wrap_socket(server.socket, server_side=True, do_handshake_on_connect=False)
    return server


def _chiedi_al_mac(*comando):
    return subprocess.run(comando, capture_output=True, text=True).stdout.strip()


def main():
    porta = int(sys.argv[1]) if len(sys.argv) > 1 else PORTA
    indirizzo = os.environ.get("INDIRIZZO") or _chiedi_al_mac("ipconfig", "getifaddr", "en0") or _chiedi_al_mac("ipconfig", "getifaddr", "en1")
    if not indirizzo:
        raise SystemExit("Il Mac non e' su una rete Wi-Fi.")
    nome = (_chiedi_al_mac("scutil", "--get", "LocalHostName") or "alibi") + ".local"
    server = apri(indirizzo, porta, contenuti(GIOCO / "build/web"), certificato(GIOCO / ".telefono", indirizzo, nome))
    print(f"Sul telefono, con lo stesso Wi-Fi del Mac: https://{indirizzo}:{porta}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("Chiuso.")
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
