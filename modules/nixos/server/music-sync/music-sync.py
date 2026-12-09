#!/usr/bin/env python3
"""Lädt die komplette Diskografie der Künstler aus artists.txt von YouTube Music,
schreibt saubere Tags, und sortiert alles per beets nach Navidrome.

Ablauf pro Künstler:
  1. Künstler über ytmusicapi suchen (oder feste Channel-ID aus artists.txt)
  2. Alle Alben + Singles/EPs auflisten
  3. Pro Release: Tracks mit yt-dlp in bester Qualität laden (mit Retries),
     Tags aus den YouTube-Music-Metadaten schreiben, Cover speichern
  4. Alle fertigen Releases per beets in MUSIC_DIR einsortieren:
     <Albumartist>/<Album>/<Track> - <Titel>.<ext>

Bereits importierte Releases stehen in state.json und werden übersprungen.
"""

import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

import mutagen
from mutagen.easymp4 import EasyMP4
from ytmusicapi import YTMusic

SYNC = Path(os.environ.get("MUSIC_SYNC_DIR", "/srv/music-sync"))
BEETS_CONFIG = os.environ["BEETS_CONFIG"]

ARTISTS_FILE = SYNC / "artists.txt"
INCOMING = SYNC / "incoming"
STATE_FILE = SYNC / "state.json"
COOKIES = SYNC / "cookies.txt"  # optional, z.B. für YouTube Premium (256 kbit/s)

ATTEMPTS = 4  # Download-Versuche pro Release und Lauf
MAX_INCOMPLETE_RUNS = 3  # nach so vielen Läufen wird auch ein unvollständiges Release importiert
AUDIO_EXT = {".opus", ".m4a", ".mp3", ".ogg", ".flac"}

ARTISTS_TEMPLATE = """\
# Ein Künstler pro Zeile. Optional mit fester YouTube-Music-Channel-ID,
# falls die Suche den falschen Künstler findet:
#   Name | UCxxxxxxxxxxxxxxxxxxxxxx
# Zeilen mit # werden ignoriert.
"""


def log(msg: str) -> None:
    print(msg, flush=True)


def retry(fn, what: str, attempts: int = 4):
    for i in range(1, attempts + 1):
        try:
            return fn()
        except Exception as e:  # noqa: BLE001 - Netzwerk/Parsing, alles erneut versuchen
            if i == attempts:
                raise
            wait = 15 * i
            log(f"  ! {what} fehlgeschlagen ({e}); neuer Versuch in {wait}s")
            time.sleep(wait)


def read_artists() -> list[tuple[str, str | None]]:
    if not ARTISTS_FILE.exists():
        ARTISTS_FILE.write_text(ARTISTS_TEMPLATE)
        log(f"{ARTISTS_FILE} angelegt - bitte Künstler eintragen.")
        return []
    out = []
    for line in ARTISTS_FILE.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        name, _, channel = (p.strip() for p in line.partition("|"))
        out.append((name, channel or None))
    return out


def load_state() -> dict:
    if STATE_FILE.exists():
        return json.loads(STATE_FILE.read_text())
    return {"done": {}, "incomplete": {}}


def save_state(state: dict) -> None:
    tmp = STATE_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(state, indent=2, ensure_ascii=False))
    tmp.replace(STATE_FILE)


def resolve_artist(yt: YTMusic, name: str, channel: str | None) -> tuple[str, str]:
    if channel:
        return name, channel
    results = retry(lambda: yt.search(name, filter="artists", limit=5), "Künstlersuche")
    if not results:
        raise RuntimeError(f"Kein Künstler gefunden für '{name}'")
    exact = [r for r in results if r.get("artist", "").casefold() == name.casefold()]
    best = (exact or results)[0]
    log(f"  Künstler: {best['artist']} ({best['browseId']})")
    return best["artist"], best["browseId"]


def list_releases(yt: YTMusic, channel_id: str) -> dict[str, str]:
    """browseId -> Titel aller Alben, Singles und EPs."""
    artist = retry(lambda: yt.get_artist(channel_id), "Künstlerseite")
    releases: dict[str, str] = {}
    for key in ("albums", "singles"):
        section = artist.get(key)
        if not section:
            continue
        items = section.get("results", [])
        if section.get("browseId") and section.get("params"):
            try:
                items = retry(
                    lambda: yt.get_artist_albums(section["browseId"], section["params"]),
                    f"Liste '{key}'",
                )
            except Exception as e:  # noqa: BLE001
                log(f"  ! Vollständige Liste '{key}' nicht abrufbar ({e}), nehme Vorschau")
        for item in items:
            if item.get("browseId"):
                releases[item["browseId"]] = item.get("title", "?")
    return releases


def present_ids(outdir: Path) -> dict[str, Path]:
    return {p.stem: p for p in outdir.iterdir() if p.suffix in AUDIO_EXT}


def download(ids: list[str], outdir: Path) -> list[str]:
    """Lädt fehlende Tracks mit Wiederholungen. Gibt noch fehlende IDs zurück."""
    missing = [i for i in ids if i not in present_ids(outdir)]
    for attempt in range(1, ATTEMPTS + 1):
        if not missing:
            break
        log(f"  Download Versuch {attempt}/{ATTEMPTS}: {len(missing)} Track(s)")
        cmd = [
            "yt-dlp",
            "-f", "bestaudio/best",
            "-x", "--audio-format", "best",  # keine Neukodierung, Opus/M4A bleibt wie es ist
            "--audio-quality", "0",
            "--ignore-errors",
            "--no-overwrites", "--continue",
            "--retries", "10", "--fragment-retries", "10", "--extractor-retries", "3",
            "--retry-sleep", "exp=1:60",
            "--sleep-interval", "1", "--max-sleep-interval", "4",
            "--concurrent-fragments", "4",
            "--remote-components", "ejs:github",  # JS-Challenge-Solver von GitHub laden
            "-o", str(outdir / "%(id)s.%(ext)s"),
        ]
        if COOKIES.exists():
            cmd += ["--cookies", str(COOKIES)]
        cmd += [f"https://music.youtube.com/watch?v={i}" for i in missing]
        subprocess.run(cmd, check=False)
        have = present_ids(outdir)
        missing = [i for i in missing if i not in have]
        if missing and attempt < ATTEMPTS:
            time.sleep(30 * attempt)
    return missing


def fetch_cover(album: dict, outdir: Path) -> None:
    cover = outdir / "cover.jpg"
    thumbs = album.get("thumbnails") or []
    if cover.exists() or not thumbs:
        return
    url = re.sub(r"=w\d+-h\d+.*$", "=w1200-h1200", thumbs[-1]["url"])
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=30) as r:
            cover.write_bytes(r.read())
    except Exception as e:  # noqa: BLE001
        log(f"  ! Cover nicht ladbar: {e}")


def tag_album(album: dict, fallback_artist: str, outdir: Path) -> None:
    files = present_ids(outdir)
    tracks = album.get("tracks", [])
    total = len(tracks)
    album_artist = ", ".join(a["name"] for a in album.get("artists") or []) or fallback_artist
    for idx, t in enumerate(tracks, 1):
        path = files.get(t.get("videoId") or "")
        if not path:
            continue
        f = mutagen.File(path, easy=True)
        if f is None:
            log(f"  ! Tags nicht schreibbar: {path.name}")
            continue
        n = t.get("trackNumber") or idx
        track_artists = ", ".join(a["name"] for a in t.get("artists") or []) or album_artist
        f["title"] = t["title"]
        f["artist"] = track_artists
        f["album"] = album["title"]
        f["albumartist"] = album_artist
        if album.get("year"):
            f["date"] = str(album["year"])
        if isinstance(f, EasyMP4):
            f["tracknumber"] = f"{n}/{total}"
        else:
            f["tracknumber"] = str(n)
            f["tracktotal"] = str(total)
        f.save()


def process_release(yt: YTMusic, bid: str, artist: str, state: dict) -> Path | None:
    album = retry(lambda: yt.get_album(bid), "Album-Infos")
    log(f"- {album['title']} ({album.get('year', '?')})")
    ids = [t["videoId"] for t in album.get("tracks", []) if t.get("videoId")]
    if not ids:
        log("  ! keine abspielbaren Tracks, übersprungen")
        state["done"][bid] = {"title": album["title"], "tracks": 0}
        return None
    outdir = INCOMING / bid
    outdir.mkdir(parents=True, exist_ok=True)

    missing = download(ids, outdir)
    if missing:
        runs = state["incomplete"].get(bid, 0) + 1
        state["incomplete"][bid] = runs
        log(f"  ! {len(missing)} Track(s) fehlen (Lauf {runs}/{MAX_INCOMPLETE_RUNS}): {missing}")
        if runs < MAX_INCOMPLETE_RUNS:
            return None
        log("  ! importiere unvollständig")

    fetch_cover(album, outdir)
    tag_album(album, artist, outdir)
    return outdir


def import_with_beets(dirs: list[Path]) -> bool:
    log(f"beets: importiere {len(dirs)} Release(s)")
    r = subprocess.run(["beet", "-c", BEETS_CONFIG, "import", "-q", *map(str, dirs)])
    return r.returncode == 0


def main() -> int:
    SYNC.mkdir(parents=True, exist_ok=True)
    INCOMING.mkdir(exist_ok=True)
    (SYNC / "beets").mkdir(exist_ok=True)
    lock = open(SYNC / ".lock", "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        log("Läuft bereits ein anderer music-sync, Abbruch.")
        return 1

    state = load_state()
    yt = YTMusic()
    ready: dict[str, Path] = {}

    for name, channel in read_artists():
        log(f"== {name}")
        try:
            artist, channel_id = resolve_artist(yt, name, channel)
            releases = list_releases(yt, channel_id)
        except Exception as e:  # noqa: BLE001
            log(f"  ! Künstler übersprungen: {e}")
            continue
        new = {b: t for b, t in releases.items() if b not in state["done"]}
        log(f"  {len(releases)} Releases, {len(new)} neu")
        for bid in new:
            try:
                outdir = process_release(yt, bid, artist, state)
            except Exception as e:  # noqa: BLE001
                log(f"  ! Release {bid} fehlgeschlagen: {e}")
                continue
            finally:
                save_state(state)
            if outdir:
                ready[bid] = outdir

    # Releases, die nicht in state["done"] stehen (unvollständig oder beets-Fehler),
    # werden beim nächsten Lauf erneut versucht; bereits geladene Tracks bleiben in incoming/.
    if ready:
        if import_with_beets(list(ready.values())):
            for bid, d in ready.items():
                state["done"][bid] = {"imported": time.strftime("%F")}
                state["incomplete"].pop(bid, None)
                if d.exists() and not any(p.suffix in AUDIO_EXT for p in d.rglob("*")):
                    shutil.rmtree(d, ignore_errors=True)
            save_state(state)
        else:
            log("! beets-Import fehlgeschlagen; Dateien bleiben in incoming/ und werden beim nächsten Lauf erneut importiert")
            return 1
    log("Fertig.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
