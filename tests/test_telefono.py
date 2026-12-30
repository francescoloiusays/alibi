"""Prove di tools/telefono.py: python3 -m unittest tests/test_telefono.py"""
import gzip
import http.client
import pathlib
import ssl
import subprocess
import sys
import tempfile
import threading
import unittest
from unittest import mock

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "tools"))
import telefono  # noqa: E402

PAGINA = b"<html>alibi</html>"
MOTORE = b"\0asm" + b"motore " * 5000


class ProvaTelefono(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.provvisoria = tempfile.TemporaryDirectory(prefix="alibi_telefono_")
        base = pathlib.Path(cls.provvisoria.name)
        cls.gioco = base / "web"
        cls.gioco.mkdir()
        (cls.gioco / "index.html").write_bytes(PAGINA)
        (cls.gioco / "index.wasm").write_bytes(MOTORE)
        (cls.gioco / ".nascosto").write_text("no")
        (base / "segreto.txt").write_text("fuori dalla cartella del gioco")
        cls.chiavi = base / "chiavi"
        cls.certificato = telefono.certificato(cls.chiavi, "127.0.0.1", "prova.local")
        cls.server = telefono.apri("127.0.0.1", 0, telefono.contenuti(cls.gioco), cls.certificato)
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.provvisoria.cleanup()

    def chiedi(self, via, metodo="GET", **intestazioni):
        fiducia = ssl.create_default_context(cafile=str(self.certificato[0]))
        linea = http.client.HTTPSConnection("127.0.0.1", self.server.server_address[1], context=fiducia, timeout=5)
        try:
            linea.request(metodo, via, headers=intestazioni)
            risposta = linea.getresponse()
            return risposta, risposta.read()
        finally:
            linea.close()

    def test_la_pagina_arriva_in_https(self):
        for via in ("/", "/index.html", "/?prova=1"):
            risposta, corpo = self.chiedi(via)
            self.assertEqual((risposta.status, corpo), (200, PAGINA), via)
            self.assertIn("text/html", risposta.getheader("Content-Type"))

    def test_il_motore_ha_il_tipo_giusto_e_viaggia_compresso(self):
        risposta, corpo = self.chiedi("/index.wasm", **{"Accept-Encoding": "gzip, br"})
        self.assertEqual(risposta.getheader("Content-Type"), "application/wasm")
        self.assertEqual(risposta.getheader("Content-Encoding"), "gzip")
        self.assertLess(len(corpo), len(MOTORE) // 4)
        self.assertEqual(gzip.decompress(corpo), MOTORE)

    def test_senza_gzip_arriva_intero(self):
        risposta, corpo = self.chiedi("/index.wasm")
        self.assertIsNone(risposta.getheader("Content-Encoding"))
        self.assertEqual(corpo, MOTORE)

    def test_fuori_dal_gioco_non_si_esce(self):
        for via in ("/../segreto.txt", "/%2e%2e/segreto.txt", "/.nascosto", "/chiavi/chiave.pem", "//etc/passwd"):
            self.assertEqual(self.chiedi(via)[0].status, 404, via)

    def test_non_si_scrive(self):
        self.assertEqual(self.chiedi("/index.html", "POST")[0].status, 501)

    def test_chi_resta_appeso_non_blocca_gli_altri(self):
        import socket
        with socket.create_connection(self.server.server_address, timeout=5):
            self.assertEqual(self.chiedi("/")[0].status, 200)

    def test_il_certificato_si_tiene_finche_l_indirizzo_e_lo_stesso(self):
        prima = self.certificato[0].read_bytes()
        self.assertEqual(telefono.certificato(self.chiavi, "127.0.0.1", "prova.local")[0].read_bytes(), prima)
        self.assertEqual(self.certificato[1].stat().st_mode & 0o077, 0)
        with tempfile.TemporaryDirectory() as altra:
            uno = telefono.certificato(pathlib.Path(altra), "10.0.0.1", "prova.local")[0].read_bytes()
            due = telefono.certificato(pathlib.Path(altra), "10.0.0.2", "prova.local")[0].read_bytes()
            self.assertNotEqual(uno, due)

    def test_interrotto_a_meta_non_tiene_il_certificato_vecchio(self):
        with tempfile.TemporaryDirectory() as altra:
            cartella = pathlib.Path(altra)
            vecchio = telefono.certificato(cartella, "10.0.0.1", "prova.local")[0].read_bytes()
            with mock.patch.object(telefono.subprocess, "run", side_effect=KeyboardInterrupt), self.assertRaises(KeyboardInterrupt):
                telefono.certificato(cartella, "10.0.0.2", "prova.local")
            self.assertNotEqual(telefono.certificato(cartella, "10.0.0.2", "prova.local")[0].read_bytes(), vecchio)

    def test_senza_versione_web_lo_dice(self):
        with tempfile.TemporaryDirectory() as vuota, self.assertRaises(SystemExit) as uscita:
            telefono.contenuti(pathlib.Path(vuota))
        self.assertIn("versione web", str(uscita.exception))


if __name__ == "__main__":
    unittest.main()
