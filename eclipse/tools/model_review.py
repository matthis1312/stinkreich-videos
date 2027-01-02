#!/usr/bin/env python3
"""Model review: pictures of every flagged model before and after it was reworked.

  model_review.py before  <shots.json> <catalogue.json>...            one picture per model, as it was
  model_review.py compare <shots.json> <pictures> [--only a,b] --before a.json,b.json --after c.json,d.json
  model_review.py wishes  <out.json> <catalogue.json>...              where the "before" models stand
  model_review.py prompts <out.md>                                    briefs for an image generator
  model_review.py draw    <before pictures> <out dir> [--model name] [--only a,b] [--quality medium]

`draw` sends the picture of the old model and its brief to the OpenAI image service. It never
handles a key: the key is added by the network proxy of the environment it runs in.
The list of flagged models is tests/render/review.json; the pictures are drawn by
tests/render/render.mjs from the output of tests/render/catalogue.luau.
"""
import base64
import json
import os
import sys
import urllib.error
import urllib.request
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = json.load(open(os.path.join(HERE, "../tests/render/review.json")))["models"]
CELL = (560, 520)

BRIEF = (
    "Concept art reference for a stylised 3D game asset, redesigned from the attached blockout picture. "
    "Subject: {subject}. Improve it like this: {design}. "
    "Keep the camera angle, the arrangement, the footprint and the overall height of the blockout. The orange figure only shows the "
    "size of a player; leave it out. "
    "Style: hand-crafted low-poly dark fantasy anime role-playing game, chunky readable silhouette, bevelled and faceted forms, "
    "deliberate hand-placed details, buildable from simple solid shapes (boxes, wedges, cylinders, spheres), flat painted materials, "
    "no photographic textures and no fine sculpted noise. Colours: {palette}. "
    "Plain dark grey studio background, soft key light from the upper left, the whole object visible and centred, no text, no people, no logos."
)


def brief(model):
    return BRIEF.format(**model)


def option(name, default=None):
    if name in sys.argv:
        return sys.argv[sys.argv.index(name) + 1]
    return default


def chosen():
    only = option("--only")
    wanted = set(only.split(",")) if only else None
    return [m for m in MODELS if not wanted or m["id"] in wanted]


def load(paths):
    books = []
    for path in paths:
        data = json.load(open(path))
        books.append((os.path.abspath(path), {(c["name"], c["group"]): c for c in data["cells"]}))
    return books


def find(books, name, group):
    for index, (_, cells) in enumerate(books):
        if (name, group) in cells:
            return index
    return None


def before(out, paths):
    books, shots = load(paths), {}
    for model in MODELS:
        items = []
        for cell in model["cells"]:
            index = find(books, cell["name"], cell["group"])
            if index is None:
                print("missing", model["id"], cell["name"], cell["group"])
                continue
            items.append({"scene": index, "name": cell["name"], "group": cell["group"], "view": cell["view"], "label": ""})
        columns = min(len(items), 2)
        rows = (len(items) + columns - 1) // columns
        shots["before_" + model["id"]] = sheet(columns, rows, [b[0] for b in books], items)
    json.dump(shots, open(out, "w"))
    print(len(shots), "pictures")


def sheet(columns, rows, scenes, items):
    return {"size": [columns * CELL[0], rows * CELL[1]], "cell": list(CELL), "columns": columns, "scenes": scenes, "items": items}


def compare(out, pictures):
    old, new = load(option("--before").split(",")), load(option("--after").split(","))
    scenes, shots = [b[0] for b in old + new], {}
    for model in chosen():
        items = []
        reference = next((p for p in (os.path.join(pictures, f"reference_{model['id']}.{e}") for e in ("png", "jpg", "webp")) if os.path.exists(p)), None)
        for position, cell in enumerate(model["cells"]):
            was, now = find(old, cell["name"], cell["group"]), find(new, cell.get("after", cell["name"]), cell["group"])
            if was is None or now is None:
                print("missing", model["id"], cell["name"], "before" if was is None else "after")
                continue
            old_one = {"scene": was, "name": cell["name"], "group": cell["group"]}
            new_one = {"scene": len(old) + now, "name": cell.get("after", cell["name"]), "group": cell["group"]}
            # One camera for all pictures of a row, far enough away for both versions
            frame = [new_one] if cell.get("fit") == "after" else [old_one, new_one]
            items.append({**old_one, "frame": frame, "view": cell["view"], "label": "BEFORE  " + cell["name"]})
            if position == 0 and reference:
                items.append({"image": os.path.abspath(reference), "label": "REFERENCE"})
            else:
                items.append({**old_one, "frame": frame, "view": [cell["view"][0] + 90, cell["view"][1]], "label": "BEFORE, other side"})
            after = {**new_one, "frame": frame}
            items.append({**after, "view": cell["view"], "label": "AFTER"})
            items.append({**after, "view": [cell["view"][0] + 90, cell["view"][1]], "label": "AFTER, other side"})
        shots["review_" + model["id"]] = sheet(4, len(items) // 4, scenes, items)
    json.dump(shots, open(out, "w"))
    print(len(shots), "sheets")


def wishes(out, paths):
    books, list_ = load(paths), []
    for model in MODELS:
        for cell in model["cells"]:
            index = find(books, cell["name"], cell["group"])
            if index is not None:
                was = books[index][1][(cell["name"], cell["group"])]
                list_.append({"name": cell.get("after", cell["name"]), "group": cell["group"], "at": was["at"]})
    json.dump(list_, open(out, "w"))


def prompts(out):
    with open(out, "w") as file:
        file.write("# Briefs for the reference pictures\n\nOne picture per flagged model. Attach the matching picture of the old model "
                   "(`docs/images/review/before_<id>.jpg`) and paste the brief.\n")
        for model in MODELS:
            file.write(f"\n## {model['id']}: {model['title']}\n\n{brief(model)}\n")


def draw(pictures, out):
    os.makedirs(out, exist_ok=True)
    name, quality = option("--model", "gpt-image-1"), option("--quality", "medium")
    for model in chosen():
        target = os.path.join(out, f"reference_{model['id']}.png")
        if os.path.exists(target):
            continue
        source = next(p for p in (os.path.join(pictures, f"before_{model['id']}.{e}") for e in ("png", "jpg")) if os.path.exists(p))
        boundary = uuid.uuid4().hex
        body = b""
        for key, value in (("model", name), ("prompt", brief(model)), ("size", "1024x1024"), ("quality", quality), ("n", "1")):
            body += f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n'.encode()
        kind = "image/png" if source.endswith("png") else "image/jpeg"
        body += f'--{boundary}\r\nContent-Disposition: form-data; name="image"; filename="blockout.{source[-3:]}"\r\nContent-Type: {kind}\r\n\r\n'.encode()
        body += open(source, "rb").read() + f"\r\n--{boundary}--\r\n".encode()
        request = urllib.request.Request(
            "https://api.openai.com/v1/images/edits",
            data=body,
            headers={"Content-Type": "multipart/form-data; boundary=" + boundary, "Authorization": "Bearer placeholder"},
        )
        try:
            answer = json.load(urllib.request.urlopen(request, timeout=300))
        except urllib.error.HTTPError as error:
            sys.exit(f"{model['id']}: HTTP {error.code} {error.read()[:400].decode(errors='replace')}")
        with open(target, "wb") as file:
            file.write(base64.b64decode(answer["data"][0]["b64_json"]))
        print("drawn", model["id"], answer.get("usage", ""))


if __name__ == "__main__":
    command, rest = (sys.argv[1] if len(sys.argv) > 1 else ""), [a for a in sys.argv[2:] if not a.startswith("--")]
    if command == "before":
        before(rest[0], rest[1:])
    elif command == "compare":
        compare(rest[0], rest[1])
    elif command == "wishes":
        wishes(rest[0], rest[1:])
    elif command == "prompts":
        prompts(rest[0])
    elif command == "draw":
        draw(rest[0], rest[1])
    else:
        sys.exit(__doc__)
