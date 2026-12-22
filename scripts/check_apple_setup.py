"""Checks the GitHub secrets and Apple records an upload needs, and registers the bundle ID.

Never prints a secret. Adapted from normiecore/dashcam-claude's apple_identity.py. Apple only lets
people create the app record on its website, so a missing one stops here with instructions.
"""
import base64
import json
import os
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

BUNDLE = "com.normiecore.shellbound"
SECRETS = ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8", "APPLE_TEAM_ID")


def fail(message):
    raise SystemExit("::error::" + message + " See docs/TESTFLIGHT.md.")


def b64(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def raw_signature(der):
    """Turns OpenSSL's DER signature into the 64 bytes a web token uses."""
    def integer(offset):
        length = der[offset + 1]
        return der[offset + 2:offset + 2 + length], offset + 2 + length
    r, offset = integer(2)  # A P-256 signature is short enough for one-byte lengths.
    s, _ = integer(offset)
    return b"".join(int.from_bytes(x, "big").to_bytes(32, "big") for x in (r, s))


def token():
    now = int(time.time())
    header = {"alg": "ES256", "kid": os.environ["ASC_KEY_ID"], "typ": "JWT"}
    claims = {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}
    message = ".".join(b64(json.dumps(part).encode()) for part in (header, claims))
    with tempfile.TemporaryDirectory() as folder:
        key = Path(folder, "key.p8")
        key.touch(0o600)
        key.write_text(os.environ["ASC_KEY_P8"].strip() + "\n")
        result = subprocess.run(["openssl", "dgst", "-sha256", "-sign", str(key)],
                                input=message.encode(), capture_output=True)
    if result.returncode:
        fail("ASC_KEY_P8 could not be read as a key. Paste the whole AuthKey file, including its first and last lines.")
    return message + "." + b64(raw_signature(result.stdout))


def reason(error):
    """Apple's own explanation, which tells a pending agreement from a key without enough access."""
    try:
        problems = json.load(error)["errors"]
        return " ".join(f"[{item.get('code')}] {item.get('title', '')} {item.get('detail', '')}" for item in problems)
    except (ValueError, KeyError, TypeError, AttributeError):
        return "no reason given."


def connect():
    """Returns a function that calls App Store Connect: call(path) reads, call(path, body) creates."""
    missing = [name for name in SECRETS if not os.environ.get(name)]
    if missing:
        fail("Missing repository secrets: " + ", ".join(missing) + ".")
    authorization = "Bearer " + token()

    def call(path, body=None):
        request = urllib.request.Request(
            "https://api.appstoreconnect.apple.com/v1/" + path,
            data=json.dumps(body).encode() if body else None,
            headers={"Authorization": authorization, "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(request, timeout=45) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            fail(f"Apple refused {request.get_method()} {path.split('?')[0]} with {error.code}: {reason(error)}")

    return call


def find_app(call):
    apps = call("apps?" + urllib.parse.urlencode({"filter[bundleId]": BUNDLE}))["data"]
    return next((app["id"] for app in apps if app["attributes"]["bundleId"] == BUNDLE), None)


def main():
    call = connect()
    # The filter also matches longer IDs that start the same way, so compare exactly.
    found = call("bundleIds?" + urllib.parse.urlencode({"filter[identifier]": BUNDLE}))["data"]
    if not any(item["attributes"]["identifier"] == BUNDLE for item in found):
        call("bundleIds", {"data": {"type": "bundleIds", "attributes": {
            "identifier": BUNDLE, "name": "Shellbound", "platform": "IOS"}}})
        print("Registered bundle ID " + BUNDLE)
    if not find_app(call):
        fail(f"The bundle ID {BUNDLE} is ready, but there is no app record yet. In App Store Connect choose "
             "Apps > + > New App and pick that bundle ID, then run this again.")
    print("Apple setup is ready")


if __name__ == "__main__":
    main()
