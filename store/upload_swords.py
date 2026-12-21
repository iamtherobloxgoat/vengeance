"""Uploads the 3D sword models (store/swords/*.glb) as Models and the effect textures
(store/fx/*.png) as Decals to Roblox, owned by your account. Only new or changed files are
uploaded. The IDs go into src/ReplicatedStorage/SwordMeshIds.lua and FxTextureIds.lua so the
game can load them. Run by the publish workflow.

The API key needs the "assets" permission (asset:read + asset:write) for your account.
If it doesn't have it, the game still publishes and uses the built-in sword shape."""
import hashlib, json, os, sys, time, urllib.request, urllib.error, uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY = os.environ.get("ROBLOX_API_KEY", "")
OWNER = os.environ.get("ROBLOX_OWNER", "abitenvy")
SWORDS = os.path.join(ROOT, "store", "swords")
FX = os.path.join(ROOT, "store", "fx")
FX_OUT = os.path.join(ROOT, "src", "ReplicatedStorage", "FxTextureIds.lua")
STATE = os.path.join(ROOT, "store", "sword_assets.json")
OUT = os.path.join(ROOT, "src", "ReplicatedStorage", "SwordMeshIds.lua")


def http(method, url, data=None, headers=None, timeout=60):
    req = urllib.request.Request(url, data=data, method=method, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode(errors="replace")
    except Exception as e:  # network hiccup
        return 0, str(e)


def user_id(name):
    body = json.dumps({"usernames": [name], "excludeBannedUsers": True}).encode()
    code, res = http("POST", "https://users.roblox.com/v1/usernames/users", body, {"Content-Type": "application/json"})
    if code == 200 and res.get("data"):
        return str(res["data"][0]["id"])
    return None


def upload(path, sid, uid, kind="Model"):
    for attempt in range(3):
        aid, err = _upload(path, sid, uid, kind)
        if aid or not err or not any(c in err for c in ("HTTP 5", "HTTP 0", "HTTP 429")):
            return aid, err
        time.sleep(4 * (attempt + 1))
    return aid, err


def _upload(path, sid, uid, kind):
    name = sid.split("/")[-1]
    request = {
        "assetType": kind,
        "displayName": ("Vengeance " + name.replace("_", " ")) if kind == "Model" else ("Vengeance fx " + name),
        "description": "Sword model for Vengeance" if kind == "Model" else "Effect texture for Vengeance",
        "creationContext": {"creator": {"userId": uid}},
    }
    ctype, fname = ("model/gltf-binary", name + ".glb") if kind == "Model" else ("image/png", name + ".png")
    b = uuid.uuid4().hex
    with open(path, "rb") as f:
        blob = f.read()
    data = (
        f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(request)}\r\n'.encode()
        + f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{fname}"\r\nContent-Type: {ctype}\r\n\r\n'.encode()
        + blob
        + f"\r\n--{b}--\r\n".encode()
    )
    code, res = http("POST", "https://apis.roblox.com/assets/v1/assets", data,
                     {"x-api-key": KEY, "Content-Type": f"multipart/form-data; boundary={b}"}, timeout=120)
    if code != 200:
        return None, f"HTTP {code}: {res}"
    op = res.get("path") or ("operations/" + str(res.get("operationId", "")))
    for _ in range(40):
        if res.get("done"):
            break
        time.sleep(2)
        code, res = http("GET", "https://apis.roblox.com/assets/v1/" + op, None, {"x-api-key": KEY})
        if code != 200:
            return None, f"poll HTTP {code}: {res}"
    if not res.get("done"):
        return None, "still processing after 80s"
    if res.get("error"):
        return None, str(res["error"])
    aid = (res.get("response") or {}).get("assetId")
    return (str(aid) if aid else None), (None if aid else f"no asset id in {res}")


def write_lua(state):
    for out, fx, head in ((OUT, False, ["-- Written by store/upload_swords.py: the Roblox asset ID of each uploaded sword model.",
                                        "-- The game loads these with InsertService and lines them up using SwordMeshInfo."]),
                          (FX_OUT, True, ["-- Written by store/upload_swords.py: the Decal ID of each effect texture (store/fx).",
                                          "-- The server turns these into image IDs at start-up (SwordMeshLoader)."])):
        lines = head + ["return {"]
        for sid in sorted(state):
            if sid.startswith("fx/") == fx and state[sid].get("assetId"):
                lines.append(f'\t["{sid[3:] if fx else sid}"] = {state[sid]["assetId"]},')
        lines.append("}")
        with open(out, "w") as f:
            f.write("\n".join(lines) + "\n")


def main():
    state = json.load(open(STATE)) if os.path.exists(STATE) else {}
    files = [(fn[:-4], os.path.join(SWORDS, fn), "Model") for fn in sorted(os.listdir(SWORDS)) if fn.endswith(".glb")]
    if os.path.isdir(FX):
        files += [("fx/" + fn[:-4], os.path.join(FX, fn), "Decal") for fn in sorted(os.listdir(FX)) if fn.endswith(".png")]
    todo = []
    for sid, path, kind in files:
        h = hashlib.sha256(open(path, "rb").read()).hexdigest()
        if state.get(sid, {}).get("hash") != h or not state.get(sid, {}).get("assetId"):
            todo.append((sid, h, path, kind))
    print(f"{len(files)} models and textures, {len(todo)} to upload")
    if todo and not KEY:
        print("::warning::No API key, skipping sword uploads")
        todo = []
    uid = user_id(OWNER) if todo else None
    if todo and not uid:
        print(f"::warning::Couldn't look up the Roblox account '{OWNER}', skipping sword uploads")
        todo = []
    failed = 0
    for sid, h, path, kind in todo:
        aid, err = upload(path, sid, uid, kind)
        if aid:
            state[sid] = {"hash": h, "assetId": aid}
            print(f"Uploaded {sid} -> {aid}")
        else:
            failed += 1
            print(f"::warning::Couldn't upload {sid}: {err}")
            if "403" in str(err) or "401" in str(err):
                print("::warning::Edit your Roblox API key and add the 'assets' permission (read + write) for your account.")
                break
        time.sleep(1.2)
    with open(STATE, "w") as f:
        json.dump(state, f, indent=1, sort_keys=True)
    write_lua(state)
    print(f"Done: {sum(1 for k, s in state.items() if s.get('assetId') and not k.startswith('fx/'))} swords have models, "
          f"{sum(1 for k, s in state.items() if s.get('assetId') and k.startswith('fx/'))} textures, {failed} failed")


if __name__ == "__main__":
    main()
