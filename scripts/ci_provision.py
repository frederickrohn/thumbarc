#!/usr/bin/env python3
"""
Automates App Store Connect signing setup in CI using only an App Store Connect API Key (.p8).
- Creates a temporary IOS_DISTRIBUTION certificate (cleaned up on teardown)
- Ensures both app and keyboard extension Bundle IDs exist
- Creates fresh IOS_APP_STORE provisioning profiles for both targets
- Installs the certificate into the CI keychain and profiles into ~/Library/MobileDevice/Provisioning Profiles
- Writes build/ExportOptions.plist for manual App Store export
"""

import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import jwt  # PyJWT + cryptography

BASE_URL = "https://api.appstoreconnect.apple.com/v1"
APP_BUNDLE_ID = "com.frederickrohn.thumbarc"
EXT_BUNDLE_ID = "com.frederickrohn.thumbarc.extension"
STATE_FILE = Path("build/ci_provision_state.json")


def make_jwt() -> str:
    key_id = os.environ["ASC_KEY_ID"]
    issuer_id = os.environ["ASC_ISSUER_ID"]
    key_path = os.environ["ASC_KEY_PATH"]
    private_key = Path(key_path).read_text()
    now = int(time.time())
    payload = {
        "iss": issuer_id,
        "iat": now - 10,
        "exp": now + 1100,
        "aud": "appstoreconnect-v1",
    }
    token = jwt.encode(payload, private_key, algorithm="ES256", headers={"kid": key_id, "typ": "JWT"})
    return token if isinstance(token, str) else token.decode("utf-8")


def api(method: str, path: str, body: dict | None = None) -> dict:
    url = f"{BASE_URL}{path}"
    headers = {
        "Authorization": f"Bearer {make_jwt()}",
        "Content-Type": "application/json",
    }
    data = json.dumps(body).encode("utf-8") if body is not None else None
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req) as resp:
            raw = resp.read().decode("utf-8")
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="replace")
        print(f"ASC API ERROR {method} {path} -> HTTP {e.code}: {err_body}", file=sys.stderr)
        raise


def find_or_create_bundle_id(identifier: str, name: str) -> str:
    res = api("GET", f"/bundleIds?filter[identifier]={identifier}")
    for item in res.get("data", []):
        if item["attributes"]["identifier"] == identifier:
            print(f"Found Bundle ID {identifier}: {item['id']}")
            return item["id"]

    print(f"Registering Bundle ID {identifier}...")
    created = api(
        "POST",
        "/bundleIds",
        {
            "data": {
                "type": "bundleIds",
                "attributes": {
                    "identifier": identifier,
                    "name": name,
                    "platform": "IOS",
                },
            }
        },
    )
    bid = created["data"]["id"]
    print(f"Registered Bundle ID {identifier}: {bid}")
    return bid


def create_distribution_cert(keychain_path: str, keychain_pass: str) -> str:
    work = Path("build/certs")
    work.mkdir(parents=True, exist_ok=True)
    key_file = work / "dist.key"
    csr_file = work / "dist.csr"
    cer_file = work / "dist.cer"
    p12_file = work / "dist.p12"

    subprocess.run(["openssl", "genrsa", "-out", str(key_file), "2048"], check=True)
    subprocess.run(
        ["openssl", "req", "-new", "-key", str(key_file), "-out", str(csr_file), "-subj", "/CN=ThumbArc CI Distribution"],
        check=True,
    )

    csr_pem = csr_file.read_text()
    res = api(
        "POST",
        "/certificates",
        {
            "data": {
                "type": "certificates",
                "attributes": {
                    "certificateType": "IOS_DISTRIBUTION",
                    "csrContent": csr_pem,
                },
            }
        },
    )
    cert_id = res["data"]["id"]
    cert_b64 = res["data"]["attributes"]["certificateContent"]
    cer_file.write_bytes(base64.b64decode(cert_b64))
    print(f"Created temporary IOS_DISTRIBUTION certificate: {cert_id}")

    # Persist cert_id immediately so cleanup always revokes it even if a later command fails
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    STATE_FILE.write_text(json.dumps({"cert_id": cert_id, "profile_ids": []}))

    # Convert DER cert + RSA key to PKCS#12 and import into CI keychain
    pem_file = work / "dist.pem"
    subprocess.run(["openssl", "x509", "-inform", "DER", "-in", str(cer_file), "-out", str(pem_file)], check=True)
    p12_pass = "ci-temp-pass"
    subprocess.run(
        [
            "openssl", "pkcs12", "-export",
            "-out", str(p12_file),
            "-inkey", str(key_file),
            "-in", str(pem_file),
            "-passout", f"pass:{p12_pass}",
        ],
        check=True,
    )
    subprocess.run(
        ["security", "import", str(p12_file), "-P", p12_pass, "-A", "-t", "cert", "-f", "pkcs12", "-k", keychain_path],
        check=True,
    )
    subprocess.run(
        ["security", "set-key-partition-list", "-S", "apple-tool:,apple:,codesign:", "-s", "-k", keychain_pass, keychain_path],
        check=True,
    )
    return cert_id


def create_appstore_profile(bundle_id_resource: str, cert_id: str, name: str) -> tuple[str, str]:
    profiles_dir = Path.home() / "Library/MobileDevice/Provisioning Profiles"
    profiles_dir.mkdir(parents=True, exist_ok=True)

    res = api(
        "POST",
        "/profiles",
        {
            "data": {
                "type": "profiles",
                "attributes": {
                    "name": name,
                    "profileType": "IOS_APP_STORE",
                },
                "relationships": {
                    "bundleId": {"data": {"type": "bundleIds", "id": bundle_id_resource}},
                    "certificates": {"data": [{"type": "certificates", "id": cert_id}]},
                },
            }
        },
    )
    profile_id = res["data"]["id"]
    uuid = res["data"]["attributes"]["uuid"]
    content_b64 = res["data"]["attributes"]["profileContent"]
    out_path = profiles_dir / f"{uuid}.mobileprovision"
    out_path.write_bytes(base64.b64decode(content_b64))
    print(f"Created & installed App Store profile '{name}' (id={profile_id}, uuid={uuid})")
    return profile_id, name


def setup():
    keychain_path = os.environ["CI_KEYCHAIN_PATH"]
    keychain_pass = os.environ["CI_KEYCHAIN_PASS"]
    team_id = os.environ["APPLE_TEAM_ID"]

    cert_id = create_distribution_cert(keychain_path, keychain_pass)
    state = {"cert_id": cert_id, "profile_ids": []}
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    STATE_FILE.write_text(json.dumps(state))

    app_bid = find_or_create_bundle_id(APP_BUNDLE_ID, "ThumbArc")
    ext_bid = find_or_create_bundle_id(EXT_BUNDLE_ID, "ThumbArc Keyboard Extension")

    ts = int(time.time())
    app_pid, app_pname = create_appstore_profile(app_bid, cert_id, f"ThumbArc App Store CI {ts}")
    state["profile_ids"].append(app_pid)
    STATE_FILE.write_text(json.dumps(state))

    ext_pid, ext_pname = create_appstore_profile(ext_bid, cert_id, f"ThumbArc Ext Store CI {ts}")
    state["profile_ids"].append(ext_pid)
    STATE_FILE.write_text(json.dumps(state))

    export_plist = f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>app-store-connect</string>
  <key>teamID</key>
  <string>{team_id}</string>
  <key>signingStyle</key>
  <string>manual</string>
  <key>signingCertificate</key>
  <string>iPhone Distribution</string>
  <key>provisioningProfiles</key>
  <dict>
    <key>{APP_BUNDLE_ID}</key>
    <string>{app_pname}</string>
    <key>{EXT_BUNDLE_ID}</key>
    <string>{ext_pname}</string>
  </dict>
</dict>
</plist>
"""
    Path("build/ExportOptions.plist").write_text(export_plist)
    print("Wrote build/ExportOptions.plist")


def cleanup():
    if not STATE_FILE.exists():
        print("No CI provisioning state to clean up.")
        return
    state = json.loads(STATE_FILE.read_text())
    for pid in state.get("profile_ids", []):
        try:
            api("DELETE", f"/profiles/{pid}")
            print(f"Deleted temporary profile {pid}")
        except Exception as e:
            print(f"Warning: failed to delete profile {pid}: {e}")
    cert_id = state.get("cert_id")
    if cert_id:
        try:
            api("DELETE", f"/certificates/{cert_id}")
            print(f"Revoked temporary certificate {cert_id}")
        except Exception as e:
            print(f"Warning: failed to revoke certificate {cert_id}: {e}")


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in ("setup", "cleanup"):
        print("Usage: ci_provision.py [setup|cleanup]", file=sys.stderr)
        sys.exit(2)
    if sys.argv[1] == "setup":
        setup()
    else:
        cleanup()
