"""Run locally with Python 3.10+, a JDK and authenticated GitHub CLI."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

REPO = "Graveyard9988/Ciyue"
NAMES = ("VOICE_KEYSTORE_B64", "VOICE_STORE_PASSWORD")


def run(*args, data=None):
    return subprocess.run(args, input=data, stdout=subprocess.PIPE, check=True).stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--local-only", action="store_true", help="Skip GitHub upload")
    parser.add_argument("--upload-existing", action="store_true", help="Resume using the same key")
    args = parser.parse_args()
    os.umask(0o077)
    home = Path.home() / ".ciyue-voice-signing"
    key = home / "voice.p12"
    if not shutil.which("keytool"):
        sys.exit("Install a JDK and add keytool to PATH.")
    if not args.local_only:
        run("gh", "auth", "status", "--hostname", "github.com")
        existing = json.loads(run("gh", "secret", "list", "-R", REPO, "--json", "name"))
        if any(x["name"] in NAMES for x in existing):
            sys.exit("Existing signing secret detected. Refusing to overwrite it.")
    if not args.upload_existing:
        if home.exists():
            sys.exit("Key folder already exists. Use --upload-existing to reuse it.")
    elif not key.is_file():
        sys.exit("No existing key found.")
    import getpass
    password = getpass.getpass("Keystore password (save in a password manager): ")
    if len(password) < 16 or not password.isascii() or password.strip() != password:
        sys.exit("Use at least 16 ASCII characters without leading/trailing spaces.")
    if not args.upload_existing and getpass.getpass("Repeat password: ") != password:
        sys.exit("Passwords differ. No key was written.")
    env = dict(os.environ, VOICE_PASSWORD=password)
    common = ["-alias", "voice", "-keystore", str(key), "-storetype", "PKCS12",
              "-storepass:env", "VOICE_PASSWORD"]
    if not args.upload_existing:
        home.mkdir(mode=0o700)
        subprocess.run(["keytool", "-genkeypair", *common, "-keyalg", "RSA", "-keysize",
                        "4096", "-validity", "12000", "-dname", "CN=Ciyue Voice Companion"],
                       env=env, check=True)
    cert = subprocess.check_output(["keytool", "-exportcert", *common], env=env)
    (home / "voice.cer").write_bytes(cert)
    print("Public SHA-256:", hashlib.sha256(cert).hexdigest())
    print("Keep an encrypted offline backup of", key, "and store the password separately.")
    if not args.local_only:
        for name, value in zip(NAMES, (base64.b64encode(key.read_bytes()), password.encode())):
            run("gh", "secret", "set", name, "-R", REPO, data=value)
        print("Uploaded both Actions secrets to", REPO)


if __name__ == "__main__":
    main()
