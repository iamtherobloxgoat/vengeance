"""Uploads the 3D sword models (store/swords/*.glb) to Roblox as Models owned by your account,
only the ones that are new or changed since last time, and writes their asset IDs into
src/ReplicatedStorage/SwordMeshIds.lua so the game can load them. Run by the publish workflow.

The API key needs the "assets" permission (asset:read + asset:write) for your account.
If it doesn't have it, the game still publishes and uses the built-in sword shape."""
import hashlib, json, os, sys, time, urllib.request, urllib.error, uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY = os.environ.get("ROBLOX_API_KEY", "")
OWNER = os.environ.get("ROBLOX_OWNER", "abitenvy")
SWORDS = os.path.join(ROOT, "store", "swords")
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


def upload(path, sid, uid):
    request = {
        "assetType": "Model",
        "displayName": "Vengeance " + sid.replace("_", " "),
        "description": "Sword model for Vengeance",
        "creationContext": {"creator": {"userId": uid}},
    }
    b = uuid.uuid4().hex
    with open(path, "rb") as f:
        blob = f.read()
    data = (
        f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(request)}\r\n'.encode()
        + f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{sid}.glb"\r\nContent-Type: model/gltf-binary\r\n\r\n'.encode()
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
    lines = ["-- Written by store/upload_swords.py: the Roblox asset ID of each uploaded sword model.",
             "-- The game loads these with InsertService and lines them up using SwordMeshInfo.", "return {"]
    for sid in sorted(state):
        if state[sid].get("assetId"):
            lines.append(f'\t["{sid}"] = {state[sid]["assetId"]},')
    lines.append("}")
    with open(OUT, "w") as f:
        f.write("\n".join(lines) + "\n")


def main():
    state = json.load(open(STATE)) if os.path.exists(STATE) else {}
    files = sorted(fn for fn in os.listdir(SWORDS) if fn.endswith(".glb"))
    todo = []
    for fn in files:
        sid = fn[:-4]
        h = hashlib.sha256(open(os.path.join(SWORDS, fn), "rb").read()).hexdigest()
        if state.get(sid, {}).get("hash") != h or not state.get(sid, {}).get("assetId"):
            todo.append((sid, h))
    print(f"{len(files)} sword models, {len(todo)} to upload")
    if todo and not KEY:
        print("::warning::No API key, skipping sword uploads")
        todo = []
    uid = user_id(OWNER) if todo else None
    if todo and not uid:
        print(f"::warning::Couldn't look up the Roblox account '{OWNER}', skipping sword uploads")
        todo = []
    failed = 0
    for sid, h in todo:
        aid, err = upload(os.path.join(SWORDS, sid + ".glb"), sid, uid)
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
    print(f"Done: {sum(1 for s in state.values() if s.get('assetId'))} swords have models, {failed} failed")


if __name__ == "__main__":
    main()
