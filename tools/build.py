"""Проверка, чистая сборка и упаковка AMM. Требуется только Python 3.10+ и HEMTT."""
import argparse
from hashlib import sha256
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "addons/main"
VERSION = "0.2.0"
ADDONS = ("main", "animations", "audio")
HORN = Path("sounds/bhop_horn.ogg")


def run(cwd, *args, capture=False):
    print("+", *args, flush=True)
    proc = subprocess.run(args, cwd=cwd, stdin=subprocess.DEVNULL,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          encoding="utf-8", errors="replace")
    if not capture or proc.returncode:
        print(proc.stdout, end="")
    proc.check_returncode()
    return proc.stdout


def find_hemtt():
    local = ROOT / ".amm-local/bin/hemtt.exe"
    exe = os.environ.get("AMM_HEMTT") or (str(local) if local.is_file() else shutil.which("hemtt"))
    if not exe or not Path(exe).is_file():
        raise ValueError("HEMTT не найден. Укажите путь к программе в AMM_HEMTT или PATH.")
    return str(Path(exe).resolve())


def stage(work):
    # Только перечисленные входы. Тесты, логи, ключи и файлы других модов не копируются.
    sources = [ROOT / ".hemtt/project.toml", ROOT / "mod.cpp", ROOT / "amm_ca.paa", ROOT / ".gitignore",
               ADDON / "addon.toml", ROOT / "addons/audio" / HORN]
    manifest = {}
    for name in ADDONS:
        folder = ROOT / "addons" / name
        sources.extend([folder / "config.cpp", folder / "$PBOPREFIX$"])
        functions = sorted((folder / "functions").glob("fn_*.sqf"))
        sources.extend(functions)
        manifest[name] = {path.stem[3:] for path in functions}
    for source in sources:
        target = work / source.relative_to(ROOT)
        target.parent.mkdir(exist_ok=True, parents=True)
        shutil.copyfile(source, target)
    return manifest


def verify_pbo(hemtt, work, pbo, addon, functions):
    report = run(work, hemtt, "utils", "pbo", "inspect", pbo, "--format", "json", "--no-color", capture=True)
    digests = re.findall(r"(?:Stored|Actual):\s+([0-9a-f]{40})", report)
    if len(digests) != 2 or digests[0] != digests[1]:
        raise ValueError("Контрольная сумма PBO не совпадает")
    if rf"prefix: x\amm\addons\{addon}" not in report or f"version: {VERSION}" not in report:
        raise ValueError("Неверный префикс или версия")
    entries = json.loads(next((s for s in report.splitlines() if s.startswith("[{")), "[]"))
    expected = {"config.bin"} | {f"functions\\fn_{name}.{ext}" for name in functions for ext in ("sqf", "sqfc")}
    if addon == "audio":
        entry = HORN.as_posix().replace("/", "\\")
        expected.add(entry)
        run(work, hemtt, "utils", "pbo", "extract", pbo, entry, HORN.name)
        if (work / HORN.name).read_bytes() != (ROOT / "addons/audio" / HORN).read_bytes():
            raise ValueError("Вложенный OGG отличается от исходного файла")
    actual = {item["filename"] for item in entries}
    if actual != expected or len(entries) != len(expected) or not all(x["size"] > 0 for x in entries):
        raise ValueError(f"Ошибка состава PBO. Различия {sorted(actual ^ expected)}")
    run(work, hemtt, "utils", "pbo", "extract", pbo, "config.bin", f"{addon}.bin")
    run(work, hemtt, "utils", "config", "derapify", f"{addon}.bin", f"{addon}.cpp")
    config = (work / f"{addon}.cpp").read_text(encoding="utf-8")
    if f"class amm_{addon}" not in config or (addon == "audio" and "class amm_bhopHorn" not in config):
        raise ValueError(f"Нет регистрации AMM {addon} в config.bin")
    for name in functions:
        if not re.search(r"\bclass\s+" + re.escape(name) + r"\s*\{", config):
            raise ValueError(f"В config.bin нет функции {name}")
    print(f"Состав и контрольная сумма PBO проверены. Функций AMM — {len(functions)}.")


def archive(pbos):
    members = {f"@AMM/addons/{pbo.name}": pbo.read_bytes() for pbo in pbos}
    members["@AMM/mod.cpp"] = (ROOT / "mod.cpp").read_bytes()
    members["@AMM/amm_ca.paa"] = (ROOT / "amm_ca.paa").read_bytes()
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as out:
        for name, data in members.items():
            info = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
            info.create_system = 0
            out.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with zipfile.ZipFile(buffer) as check:
        if check.testzip() or check.namelist() != list(members) or any(check.read(k) != v for k, v in members.items()):
            raise ValueError("Проверка содержимого ZIP не прошла")
    return buffer.getvalue()


def publish_local(data, install=None, variant='Full'):
    digest = sha256(data).hexdigest()
    dest = ROOT / "dist"
    dest.mkdir(exist_ok=True)
    path = dest / f"AMM-{VERSION}-{variant}-{digest[:12]}.zip"
    if path.exists():
        if path.read_bytes() != data:
            raise ValueError(f"Существующий файл отличается, сохранён без изменений {path}")
    else:
        with path.open("xb") as stream:
            stream.write(data)
    print(f"ZIP {path}\nSHA-256 {digest}")
    if install is not None:
        parent = install.expanduser().resolve(strict=True)
        if not parent.is_dir():
            raise ValueError("Для установки укажите существующий каталог")
        target = parent / "@AMM"
        if target.exists():
            target = parent / f"@AMM-{VERSION}-{digest[:12]}"
        target.mkdir(exist_ok=False)
        with zipfile.ZipFile(io.BytesIO(data)) as bundle:
            for name in bundle.namelist():
                out = target / name.removeprefix("@AMM/")
                out.parent.mkdir(exist_ok=True)
                with out.open("xb") as stream:
                    stream.write(bundle.read(name))
        print(f"Отдельная локальная копия {target}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--install", type=Path, help="Родительский каталог для новой копии @AMM")
    parser.add_argument("--binarize", action="store_true", help="Использовать установленный BI Binarize")
    opts = parser.parse_args()
    if sys.version_info < (3, 10):
        raise ValueError("Нужен Python 3.10 или новее")
    hemtt = find_hemtt()
    run(ROOT, hemtt, "--version")
    run(ROOT, sys.executable, "-B", "-X", "utf8", "-m", "unittest", "discover", "-s", "tests", "-v")
    run(ROOT, hemtt, "check", "--pedantic", "--error-on-all", "--no-color")
    if opts.binarize:
        if not os.environ.get("HEMTT_BINARIZE_PATH"):
            local = ROOT / ".amm-local/paths.json"
            if local.is_file():
                game = Path(json.loads(local.read_text(encoding="utf-8-sig"))["arma3"])
                os.environ["HEMTT_BINARIZE_PATH"] = str(game.parent / "Arma 3 Tools/Binarize")
        doctor = run(ROOT, hemtt, "doctor", "--no-color")
        if not re.search(r"\[ok\]\s+Arma 3 Tools", doctor, re.I):
            raise ValueError("HEMTT не видит Binarize. Укажите каталог в HEMTT_BINARIZE_PATH.")
    work_root = ROOT / "build"
    work_root.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="AMM build ", dir=work_root) as tmp:
        work = Path(tmp)
        functions = stage(work)
        args = [] if opts.binarize else ["--no-bin"]
        run(work, hemtt, "build", "--no-color", *args)
        folder = work / ".hemttout/build/addons"
        pbos = {name: folder / f"amm_{name}.pbo" for name in ADDONS}
        if set(folder.glob("*.pbo")) != set(pbos.values()):
            raise ValueError("Неверный набор PBO")
        for name, pbo in pbos.items():
            verify_pbo(hemtt, work, pbo, name, functions[name])
        publish_local(archive([pbos["main"]]), variant="Core")
        publish_local(archive(pbos.values()), opts.install)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError, zipfile.BadZipFile) as error:
        sys.exit(f"Сборка не завершена. {error}")
