#!/usr/bin/env python3
"""Crea lo zip OvGME di DSMC dalla radice del repository.

Struttura prodotta (identica a quella di "Make archive" di OvGME):
    DSMC x.y.z/      cartella della mod (con la sua voce di cartella)
    README.txt       descrizione della mod
    VERSION.txt      versione (x.y.z), letta da DSMC_hooks.lua

Lo zip e' scritto a mano per riprodurre il formato di OvGME, che il suo
lettore si aspetta: 4096 byte di zeri iniziali con offset assoluti, voci
di cartella non compresse con attributo DOS 0x10, "made by" MS-DOS, file
vuoti non compressi, ordine cartella per cartella senza distinzione tra
maiuscole e minuscole. Stampa su stdout le variabili per GITHUB_OUTPUT.
"""
import datetime
import pathlib
import re
import struct
import sys
import zlib

PAD = 4096


def read_version(hooks: pathlib.Path):
    src = hooks.read_text(encoding="utf-8", errors="replace")

    def get(name):
        m = re.search(rf'^{name}\s*=\s*"([^"]*)"', src, re.M)
        if not m:
            sys.exit(f"{name} non trovato in {hooks}")
        return m.group(1)

    ver = ".".join(get(n) for n in ("DSMC_MainVersion", "DSMC_SubVersion", "DSMC_SubSubVersion"))
    build, date = get("DSMC_Build"), get("DSMC_Date")
    if not re.fullmatch(r"\d+\.\d+\.\d+", ver) or not re.fullmatch(r"\d+", build) \
            or not re.fullmatch(r"\d{4}/\d{2}/\d{2}", date):
        sys.exit(f"Versione/build/data non validi: {ver!r} {build!r} {date!r}")
    return ver, build, date


def dos_time(dt: datetime.datetime):
    t = (dt.hour << 11) | (dt.minute << 5) | (dt.second // 2)
    d = ((dt.year - 1980) << 9) | (dt.month << 5) | dt.day
    return t, d


class OvgmeZip:
    def __init__(self, path: pathlib.Path):
        self.f = open(path, "wb")
        self.f.write(b"\0" * PAD)
        self.cd = []
        self.t, self.d = dos_time(datetime.datetime.now())

    def add(self, name: str, data=None):
        is_dir = data is None
        raw = b"" if is_dir else data
        crc = zlib.crc32(raw) & 0xFFFFFFFF if raw else 0
        if raw:
            c = zlib.compressobj(9, zlib.DEFLATED, -15)
            comp = c.compress(raw) + c.flush()
            method, ver = 8, 20
        else:
            comp, method, ver = b"", 0, 0
        if not name.isascii():
            sys.exit(f"Nome non ASCII non ammesso nel pacchetto OvGME: {name!r}")
        if len(raw) > 0xFFFFFFFF or self.f.tell() > 0xFFFFFFFF:
            sys.exit("Pacchetto oltre i limiti ZIP classici (4 GB)")
        nb = name.encode("ascii")
        off = self.f.tell()
        self.f.write(struct.pack("<4s5H3L2H", b"PK\x03\x04", ver, 0, method, self.t, self.d,
                                 crc, len(comp), len(raw), len(nb), 0) + nb + comp)
        self.cd.append(struct.pack("<4s6H3L5H2L", b"PK\x01\x02", 0, ver, 0, method, self.t, self.d,
                                   crc, len(comp), len(raw), len(nb), 0, 0, 0, 0,
                                   0x10 if is_dir else 0, off) + nb)

    def close(self):
        start = self.f.tell()
        for e in self.cd:
            self.f.write(e)
        size = self.f.tell() - start
        self.f.write(struct.pack("<4s4H2LH", b"PK\x05\x06", 0, 0, len(self.cd), len(self.cd),
                                 size, start, 0))
        self.f.close()


def walk(z: OvgmeZip, d: pathlib.Path, arc: str):
    for p in sorted(d.iterdir(), key=lambda x: x.name.lower()):
        if p.is_symlink():
            sys.exit(f"Link simbolico non ammesso nel pacchetto: {p}")
        # OvGME su Windows tratta "\" come separatore e ":" come unita': un nome cosi' uscirebbe dalla cartella della mod
        if "\\" in p.name or ":" in p.name:
            sys.exit(f"Nome con separatori non ammesso nel pacchetto: {p}")
        name = f"{arc}/{p.name}"
        if p.is_dir():
            z.add(name + "/")
            walk(z, p, name)
        else:
            z.add(name, p.read_bytes())


def main(root: str, out_dir: str):
    root_p = pathlib.Path(root)
    mods = [p for p in root_p.iterdir() if p.is_dir() and p.name.startswith("DSMC ")]
    if len(mods) != 1:
        sys.exit(f"Attesa una sola cartella 'DSMC x.y.z' nella radice, trovate: {[m.name for m in mods]}")
    mod = mods[0]
    if mod.is_symlink():
        sys.exit(f"Link simbolico non ammesso come cartella della mod: {mod}")
    ver, build, date = read_version(mod / "Scripts" / "Hooks" / "DSMC_hooks.lua")
    if mod.name != f"DSMC {ver}":
        print(f"::warning::La cartella '{mod.name}' non corrisponde alla versione {ver} di DSMC_hooks.lua", file=sys.stderr)

    out = pathlib.Path(out_dir) / f"DSMC.{ver}.zip"
    out.parent.mkdir(parents=True, exist_ok=True)

    z = OvgmeZip(out)
    z.add(mod.name + "/")
    walk(z, mod, mod.name)
    z.add("README.txt", (root_p / "README.txt").read_bytes().rstrip(b"\r\n"))
    z.add("VERSION.txt", ver.encode())
    z.close()

    print(f"version={ver}")
    print(f"build={build}")
    print(f"date={date}")
    print(f"zip={out}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".", sys.argv[2] if len(sys.argv) > 2 else "dist")
