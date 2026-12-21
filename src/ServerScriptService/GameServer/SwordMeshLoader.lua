-- SwordMeshLoader (ModuleScript under GameServer)
-- Loads the uploaded 3D sword models (ids in SwordMeshIds) when the server starts, lines each
-- part up with the hand using SwordMeshInfo (where every part should sit), and keeps them in
-- ReplicatedStorage.SwordMeshes/<SwordId> so SwordModel can clone them on the server and clients.
-- Any sword that fails to load just uses the built-in sword shape.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loader = {}
Loader.texPending = 0

local PART_NAMES = { "Blade", "Edge", "Guard", "Grip", "Wrap", "Pommel", "Gem" }

-- the 24 ways to turn a box onto its sides (rotations made of 90 degree steps)
local ROTATIONS = {}
do
	local axes = { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis }
	for _, x in ipairs(axes) do
		for _, y in ipairs(axes) do
			if math.abs(x:Dot(y)) < 0.5 then
				table.insert(ROTATIONS, CFrame.fromMatrix(Vector3.zero, x, y))
			end
		end
	end
end

local function canonical(name)
	local n = string.lower(name):gsub("[^%a]", "")
	for _, p in ipairs(PART_NAMES) do
		if n == string.lower(p) then
			return p
		end
	end
	for _, p in ipairs(PART_NAMES) do
		if string.find(n, string.lower(p), 1, true) then
			return p
		end
	end
	return nil
end

local function absV(v)
	return Vector3.new(math.abs(v.X), math.abs(v.Y), math.abs(v.Z))
end

-- size of a part's box measured along the world axes
local function worldExtent(part)
	local cf, s = part.CFrame, part.Size
	return absV(cf.XVector) * s.X + absV(cf.YVector) * s.Y + absV(cf.ZVector) * s.Z
end

-- Finds the turn M, scale k and shift t that best map the authored layout onto the imported parts
-- (imported = t + k * M * authored), then moves every part into sword space.
local function align(found, info)
	local names = {}
	for name in pairs(found) do
		if info[name] then
			table.insert(names, name)
		end
	end
	if #names == 0 then
		return nil
	end
	local best, bestErr = nil, math.huge
	for _, M in ipairs(ROTATIONS) do
		-- scale from the part sizes
		local num, den = 0, 0
		for _, n in ipairs(names) do
			local a = absV(M * info[n].s)
			local b = worldExtent(found[n])
			num += a:Dot(b)
			den += a:Dot(a)
		end
		local k = if den > 0 then num / den else 1
		if k > 0 then
			local t = Vector3.zero
			for _, n in ipairs(names) do
				t += found[n].Position - (M * info[n].c) * k
			end
			t /= #names
			local err = 0
			for _, n in ipairs(names) do
				err += ((M * info[n].c) * k + t - found[n].Position).Magnitude ^ 2
				err += (absV(M * info[n].s) * k - worldExtent(found[n])).Magnitude ^ 2
			end
			-- on a tie, prefer the turn closest to no turn at all
			local twist = 3 - (M.XVector.X + M.YVector.Y + M.ZVector.Z)
			err = err / (k * k) + twist * 1e-6
			if err < bestErr then
				best, bestErr = { M = M, k = k, t = t }, err
			end
		end
	end
	if not best then
		return nil
	end
	local Minv = best.M:Inverse()
	local model = Instance.new("Model")
	for _, n in ipairs(names) do
		local p = found[n]
		local pos = Minv * ((p.Position - best.t) / best.k)
		local rot = Minv * p.CFrame.Rotation
		p.Size = p.Size / best.k
		p.CFrame = CFrame.new(pos) * rot
		p.Name = n
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.Parent = model
	end
	return model, bestErr
end

local function loadOne(sid, assetId, info, folder)
	local ok, root = pcall(function()
		return InsertService:LoadAsset(assetId)
	end)
	if not ok or not root then
		warn(("[SwordMeshes] %s (%d) didn't load: %s"):format(sid, assetId, tostring(root)))
		return false
	end
	local found = {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			local n = canonical(d.Name)
			if n and not found[n] then
				found[n] = d
			end
		end
	end
	local model = align(found, info)
	root:Destroy()
	if not model then
		warn(("[SwordMeshes] %s: no named parts found in the model"):format(sid))
		return false
	end
	model.Name = sid
	model.Parent = folder
	return true
end

-- Effect textures: each uploaded Decal holds an image; the image ID is what particles need.
-- Runs in the background and fills ReplicatedStorage.FxTextures (attributes name -> image).
function Loader.loadTextures()
	local folder = ReplicatedStorage:FindFirstChild("FxTextures")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "FxTextures"
		folder.Parent = ReplicatedStorage
	end
	local ok, ids = pcall(require, ReplicatedStorage:WaitForChild("FxTextureIds", 5))
	if not ok or type(ids) ~= "table" then
		return
	end
	for name, decalId in pairs(ids) do
		Loader.texPending += 1
		task.spawn(function()
			local okLoad, root = pcall(function()
				return InsertService:LoadAsset(decalId)
			end)
			if okLoad and root then
				local decal = root:FindFirstChildWhichIsA("Decal", true)
				local id = decal and string.match(decal.Texture, "%d+$")
				if id then
					folder:SetAttribute(name, "rbxassetid://" .. id)
				end
				root:Destroy()
			end
			Loader.texPending -= 1
		end)
	end
end

-- Loads every model (in parallel) and waits up to `timeout` seconds. Safe to call once.
function Loader.load(timeout)
	local folder = ReplicatedStorage:FindFirstChild("SwordMeshes")
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "SwordMeshes"
	folder.Parent = ReplicatedStorage

	local okIds, ids = pcall(require, ReplicatedStorage:WaitForChild("SwordMeshIds", 5))
	local okInfo, info = pcall(require, ReplicatedStorage:WaitForChild("SwordMeshInfo", 5))
	if not okIds or not okInfo or type(ids) ~= "table" or type(info) ~= "table" then
		ids, info = {}, {}
	end
	local pending, loaded = 0, 0
	for sid, assetId in pairs(ids) do
		if info[sid] then
			pending += 1
			task.spawn(function()
				if loadOne(sid, assetId, info[sid], folder) then
					loaded += 1
				end
				pending -= 1
			end)
		end
	end
	local t0 = os.clock()
	while (pending > 0 or Loader.texPending > 0) and os.clock() - t0 < (timeout or 20) do
		task.wait(0.1)
	end
	folder:SetAttribute("Ready", true)
	print(("[SwordMeshes] loaded %d sword models"):format(loaded))
	return loaded
end

return Loader
