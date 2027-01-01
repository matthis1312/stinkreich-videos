#!/usr/bin/env python3
"""Uploads audio/*.ogg to your own Roblox account and writes the ids into AudioAssets.luau.

Run it on your own computer:
  export ROBLOX_API_KEY=...      create.roblox.com > Open Cloud > API keys, "Assets" read + write
  python3 tools/upload_audio.py --user 123456        (or --group 123456)
  python3 tools/upload_audio.py --user 123456 --dry  only shows what would happen

Sounds that already have an id are skipped, so it can be run again after hitting Roblox's
monthly limit for audio uploads. The key is only read from the environment, never stored.
"""
import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGET = ROOT / "src/ReplicatedStorage/Configurations/AudioAssets.luau"
API = "https://apis.roblox.com/assets/v1/"


def call(path, key, body=None, kind=None):
    headers = {"x-api-key": key}
    if kind:
        headers["Content-Type"] = kind
    with urllib.request.urlopen(urllib.request.Request(API + path, data=body, headers=headers), timeout=60) as answer:
        return json.load(answer)


def upload(path, key, creator):
    request = {
        "assetType": "Audio",
        "displayName": f"Eclipse {path.stem}",
        "description": "Original sound of ECLIPSE: The Last Awakening",
        "creationContext": {"creator": creator},
    }
    edge = uuid.uuid4().hex
    body = (
        f'--{edge}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(request)}\r\n'
        f'--{edge}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\nContent-Type: audio/ogg\r\n\r\n'
    ).encode() + path.read_bytes() + f"\r\n--{edge}--\r\n".encode()
    operation = call("assets", key, body, f"multipart/form-data; boundary={edge}")
    for _ in range(40):
        if operation.get("done"):
            return int(operation["response"]["assetId"])
        time.sleep(1.5)
        operation = call(operation["path"], key)
    raise TimeoutError("Roblox is still working on it; run the tool again later")


def write(ids):
    text = TARGET.read_text()
    lines = "".join(f"\t{name} = {ids[name]},\n" for name in sorted(ids))
    TARGET.write_text(text[: text.index("return {")] + "return {" + ("\n" + lines if lines else "") + "} :: { [string]: number }\n")


def main():
    options = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    who = options.add_mutually_exclusive_group(required=True)
    who.add_argument("--user")
    who.add_argument("--group")
    options.add_argument("--dry", action="store_true")
    chosen = options.parse_args()
    ids = {name: int(value) for name, value in re.findall(r"(?m)^\t(\w+) = (\d+),", TARGET.read_text()) if int(value) > 0}
    waiting = [path for path in sorted((ROOT / "audio").glob("*.ogg")) if path.stem not in ids]
    print(f"{len(ids)} sounds have an id, {len(waiting)} are waiting")
    if chosen.dry:
        print("\n".join(path.stem for path in waiting))
        return 0
    key = os.environ.get("ROBLOX_API_KEY")
    if not key:
        print("ROBLOX_API_KEY is not set, see the top of this file")
        return 1
    creator = {"userId": chosen.user} if chosen.user else {"groupId": chosen.group}
    for path in waiting:
        try:
            ids[path.stem] = upload(path, key, creator)
        except urllib.error.HTTPError as error:
            print(f"{path.stem}: {error.code} {error.read().decode(errors='replace')[:300]}")
            return 1
        except (urllib.error.URLError, TimeoutError, KeyError) as error:
            print(f"{path.stem}: {error}")
            return 1
        write(ids)  # after each one, so nothing is lost when the limit is reached
        print(f"{path.stem}: {ids[path.stem]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
