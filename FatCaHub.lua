-- ====================================================================
-- 1. DỊCH VỤ HỆ THỐNG ROBLOX (ROBLOX SERVICES)
-- ====================================================================
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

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
    LocalPlayer:Kick("PlaceId không hợp lệ!")
    return
end

-- ====================================================================
-- 3. QUẢN LÝ NHÂN VẬT (CHARACTER MANAGER)
-- ====================================================================
local CharacterManager = {}
function CharacterManager.Get()
    local char = LocalPlayer.Character
    if not char or not char:IsDescendantOf(Workspace) then return nil, nil, nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if root and hum and hum.Health > 0 then
        return char, root, hum
    end
    return nil, nil, nil
end

-- ====================================================================
-- 4. REMOTES
-- ====================================================================
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
local CommF = Remotes and Remotes:WaitForChild("CommF_", 10)
local CommE = Remotes and Remotes:WaitForChild("CommE", 10)

-- ====================================================================
-- 5. KHỞI TẠO FLUENT UI
-- ====================================================================
local function SafeLoad(url, name)
    local ok, src = pcall(function() return game:HttpGet(url) end)
    if not ok then return nil end
    local fn = loadstring(src)
    if not fn then return nil end
    local runOk, mod = pcall(fn)
    if not runOk then return nil end
    return mod
end

local Fluent = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/main.lua", "FluentUI")
local SaveManager = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/Addons/SaveManager.lua", "SaveManager")
local InterfaceManager = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/Addons/InterfaceManager.lua", "InterfaceManager")

if not Fluent then return end

local Window = Fluent:CreateWindow({
    Title = "Fat Cat Hub",
    SubTitle = "v2.5 Full Edition | Sea " .. tostring(currentSea),
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 320),
    Acrylic = true,
    ToggleIcon = "rbxassetid://13717478897",
    ToggleIconSize = UDim2.fromOffset(40, 40),
})

local Tabs = {
    TeleportPvP = Window:AddTab({ Title = "Teleport & PvP", Icon = "map-pin" }),
    SettingUI = Window:AddTab({ Title = "Settings & UI", Icon = "settings" })
}

local DEFAULT_CONFIG = "BloxFruit_" .. LocalPlayer.Name

-- ====================================================================
-- 6. TÍNH NĂNG CHÍNH (CHUẨN SCRIPT HUB LỚN)
-- ====================================================================

-- A. Anti AFK & Haki
LocalPlayer.Idled:Connect(function()
    VirtualUser:Button2Down(Vector2.new(0,0), Camera.CFrame)
    task.wait(1)
    VirtualUser:Button2Up(Vector2.new(0,0), Camera.CFrame)
end)

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if Fluent.Options.AutoBuso and Fluent.Options.AutoBuso.Value and CommF then
                local char, _, hum = CharacterManager.Get()
                if char and hum and hum.Health > 0 and not char:FindFirstChild("HasBuso") then
                    CommF:InvokeServer("Buso")
                end
            end
        end)
    end
end)

-- B. Infinite Jump Chuẩn Hub Lớn
local InfJumpEnabled = false
UserInputService.JumpRequest:Connect(function()
    if InfJumpEnabled then
        local _, _, hum = CharacterManager.Get()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- C. Tween / Bám theo người chơi chuẩn Real-time
local AutoFollowEnabled = false
local selectedTargetPlayer = nil
local CurrentTween = nil

local function StopTween()
    if CurrentTween then
        pcall(function() CurrentTween:Cancel() end)
        CurrentTween = nil
    end
end

task.spawn(function()
    while task.wait() do
        pcall(function()
            if AutoFollowEnabled and selectedTargetPlayer then
                local targetP = Players:FindFirstChild(selectedTargetPlayer)
                if targetP and targetP.Character and targetP.Character:FindFirstChild("HumanoidRootPart") then
                    local _, root, _ = CharacterManager.Get()
                    if root then
                        local targetCF = targetP.Character.HumanoidRootPart.CFrame + Vector3.new(0, 30, 0)
                        local distance = (root.Position - targetCF.Position).Magnitude
                        local speed = 350
                        local timeTravel = distance / speed
                        
                        StopTween()
                        local tweenInfo = TweenInfo.new(timeTravel, Enum.EasingStyle.Linear)
                        CurrentTween = TweenService:Create(root, tweenInfo, {CFrame = targetCF})
                        CurrentTween:Play()
                        task.wait(timeTravel)
                    end
                end
            else
                StopTween()
            end
        end)
    end
end)

-- D. Anti-Lava Chuẩn Xác
local LavaManager = { Enabled = false, Saved = {}, Conn = nil }
function LavaManager.SetEnabled(state)
    LavaManager.Enabled = state
    if state then
        task.spawn(function()
            for _, v in pairs(Workspace:GetDescendants()) do
                if not LavaManager.Enabled then break end
                if v:IsA("BasePart") and (v.Name:lower():find("lava") or v.Name:lower():find("magma")) then
                    if not LavaManager.Saved[v] then LavaManager.Saved[v] = {v.CanTouch, v.Transparency} end
                    v.CanTouch = false
                    v.Transparency = 0.5
                    local tx = v:FindFirstChildOfClass("TouchTransmitter")
                    if tx then tx:Destroy() end
                end
            end
        end)
    else
        for part, data in pairs(LavaManager.Saved) do
            if part and part.Parent then
                part.CanTouch = data[1]
                part.Transparency = data[2]
            end
        end
        table.clear(LavaManager.Saved)
    end
end

-- ====================================================================
-- 7. GIAO DIỆN UI
-- ====================================================================
local function BuildUI()
    -- Tab Teleport & PvP
    Tabs.TeleportPvP:AddSection("Player Teleport & Follow")
    
    local function GetPlayersList()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then table.insert(list, p.Name) end
        end
        if #list == 0 then table.insert(list, "Trống") end
        return list
    end
    
    local dropdown = Tabs.TeleportPvP:AddDropdown("PlayerTarget", {
        Title = "Chọn người chơi",
        Values = GetPlayersList(),
        Default = 1,
        Multi = false
    })
    
    dropdown:OnChanged(function(v)
        if v ~= "Trống" then selectedTargetPlayer = v end
    end)
    
    Tabs.TeleportPvP:AddButton({
        Title = "Làm mới danh sách",
        Callback = function()
            dropdown:SetValues(GetPlayersList())
            Fluent:Notify({ Title = "Hub", Content = "Đã làm mới danh sách!", Duration = 2 })
        end
    })
    
    Tabs.TeleportPvP:AddToggle("AutoFollow", {
        Title = "Bay đến / Bám theo người chơi",
        Default = false
    }):OnChanged(function(v)
        AutoFollowEnabled = v
        if v and selectedTargetPlayer then
            Fluent:Notify({ Title = "Hub", Content = "Đang bay theo " .. selectedTargetPlayer, Duration = 2 })
        else
            StopTween()
            Fluent:Notify({ Title = "Hub", Content = "Đã dừng bay!", Duration = 2 })
        end
    end)
    
    Tabs.TeleportPvP:AddSection("Movement Extra")
    Tabs.TeleportPvP:AddToggle("InfJump", {
        Title = "Nhảy liên tục trên không",
        Default = false
    }):OnChanged(function(v)
        InfJumpEnabled = v
    end)

    -- Tab Settings
    Tabs.SettingUI:AddSection("Protection")
    Tabs.SettingUI:AddToggle("RemoveLava", {
        Title = "Remove Lava",
        Default = false
    }):OnChanged(function(v)
        LavaManager.SetEnabled(v)
    end)
    
    Tabs.SettingUI:AddToggle("AutoBuso", {
        Title = "Auto Buso",
        Default = true
    })
    
    Tabs.SettingUI:AddToggle("AntiAFK", {
        Title = "Anti AFK",
        Default = true
    })
end

BuildUI()
Window:SelectTab(1)

Fluent:Notify({
    Title = "Fat Cat Hub",
    Content = "Tải thành công bản chuẩn!",
    Duration = 3
})
