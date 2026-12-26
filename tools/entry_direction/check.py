"""Exercise the paired StarDict books on a disposable, rooted API 28 AVD."""
import io
import os
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageChops

PACKAGE = "org.eu.mumulhl.ciyue.full.dev"
DATA = f"/data/data/{PACKAGE}"
DB = f"{DATA}/app_flutter/dictionary_list.sqlite"
OUT = Path("results")
MODES = {"auto": 80, "rtl": 140, "ltr": 200}


def adb(*args, stdin=None):
    return subprocess.check_output(["adb", *args], input=stdin, timeout=60).decode().strip()


def shell(command):
    return adb("shell", command)


def wait_for(predicate, label, timeout=60):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if predicate():
            return
        time.sleep(2)
    raise RuntimeError(f"Timed out waiting for {label}")


def launch():
    shell(f"am start -W -n {PACKAGE}/org.eu.mumulhl.ciyue.MainActivity")


def seed():
    launch()
    wait_for(lambda: "history" in shell(f'test -s {DB} && sqlite3 {DB} ".tables" || true'),
             "Ciyue database")
    time.sleep(3)
    shell(f"am force-stop {PACKAGE}")
    adb("push", "books", "/data/local/tmp/")
    shell(f"cd {DATA} && cp -R /data/local/tmp/books files/ && "
          "chown -R $(stat -c %u .) files/books && restorecon -RF files/books")
    # IDs are deterministic only on a fresh install. Fail on a populated DB.
    sql = f""".bail on
BEGIN;
INSERT INTO dictionary_list(id,title,"order",path,type)
VALUES(1,'HTML',0,'{DATA}/files/books/HTML',2),(2,'Native',1,'{DATA}/files/books/Native',2);
UPDATE dict_group SET dict_ids='1,2' WHERE id=1;
INSERT INTO history(word) VALUES('bus');
COMMIT;
"""
    adb("shell", "sqlite3", DB, stdin=sql.encode())
    launch()


def screenshot():
    data = subprocess.check_output(["adb", "exec-out", "screencap", "-p"], timeout=30)
    return Image.open(io.BytesIO(data)).convert("RGB")


# Vertical bounds of each line at 400 x 760, 200 dpi, with the header removed.
ROWS = {"HTML": (2, 34), "CSS": (34, 61), "mixed": (63, 93),
        "bdo": (101, 137), "code": (142, 175), "native": (258, 296)}


def compare(screen, version, mode):
    # The three newer providers share the same expected layout.
    family = "66" if version.startswith("66.") else "83"
    reference = Path(__file__).with_name(f"{family}-{mode}.png")
    actual = screen.crop((0, 182, 318, 478))
    with Image.open(reference) as expected:
        errors = []
        for name, (top, bottom) in ROWS.items():
            box = (0, top, 318, bottom)
            target = expected.crop(box)
            # Allow small raster offsets, but retain absolute alignment.
            best = float("inf")
            for dx in range(-2, 3):
                for dy in range(-3, 4):
                    sample = actual.crop((dx, top + dy, 318 + dx, bottom + dy))
                    diff = ImageChops.difference(target, sample).convert("L")
                    # Ignore the two outer columns affected by horizontal offsets.
                    count = sum(diff.crop((2, 0, 316, bottom - top)).histogram()[75:])
                    best = min(best, count)
            if best > 15:
                errors.append(f"{name}: {best} differing pixels")
        return errors


def check_mode(version, mode):
    shell("input tap 190 65")
    time.sleep(1)
    shell(f"input tap 216 {MODES[mode]}")
    time.sleep(2)
    for _ in range(10):
        screen = screenshot()
        screen.save(OUT / f"{mode}.png")
        errors = compare(screen, version, mode)
        if not errors:
            return
        time.sleep(1)
    raise AssertionError(f"{mode}: {errors}")


def main(version):
    def active():
        state = shell("dumpsys webviewupdate")
        (OUT / "provider.txt").write_text(state)
        return f"Current WebView package (name, version): (com.android.webview, {version})" in state

    wait_for(active, version)
    seed()
    time.sleep(5)
    screenshot().save(OUT / "home.png")
    shell("input tap 112 265")
    wait_for(lambda: "WebViewFactory: Loading com.android.webview version " + version
             in adb("logcat", "-d", "-s", "WebViewFactory:I"), "WebViewFactory")
    time.sleep(5)
    failures = []
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
        for mode in MODES:
            try:
                check_mode(version, mode)
                status = "PASS"
            except AssertionError as exc:
                failures.append(str(exc))
                status = "FAIL"
            print(version, mode, status, flush=True)
            print(f"- WebView {version} / {mode}: {status}", file=summary, flush=True)
    if failures or not active() or not shell(f"pidof {PACKAGE}"):
        raise SystemExit(f"Entry checks failed: {failures}")


if __name__ == "__main__":
    main(sys.argv[1])
