-- ====================================================================
-- 1. DỊCH VỤ HỆ THỐNG ROBLOX (ROBLOX SERVICES)
-- ====================================================================
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local CoreGui = game:GetService("CoreGui")
local Stats = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Lighting = game:GetService("Lighting")

local ParentGui = (gethui and gethui()) or CoreGui

-- ====================================================================
-- 2. KIỂM TRA MAP & SEA CHECK
-- ====================================================================
local MAP_SEAS = {
    [2753915549] = 1,      -- Sea 1
    [85211729168715] = 1,  -- Sea 1 Sub-place
    [79091703265657] = 2,  -- Sea 2
    [100117331123089] = 3   -- Sea 3
}

local currentSea = MAP_SEAS[game.PlaceId]
if not currentSea then
    Players.LocalPlayer:Kick("PlaceId không hợp lệ!")
    return
end

-- ====================================================================
-- 3. QUẢN LÝ NHÂN VẬT & MÁY CHỦ (CHARACTER MANAGER SYSTEM)
-- ====================================================================
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = Workspace.CurrentCamera
local CharacterManager = {}

function CharacterManager.Get()
    local char = LocalPlayer.Character
    if not char or not char:IsDescendantOf(Workspace) then return nil, nil, nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if root and hum and hum.Health > 0 and root:IsDescendantOf(Workspace) then
        return char, root, hum
    end
    return nil, nil, nil
end

-- ====================================================================
-- 4. REMOTES & NET MODULE
-- ====================================================================
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
local CommF = Remotes and Remotes:WaitForChild("CommF_", 10)
local CommE = Remotes and Remotes:WaitForChild("CommE", 10)

local EnemiesFolder = Workspace:WaitForChild("Enemies", 10)
local NPCsFolder = Workspace:WaitForChild("NPCs", 10)

local ModulesFolder = ReplicatedStorage:WaitForChild("Modules", 10)
local NetFolder = ModulesFolder and ModulesFolder:WaitForChild("Net", 10)

local RegisterAttack = NetFolder and NetFolder:WaitForChild("RE/RegisterAttack", 10)
local RegisterHit = NetFolder and NetFolder:WaitForChild("RE/RegisterHit", 10)

local function GetNetRemotes()
    return (RegisterAttack ~= nil) and (RegisterHit ~= nil)
end

-- ====================================================================
-- 5. KHỞI TẠO FRAMEWORK FLUENT UI & TABS
-- ====================================================================
local function SafeLoad(url, name)
    local ok, src = pcall(function()
        return game:HttpGet(url)
    end)
    if not ok or type(src) ~= "string" or #src == 0 then
        warn("[Fat Cat Hub] Không tải được " .. name)
        return nil
    end
    local fn, loadErr = loadstring(src)
    if not fn then
        warn("[Fat Cat Hub] Lỗi biên dịch " .. name .. ":", loadErr)
        return nil
    end
    local runOk, mod = pcall(fn)
    if not runOk then
        warn("[Fat Cat Hub] Lỗi thực thi " .. name .. ":", mod)
        return nil
    end
    return mod
end

local Fluent = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/main.lua", "FluentUI")
local SaveManager = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/Addons/SaveManager.lua", "SaveManager")
local InterfaceManager = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/Addons/InterfaceManager.lua", "InterfaceManager")

if not Fluent or type(Fluent.CreateWindow) ~= "function" then
    warn("[Fat Cat Hub] FluentUI không khả dụng, dừng khởi tạo.")
    return
end

local GameName = "Unknown Game"

pcall(function()
    GameName = MarketplaceService:GetProductInfo(game.PlaceId).Name
end)

local Window = Fluent:CreateWindow({
    Title = "Fat Cat Hub",
    SubTitle = GameName,
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 320),
    Acrylic = false,
    ToggleIcon = "rbxassetid://13717478897",
    ToggleIconSize = UDim2.fromOffset(40, 40),
})

local TabDefinitions = {
    {"Info", "Info", "user"},
    {"Shop", "Shop", "shopping-cart"},
    {"Farm", "Farm", "sword"},
    {"Event", "Event", "calendar"},
    {"StackFarming", "Stack Farming", "layers"},
    {"QuestItem", "Quest & Item", "scroll"},
    {"ServerHopFarm", "Hop Server & Farm", "server"},
    {"ESPStats", "ESP & Stats", "eye"},
    {"FruitRaid", "Fruits & Raid", "apple"},
    {"TeleportPvP", "Teleport & PvP", "map-pin"},
    {"UpgradeRace", "Upgrade Race", "git-fork"},
    {"DracoPrehistoric", "Draco & Prehistoric", "bone"},
    {"SeaEvent", "Sea Events", "waves"},
    {"SettingsUI", "Settings & UI", "settings"},
    {"DiscordWebhook", "Discord Webhook", "bell"}
}

local Tabs = {}
for _, tabData in ipairs(TabDefinitions) do
    local okTab, tab = pcall(function()
        return Window:AddTab({ Title = tabData[2], Icon = tabData[3] })
    end)
    if okTab and tab then
        Tabs[tabData[1]] = tab
    else
        warn("[Fat Cat Hub] Lỗi tạo tab:", tabData[1])
    end
end

local DEFAULT_CONFIG = "BloxFruit_" .. LocalPlayer.Name
local autoSaveActive = true

-- ====================================================================
-- 6. CHỖ CODE CÁC HÀM CHẠY LÀM VIỆC CHÍNH
-- ====================================================================
UserInputService.JumpRequest:Connect(function()
    if Fluent.Options and Fluent.Options.InfiniteJump and Fluent.Options.InfiniteJump.Value then
        local _, _, hum = CharacterManager.Get()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

LocalPlayer.Idled:Connect(function()
    if Fluent.Options and Fluent.Options.AntiAFK and Fluent.Options.AntiAFK.Value then
        pcall(function()
            VirtualUser:Button2Down(Vector2.new(0, 0), Camera.CFrame)
            task.wait(1)
            VirtualUser:Button2Up(Vector2.new(0, 0), Camera.CFrame)
        end)
    end
end)

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if Fluent.Options and Fluent.Options.AutoBuso and Fluent.Options.AutoBuso.Value then
                local char, root, hum = CharacterManager.Get()
                if char and hum and hum.Health > 0 then
                    if not char:FindFirstChild("HasBuso") and CommF then
                        CommF:InvokeServer("Buso")
                    end
                end
            end
        end)
    end
end)

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if Fluent.Options and Fluent.Options.AutoKen and Fluent.Options.AutoKen.Value then
                local char, root, hum = CharacterManager.Get()
                if char and hum and hum.Health > 0 then
                    local isKenActive = LocalPlayer:GetAttribute("KenActive")
                    if not isKenActive and CommE then
                        CommE:FireServer("Ken", true)
                    end
                end
            end
        end)
    end
end)

RunService.Stepped:Connect(function()
    pcall(function()
        if Fluent.Options and Fluent.Options.Noclip and Fluent.Options.Noclip.Value then
            local char = LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                    end
                end
            end
        end
    end)
end)

-- ====================================================================
-- HỆ THỐNG DESTROY LAVA (CHUẨN ĐÃ TEST - ĐẨY SÂU & KHÔI PHỤC 100%)
-- ====================================================================
local DestroyLava = {
    Enabled = false,
    SavedParts = {},
    GhostFolder = nil,
    Connection = nil
}

local EXCLUDE_WORDS = {"rock", "stone", "wall", "ground", "side", "terrain", "boss", "fix", "cliff"}

local function IsExcludedLava(fullName)
    for _, word in ipairs(EXCLUDE_WORDS) do
        if fullName:find(word) then
            return true
        end
    end
    return false
end

local function CreateLavaGhost(v, originalCFrame, originalTransparency)
    if originalTransparency >= 0.9 then return nil end

    if not DestroyLava.GhostFolder or not DestroyLava.GhostFolder.Parent then
        local folder = Instance.new("Folder")
        folder.Name = "__FatCatLavaGhosts"
        folder.Parent = Workspace
        DestroyLava.GhostFolder = folder
    end

    local oldArch = v.Archivable
    v.Archivable = true
    local ghost = v:Clone()
    v.Archivable = oldArch
    if not ghost then return nil end

    for _, child in ipairs(ghost:GetDescendants()) do
        if child:IsA("TouchTransmitter") or child:IsA("LuaSourceContainer") or child:IsA("JointInstance") or child:IsA("WeldConstraint") then
            child:Destroy()
        end
    end

    ghost.Name = "LavaGhost"
    ghost.Anchored = true
    ghost.CanCollide = v.CanCollide
    ghost.CanTouch = false
    ghost.CanQuery = false
    ghost.Transparency = math.max(originalTransparency, 0.5)
    ghost.CFrame = originalCFrame
    ghost.Parent = DestroyLava.GhostFolder
    return ghost
end

function DestroyLava.ProcessPart(v)
    if not DestroyLava.Enabled or not v or not v:IsA("BasePart") then return false end
    if DestroyLava.SavedParts[v] then return false end
    if DestroyLava.GhostFolder and v:IsDescendantOf(DestroyLava.GhostFolder) then return false end

    local name = string.lower(v.Name)
    local parent = v.Parent
    local parentName = parent and string.lower(parent.Name) or ""
    local fullName = string.lower(v:GetFullName())

    local hasTouch = v:FindFirstChildOfClass("TouchTransmitter") ~= nil
    local isDirectLava = name:find("lava") or parentName:find("lavaparts") or (v.Material == Enum.Material.CrackedLava)
    local isEventOrNamedLava = hasTouch and (
        name:find("magma")
        or parentName:find("lava")
        or parentName:find("magma")
        or fullName:find("volcano")
        or fullName:find("prehistoric")
    )

    if isDirectLava or isEventOrNamedLava then
        if not IsExcludedLava(fullName) then
            local data = {
                CFrame = v.CFrame,
                Size = v.Size,
                Transparency = v.Transparency,
                CanTouch = v.CanTouch,
                CanQuery = v.CanQuery,
                Anchored = v.Anchored
            }
            DestroyLava.SavedParts[v] = data

            pcall(function()
                if v.Anchored then
                    CreateLavaGhost(v, data.CFrame, data.Transparency)
                    v.CanQuery = false
                    v.Transparency = 1
                    v.Size = Vector3.new(0.05, 0.05, 0.05)

                    local safeMinY = Workspace.FallenPartsDestroyHeight + 50
                    local offsetY = math.min(0, math.max(-400, safeMinY - data.CFrame.Position.Y))
                    v.CFrame = data.CFrame + Vector3.new(0, offsetY, 0)
                else
                    v.CanTouch = false
                    v.CanQuery = false
                    v.Transparency = 0.5
                end
            end)
            return true
        end
    end
    return false
end

function DestroyLava.SetEnabled(state)
    DestroyLava.Enabled = state

    if state then
        task.spawn(function()
            for _, v in ipairs(Workspace:GetDescendants()) do
                if not DestroyLava.Enabled then break end
                DestroyLava.ProcessPart(v)
            end
        end)

        if not DestroyLava.Connection then
            DestroyLava.Connection = Workspace.DescendantAdded:Connect(function(v)
                if not DestroyLava.Enabled then return end
                if DestroyLava.GhostFolder and v:IsDescendantOf(DestroyLava.GhostFolder) then return end

                if v:IsA("BasePart") then
                    task.delay(0.1, function()
                        DestroyLava.ProcessPart(v)
                    end)
                elseif v:IsA("TouchTransmitter") and v.Parent then
                    task.delay(0.05, function()
                        DestroyLava.ProcessPart(v.Parent)
                    end)
                end
            end)
        end
    else
        if DestroyLava.Connection then
            DestroyLava.Connection:Disconnect()
            DestroyLava.Connection = nil
        end

        if DestroyLava.GhostFolder then
            DestroyLava.GhostFolder:Destroy()
            DestroyLava.GhostFolder = nil
        end

        for part, data in pairs(DestroyLava.SavedParts) do
            if part and part.Parent then
                pcall(function()
                    part.Size = data.Size
                    part.CFrame = data.CFrame
                    part.Transparency = data.Transparency
                    part.CanQuery = data.CanQuery
                    if not data.Anchored then
                        part.CanTouch = data.CanTouch
                    end
                end)
            end
        end
        table.clear(DestroyLava.SavedParts)
    end
end

-- ====================================================================
-- HỆ THỐNG WALK ON WATER (SÀN RIÊNG BÁM CHÂN - KHÔNG BỊ GAME RESET)
-- ====================================================================
local WalkOnWater = {
    Enabled = false,
    FloorPart = nil,
    StepConn = nil
}

local function GetSeaSurfaceY()
    local map = Workspace:FindFirstChild("Map")
    local plane = map and map:FindFirstChild("WaterBase-Plane")
    if plane and plane:IsA("BasePart") then
        local planeTopY = plane.Position.Y + (plane.Size.Y * 0.5)
        return planeTopY + 18.5
    end
    return -1.5
end

local function CreateWaterFloorPart()
    if WalkOnWater.FloorPart and WalkOnWater.FloorPart.Parent then
        return WalkOnWater.FloorPart
    end

    local part = Instance.new("Part")
    part.Name = "__FatCatWaterFloor"
    part.Size = Vector3.new(28, 10, 28)
    part.Anchored = true
    part.CanCollide = true
    part.CanTouch = false
    part.CanQuery = false
    part.Transparency = 1
    part.Parent = Workspace
    WalkOnWater.FloorPart = part
    return part
end

function WalkOnWater.SetEnabled(state)
    WalkOnWater.Enabled = state

    if state then
        local floor = CreateWaterFloorPart()
        local seaY = GetSeaSurfaceY()

        local _, root, hum = CharacterManager.Get()
        if root and hum and not hum.Sit then
            if root.Position.Y < seaY + 2 and root.Position.Y > seaY - 15 then
                floor.CFrame = CFrame.new(root.Position.X, seaY - 5, root.Position.Z)
                root.CFrame = root.CFrame + Vector3.new(0, (seaY + 3.5) - root.Position.Y, 0)
                hum:ChangeState(Enum.HumanoidStateType.Running)
            end
        end

        if not WalkOnWater.StepConn then
            WalkOnWater.StepConn = RunService.Stepped:Connect(function()
                if not WalkOnWater.Enabled then return end

                local _, r, h = CharacterManager.Get()
                if not r or not h then
                    if WalkOnWater.FloorPart then
                        WalkOnWater.FloorPart.CanCollide = false
                    end
                    return
                end

                local f = CreateWaterFloorPart()
                local currentSeaY = GetSeaSurfaceY()

                if h.Sit or r.Position.Y < (currentSeaY - 15) then
                    f.CanCollide = false
                else
                    f.CanCollide = true
                    f.CFrame = CFrame.new(r.Position.X, currentSeaY - 5, r.Position.Z)
                end
            end)
        end
    else
        if WalkOnWater.StepConn then
            WalkOnWater.StepConn:Disconnect()
            WalkOnWater.StepConn = nil
        end

        if WalkOnWater.FloorPart then
            WalkOnWater.FloorPart:Destroy()
            WalkOnWater.FloorPart = nil
        end
    end
end

-- ====================================================================
-- 7. GIAO DIỆN HIỆN TRÊN MÀN HÌNH VÀ CÁC HÀM LÀM VIỆC PHỤ
-- ====================================================================
local ConfigSection = nil
local SettingsSection = nil
local SettingsUISection = nil

local function BuildUI()
    if Tabs.SettingsUI then
        ConfigSection = Tabs.SettingsUI:AddSection("Config")
        Tabs.SettingsUI:AddButton({
            Title = "Reset Config",
            Description = "Xóa tệp cấu hình đã lưu",
            Callback = function()
                autoSaveActive = false
                pcall(function()
                    local filePath = "FatCatHub/settings/" .. DEFAULT_CONFIG .. ".json"
                    if isfile and isfile(filePath) then
                        delfile(filePath)
                    end
                end)
                Fluent:Notify({
                    Title = "Fat Cat Hub",
                    Content = "Config deleted!",
                    Duration = 5
                })
            end
        })

        SettingsSection = Tabs.SettingsUI:AddSection("Settings")
        Tabs.SettingsUI:AddToggle("DestroyLava", {
            Title = "Destroy Lava",
            Description = "Vô hiệu hóa toàn bộ dung nham",
            Default = false,
            Callback = function(v)
                DestroyLava.SetEnabled(v)
            end
        })

        Tabs.SettingsUI:AddToggle("WalkOnWater", {
            Title = "Walk On Water",
            Description = "Đi trên mặt nước",
            Default = false,
            Callback = function(v)
                WalkOnWater.SetEnabled(v)
            end
        })

        Tabs.SettingsUI:AddToggle("InfiniteJump", {
            Title = "Infinite Jump",
            Description = "Nhảy vô hạn",
            Default = false
        })

        Tabs.SettingsUI:AddToggle("Noclip", {
            Title = "No Clip",
            Description = "Đi xuyên vật cản",
            Default = false
        })

        Tabs.SettingsUI:AddToggle("AutoBuso", {
            Title = "Auto Turn On Buso",
            Description = "Tự động bật Haki Vũ Trang",
            Default = true
        })

        Tabs.SettingsUI:AddToggle("AutoKen", {
            Title = "Auto Turn On Ken",
            Description = "Tự động bật Haki Quan Sát",
            Default = true
        })

        Tabs.SettingsUI:AddToggle("AntiAFK", {
            Title = "Anti AFK",
            Description = "Chống văng game khi treo máy",
            Default = true
        })

        -- Phần Settings UI: chứa Interface
        SettingsUISection = Tabs.SettingsUI:AddSection("Settings UI")
    end
end

local function SetupConfigManager()
    if not SaveManager or not InterfaceManager or not Tabs.SettingsUI then
        return
    end

    pcall(function()
        SaveManager:SetLibrary(Fluent)
        InterfaceManager:SetLibrary(Fluent)
        SaveManager:SetFolder("FatCatHub")
        InterfaceManager:SetFolder("FatCatHub")
        SaveManager:IgnoreThemeSettings()
        SaveManager:SetIgnoreIndexes({})
    end)

    local ok, err = pcall(function()
        InterfaceManager:BuildInterfaceSection(Tabs.SettingsUI)
    end)
    if not ok then
        warn("[Fat Cat Hub] InterfaceManager lỗi:", err)
    end

    pcall(function()
        SaveManager:Load(DEFAULT_CONFIG)
    end)

    if Fluent.Options and Fluent.Options.DestroyLava and Fluent.Options.DestroyLava.Value and not DestroyLava.Enabled then
        DestroyLava.SetEnabled(true)
    end

    if Fluent.Options and Fluent.Options.WalkOnWater and Fluent.Options.WalkOnWater.Value and not WalkOnWater.Enabled then
        WalkOnWater.SetEnabled(true)
    end

    local saveThread = nil
    local function RequestAutoSave()
        if not autoSaveActive then return end
        if saveThread then task.cancel(saveThread) end

        saveThread = task.delay(0.5, function()
            pcall(function()
                SaveManager:Save(DEFAULT_CONFIG)
            end)
        end)
    end

    task.defer(function()
        for _, option in pairs(Fluent.Options or {}) do
            if type(option) == "table" and option.OnChanged then
                if type(option.OnChanged) == "function" then
                    option:OnChanged(RequestAutoSave)
                elseif type(option.OnChanged) == "table" and type(option.OnChanged.Connect) == "function" then
                    option.OnChanged:Connect(RequestAutoSave)
                end
            end
        end
    end)
end

BuildUI()
SetupConfigManager()

pcall(function()
    Window:SelectTab(1)
end)

Fluent:Notify({
    Title = "Fat Cat Hub",
    Content = "Fat Cat Hub v2.5 - Tải Hoàn Tất!",
    Duration = 5
})
