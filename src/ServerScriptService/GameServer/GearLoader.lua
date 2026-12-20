-- GearLoader (ModuleScript under GameServer)
-- Loads the real Roblox gear swords listed in Config.Gear (they're made by Roblox, so any game can
-- load them) and keeps just their 3D handle as a template in ReplicatedStorage.SwordModels,
-- with the gear's own grip stored as a "Grip" CFrameValue. Scripts and sounds are thrown away.
-- A gear that fails to load, or loads as the wrong item, is skipped (the classic sword is used).

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SwordConfig"))

local GearLoader = {}

local KEEP = { SpecialMesh = true, BlockMesh = true, CylinderMesh = true, SurfaceAppearance = true, Decal = true, Texture = true }

local function clean(handle)
	for _, d in ipairs(handle:GetDescendants()) do
		if not KEEP[d.ClassName] and not d:IsA("Attachment") then
			d:Destroy()
		end
	end
	for _, d in ipairs(handle:GetDescendants()) do
		if d:IsA("Attachment") then
			d:Destroy()
		end
	end
end

local function loadOne(folder, key, g)
	local ok, model = pcall(function()
		return InsertService:LoadAsset(g.Id)
	end)
	if not ok or not model then
		warn("[GearLoader] couldn't load " .. key .. " (" .. tostring(g.Id) .. "): " .. tostring(model))
		return
	end
	local tool = model:FindFirstChildWhichIsA("Tool", true)
	local handle = tool and tool:FindFirstChild("Handle")
	if not tool or not handle or not handle:IsA("BasePart") then
		warn("[GearLoader] " .. key .. " has no sword handle, skipping")
		model:Destroy()
		return
	end
	if not string.find(string.lower(tool.Name), g.Name, 1, true) then
		warn("[GearLoader] " .. key .. " loaded as '" .. tool.Name .. "', not a match, skipping")
		model:Destroy()
		return
	end
	local tpl = handle:Clone()
	clean(tpl)
	tpl.Name = key
	tpl.Anchored = false
	tpl.CanCollide = false
	tpl.Massless = true
	tpl.CFrame = CFrame.new()
	if tpl.Transparency > 0.9 then
		tpl.Transparency = 0
	end
	local grip = Instance.new("CFrameValue")
	grip.Name = "Grip"
	grip.Value = tool.Grip
	grip.Parent = tpl
	tpl.Parent = folder
	model:Destroy()
end

-- loads everything in parallel; returns after all finish or `timeout` seconds
function GearLoader.load(timeout)
	local folder = ReplicatedStorage:FindFirstChild("SwordModels")
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "SwordModels"
	folder.Parent = ReplicatedStorage
	local pending = 0
	for key, g in pairs(Config.Gear) do
		pending += 1
		task.spawn(function()
			pcall(loadOne, folder, key, g)
			pending -= 1
		end)
	end
	local t = os.clock()
	while pending > 0 and os.clock() - t < (timeout or 12) do
		task.wait(0.1)
	end
	local loaded = #folder:GetChildren()
	print(string.format("[GearLoader] loaded %d of the real sword models", loaded))
	folder:SetAttribute("Ready", true)
end

return GearLoader
