"""Makes what signing needs through Apple's own interface, for when Xcode's sign-in can't, and takes it away afterwards.

    python3 scripts/signing.py make FOLDER    a certificate with its key (signing.p12, password in signing.txt) and a
                                              profile (signing.mobileprovision) for this app, for this one build
    python3 scripts/signing.py remove FOLDER  revokes that certificate and deletes that profile, and nothing else

Xcode's sign-in fails with "Authentication failed" whenever it has to make a new profile, such as after an iCloud
container was linked to the app, though Apple takes the same key here. Revoking the certificate doesn't touch builds that
were uploaded with it: Apple signs those again itself. Never prints a name, a number of the team or a key, as logs are public.
"""
import base64
import json
import os
import secrets
import subprocess
import sys
import urllib.parse
from pathlib import Path

from check_apple_setup import BUNDLE, fail
from friends_beta import Apple

NAME = "Teacup Tide build"


def run(*args, **more):
    return subprocess.run(args, check=True, capture_output=True, **more).stdout


def make(apple, folder):
    folder.mkdir(parents=True, exist_ok=True)
    folder.chmod(0o700)
    os.umask(0o077)
    key, request = folder / "key.pem", folder / "request.pem"
    run("openssl", "genrsa", "-out", str(key), "2048")
    run("openssl", "req", "-new", "-key", str(key), "-subj", f"/CN={NAME}", "-out", str(request))
    certificate = apple.add("certificates", {"certificateType": "DISTRIBUTION", "csrContent": request.read_text()})
    made = {"certificate": certificate["id"]}
    (folder / "made.json").write_text(json.dumps(made))  # At once, so that it is taken away whatever goes wrong next.
    found = apple("bundleIds?" + urllib.parse.urlencode({"filter[identifier]": BUNDLE}))["data"]
    bundle = next((b["id"] for b in found if b["attributes"]["identifier"] == BUNDLE), None) or fail("The app has no bundle ID.")
    profile = apple("profiles", {"data": {"type": "profiles",
        "attributes": {"name": f"{NAME} {os.environ.get('BUILD_NUMBER') or secrets.token_hex(4)}", "profileType": "IOS_APP_STORE"},
        "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle}},
                          "certificates": {"data": [{"type": "certificates", "id": certificate["id"]}]}}}})["data"]
    made["profile"] = profile["id"]
    (folder / "made.json").write_text(json.dumps(made))
    (folder / "uuid.txt").write_text(profile["attributes"]["uuid"])
    (folder / "signing.mobileprovision").write_bytes(base64.b64decode(profile["attributes"]["profileContent"]))
    der, pem, password = folder / "certificate.cer", folder / "certificate.pem", folder / "signing.txt"
    der.write_bytes(base64.b64decode(certificate["attributes"]["certificateContent"]))
    run("openssl", "x509", "-inform", "DER", "-in", str(der), "-out", str(pem))
    password.write_text(secrets.token_hex(16))
    run("openssl", "pkcs12", "-export", "-inkey", str(key), "-in", str(pem), "-out", str(folder / "signing.p12"),
        "-passout", f"file:{password}", "-certpbe", "PBE-SHA1-3DES", "-keypbe", "PBE-SHA1-3DES", "-macalg", "sha1")  # What macOS can read.
    key.unlink()
    print("Made a certificate and a profile for this build")


def remove(apple, folder):
    note = folder / "made.json"
    if not note.exists():
        print("Nothing was made, so nothing is taken away")
        return
    made = json.loads(note.read_text())
    for kind in ("profile", "certificate"):  # The profile first: it leans on the certificate.
        if made.get(kind):
            apple(f"{kind}s/{made[kind]}", method="DELETE")
            print(f"Took the {kind} away again")
    note.unlink()


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("make", "remove"):
        fail("Say make or remove, and a folder.")
    {"make": make, "remove": remove}[sys.argv[1]](Apple(), Path(sys.argv[2]))
