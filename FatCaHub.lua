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

local Window = Fluent:CreateWindow({
    Title = "Fat Cat Hub",
    SubTitle = "v2.5 Full Edition | Sea " .. tostring(currentSea),
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 320),
    Acrylic = true,
    ToggleIcon = "rbxassetid://13717478897",
    ToggleIconSize = UDim2.fromOffset(40, 40),
})

local TabDefinitions = {
    {"Info", "Info", "info"},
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
    {"DracoPrehistoric", "Draco & Prehistoric", "git-fork"},
    {"SeaEvent", "Sea Events", "waves"},
    {"SettingUI", "Settings & UI", "settings"},
    {"DiscordWebhook", "Discord Webhook", "message-circle"}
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
-- 7. GIAO DIỆN HIỆN TRÊN MÀN HÌNH VÀ CÁC HÀM LÀM VIỆC PHỤ
-- ====================================================================
local function BuildUI()
    if Tabs.TeleportPvP then
        Tabs.TeleportPvP:AddSection("PvP Mechanics")
        Tabs.TeleportPvP:AddToggle("Noclip", {
            Title = "No Clip",
            Description = "Đi xuyên tường/vật cản",
            Default = false
        })
    end

    if Tabs.SettingUI then
        Tabs.SettingUI:AddSection("Config File")
        Tabs.SettingUI:AddButton({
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

        Tabs.SettingUI:AddSection("Automation & Protection")
        Tabs.SettingUI:AddToggle("AutoBuso", {
            Title = "Auto Turn On Buso",
            Description = "Tự động bật Haki Vũ Trang",
            Default = true
        })

        Tabs.SettingUI:AddToggle("AutoKen", {
            Title = "Auto Turn On Ken",
            Description = "Tự động bật Haki Quan Sát",
            Default = true
        })

        Tabs.SettingUI:AddToggle("AntiAFK", {
            Title = "Anti AFK",
            Description = "Chống văng game khi treo máy",
            Default = true
        })
    end
end

local function SetupConfigManager()
    if not SaveManager or not InterfaceManager or not Tabs.SettingUI then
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
        InterfaceManager:BuildInterfaceSection(Tabs.SettingUI)
    end)
    if not ok then
        warn("[Fat Cat Hub] InterfaceManager lỗi:", err)
    end

    pcall(function()
        SaveManager:Load(DEFAULT_CONFIG)
    end)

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
