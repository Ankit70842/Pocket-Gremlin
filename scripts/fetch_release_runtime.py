"""Fetch one pinned official Windows template through validated HTTP ranges.

No third-party Python dependencies. Avoids downloading the 1.35 GB cross-platform
archive; zipfile validates the selected entry's CRC while decompressing it.
"""
from pathlib import Path
import hashlib
import io
import json
import re
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / ".tools" / "runtime-fetch"
DEST = ROOT / ".tools" / "godot-release"
URL = "https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/Godot_v4.5.1-stable_export_templates.tpz"


def range_header(path):
    matches = re.findall(r"content-range:\s*bytes\s+(\d+)-(\d+)/(\d+)", path.read_text(), re.I)
    if not matches:
        raise RuntimeError("Server did not honor a bounded range; refusing full download")
    return tuple(map(int, matches[-1]))


def request(start, end):
    body, headers = WORK / "range.bin", WORK / "headers.txt"
    cache = WORK / f"cache-{start}-{end}.bin"
    info = cache.with_suffix(".json")
    expected = end - start + 1
    for _ in range(3):
        received = cache.stat().st_size if cache.exists() else 0
        if received == expected and info.exists():
            return cache.read_bytes(), json.loads(info.read_text())["total"]
        if received > expected:
            raise RuntimeError("Cached range has an invalid size")
        first = start + received
        result = subprocess.run([
            "curl.exe", "--location", "--fail", "--silent", "--show-error",
            "--max-time", "120", "--range", f"{first}-{end}",
            "--max-filesize", str(end - first + 1),
            "--dump-header", str(headers), "--output", str(body), URL,
        ])
        actual_first, last, total = range_header(headers)
        if (actual_first, last) != (first, end):
            raise RuntimeError("Unexpected content range")
        data = body.read_bytes()
        if len(data) > end - first + 1:
            raise RuntimeError("Oversized response")
        with cache.open("ab") as stream:
            stream.write(data)
        info.write_text(json.dumps({"total": total}))
        if result.returncode not in (0, 28):
            raise RuntimeError(f"Download failed: curl {result.returncode}")
    if cache.stat().st_size != expected:
        raise RuntimeError("Incomplete bounded range; rerun to resume")
    return cache.read_bytes(), json.loads(info.read_text())["total"]


class RemoteArchive(io.RawIOBase):
    def __init__(self, size):
        self.size, self.position, self.transferred = size, 0, 0

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.position

    def seek(self, offset, whence=0):
        self.position = offset + (0 if whence == 0 else self.position if whence == 1 else self.size)
        return self.position

    def read(self, count=-1):
        count = min(count if count >= 0 else self.size - self.position, self.size - self.position)
        if count <= 0:
            return b""
        data, total = request(self.position, self.position + count - 1)
        if total != self.size:
            raise RuntimeError("Archive changed during download")
        self.position += count
        self.transferred += count
        return data


def main():
    WORK.mkdir(parents=True, exist_ok=True)
    DEST.mkdir(parents=True, exist_ok=True)
    # Recover the previous version's partial bounded download without re-fetching it.
    old_body, old_headers = WORK / "range.bin", WORK / "headers.txt"
    if old_body.exists() and old_headers.exists():
        first, last, total = range_header(old_headers)
        cache = WORK / f"cache-{first}-{last}.bin"
        if not cache.exists() and 0 < old_body.stat().st_size <= last-first+1:
            cache.write_bytes(old_body.read_bytes())
            cache.with_suffix(".json").write_text(json.dumps({"total": total}))
    _, total = request(0, 0)
    source = RemoteArchive(total)
    with zipfile.ZipFile(source) as archive:
        entries = [entry for entry in archive.infolist() if entry.filename == "templates/windows_release_x86_64.exe"]
        if len(entries) != 1:
            raise RuntimeError("Expected exactly one Windows release template")
        entry = entries[0]
        if not 10_000_000 < entry.file_size < 200_000_000:
            raise RuntimeError("Unexpected template size")
        data = archive.read(entry)
    if not data.startswith(b"MZ"):
        raise RuntimeError("Template is not a Windows executable")
    path = DEST / "windows_release_x86_64.exe"
    path.write_bytes(data)
    metadata = {"source": URL, "entry": entry.filename, "bytes": len(data),
                "archive_crc32": f"{entry.CRC:08x}", "sha256": hashlib.sha256(data).hexdigest(),
                "downloaded_bytes": source.transferred, "archive_bytes": total}
    (DEST / "source.json").write_text(json.dumps(metadata, indent=2))
    print(json.dumps(metadata, indent=2))


if __name__ == "__main__":
    main()
