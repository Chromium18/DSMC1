#!/usr/bin/env python3
"""Crea lo zip OvGME di DSMC dalla radice del repository.

Struttura prodotta (identica a quella creata a mano con OvGME):
    DSMC x.y.z/...   cartella della mod
    README.txt       descrizione della mod
    VERSION.txt      versione (x.y.z), letta da DSMC_hooks.lua

I file vengono copiati byte per byte dal repository. Stampa su stdout le variabili per GITHUB_OUTPUT.
"""
import pathlib
import re
import sys
import zipfile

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


def main(root: str, out_dir: str):
    root_p = pathlib.Path(root)
    mods = [p for p in root_p.iterdir() if p.is_dir() and p.name.startswith("DSMC ")]
    if len(mods) != 1:
        sys.exit(f"Attesa una sola cartella 'DSMC x.y.z' nella radice, trovate: {[m.name for m in mods]}")
    mod = mods[0]
    ver, build, date = read_version(mod / "Scripts" / "Hooks" / "DSMC_hooks.lua")
    if mod.name != f"DSMC {ver}":
        print(f"::warning::La cartella '{mod.name}' non corrisponde alla versione {ver} di DSMC_hooks.lua", file=sys.stderr)

    out = pathlib.Path(out_dir) / f"DSMC.{ver}.zip"
    out.parent.mkdir(parents=True, exist_ok=True)

    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in sorted(mod.rglob("*")):
            if p.is_symlink():
                sys.exit(f"Link simbolico non ammesso nel pacchetto: {p}")
            arc = p.relative_to(root_p).as_posix()
            if p.is_dir():
                z.writestr(arc + "/", b"")
            else:
                z.writestr(arc, p.read_bytes())
        z.writestr("README.txt", (root_p / "README.txt").read_bytes().rstrip(b"\r\n"))
        z.writestr("VERSION.txt", ver.encode())

    print(f"version={ver}")
    print(f"build={build}")
    print(f"date={date}")
    print(f"zip={out}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".", sys.argv[2] if len(sys.argv) > 2 else "dist")
