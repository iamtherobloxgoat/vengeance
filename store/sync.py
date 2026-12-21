"""Creates the game passes and developer products listed in store/items.json on Roblox
(skipping any that already exist with the same name) and writes their IDs into
src/ReplicatedStorage/StoreIds.lua so the game can use them. Run by the publish workflow.

The API key needs these permissions for the experience:
  game-pass:read, game-pass:write, developer-product:read, developer-product:write
If it doesn't have them, this script prints how to fix it and the game publishes without them."""
import json, os, sys, time, urllib.request, urllib.error, uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY = os.environ.get("ROBLOX_API_KEY", "")
UNIVERSE = os.environ.get("UNIVERSE_ID", "")
API = "https://apis.roblox.com"
OUT = os.path.join(ROOT, "src", "ReplicatedStorage", "StoreIds.lua")


def call(method, path, fields=None, files=None):
    data, headers = None, {"x-api-key": KEY}
    if fields is not None:
        b = uuid.uuid4().hex
        parts = []
        for k, v in fields.items():
            parts.append(f'--{b}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
        for k, p in (files or {}).items():
            with open(p, "rb") as f:
                parts.append(f'--{b}\r\nContent-Disposition: form-data; name="{k}"; filename="{os.path.basename(p)}"\r\nContent-Type: image/png\r\n\r\n'.encode() + f.read() + b"\r\n")
        data = b"".join(parts) + f"--{b}--\r\n".encode()
        headers["Content-Type"] = f"multipart/form-data; boundary={b}"
    req = urllib.request.Request(API + path, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode(errors="replace")


def list_all(path, field):
    out, token, seen = [], "", set()
    for _ in range(30):
        q = "?pageSize=10" + (f"&pageToken={token}&cursor={token}" if token else "")
        code, body = call("GET", path + q)
        if code != 200:
            return None, code, body
        out += body.get(field) or []
        token = body.get("nextPageToken") or body.get("nextCursor") or body.get("nextPageCursor") or ""
        if not token or token in seen:
            break
        seen.add(token)
    return out, 200, None


def main():
    items = json.load(open(os.path.join(ROOT, "store", "items.json")))
    ids = {}
    if not KEY or not UNIVERSE:
        print("No API key, skipping store setup")
    else:
        u = f"/game-passes/v1/universes/{UNIVERSE}/game-passes"
        existing, code, err = list_all(u + "/creator", "gamePasses")
        if existing is None:
            print(f"::warning::Couldn't read game passes (HTTP {code}): {err}")
            print("::warning::Edit your Roblox API key and add the 'Game Passes' and 'Developer Products' permissions (read + write) for Vengeance.")
        else:
            byname = {p["name"]: p["gamePassId"] for p in existing}
            for p in items["passes"]:
                if p["name"] not in byname:
                    icon = os.path.join(ROOT, "store", "icons", p["key"] + ".png")
                    code, body = call("POST", u, {"name": p["name"], "description": p["description"], "price": p["price"], "isForSale": "true"},
                                      {"imageFile": icon} if os.path.exists(icon) else None)
                    if code == 200:
                        byname[p["name"]] = body["gamePassId"]
                        print("Created pass", p["name"], body["gamePassId"])
                    else:
                        print(f"::warning::Couldn't create pass {p['name']} (HTTP {code}): {body}")
                    time.sleep(0.4)
                if p["name"] in byname:
                    ids[p["key"]] = byname[p["name"]]
        u = f"/developer-products/v2/universes/{UNIVERSE}/developer-products"
        existing, code, err = list_all(u + "/creator", "developerProducts")
        if existing is None:
            print(f"::warning::Couldn't read developer products (HTTP {code}): {err}")
        else:
            byname = {p["name"]: p["productId"] for p in existing}
            for p in items["products"]:
                if p["name"] not in byname:
                    icon = os.path.join(ROOT, "store", "icons", p["key"] + ".png")
                    code, body = call("POST", u, {"name": p["name"], "description": p["description"], "price": p["price"], "isForSale": "true"},
                                      {"imageFile": icon} if os.path.exists(icon) else None)
                    if code == 200:
                        byname[p["name"]] = body["productId"]
                        print("Created product", p["name"], body["productId"])
                    else:
                        print(f"::warning::Couldn't create product {p['name']} (HTTP {code}): {body}")
                    time.sleep(0.4)
                if p["name"] in byname:
                    ids[p["key"]] = byname[p["name"]]
    lines = ["-- Written by store/sync.py during publishing. Don't edit by hand.", "return {"]
    for k in sorted(ids):
        lines.append(f'\t["{k}"] = {int(ids[k])},')
    lines.append("}")
    open(OUT, "w").write("\n".join(lines) + "\n")
    print(f"Store IDs: {len(ids)} of {len(items['passes']) + len(items['products'])}")


if __name__ == "__main__":
    main()
