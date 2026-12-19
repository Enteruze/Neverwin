--[[
    DayoHub v3.0 — Fust Survival (Neverlose CS2 HvH Edition)
    Features:
      - Custom Neverlose-inspired CS2 HvH UI (Sidebar + 2-Column Groupboxes + Live Keybinds + Watermark + Configs)
      - 3-Layer Teammate Detection (Roblox Team + Survival Clan/Squad Attributes + Manual Player Whitelist)
      - Ragebot: pSilent (hookmetamethod Raycast/FindPartOnRay/Mouse.Hit), Auto-Aim, 360° Ignore FOV,
                 Instant Snap, Target Priority, Auto-Fire, Hitmarker X, Mega Hitbox Expander (up to 25 + AI)
      - HvH Movement: CFrame/WalkSpeed Speed Hack, 3D Fly, Infinite Jump, High Jump, Noclip, Spinbot, Unlock Zoom
      - Legit/Ballistics: Camera & Mouse Aimbot, Iterative Velocity + Gravity Prediction, Recoil Comp, Triggerbot, Crosshair
      - Visuals: Event-driven Resource/Loot Cache, Corner/Full/Fill Boxes, Auto R15/R6 Skeleton, Snaplines,
                 Look Lines, Off-Screen Arrows, 2D Corner Radar, Proximity Alert, Chams (30-Highlight budget)
      - Full state & metamethod restoration on Unload
]]

print("[DayoHub v3] Loading Neverlose Edition...")

local genv = (getgenv and getgenv()) or _G
if genv.__DayoHubUnload then
    pcall(genv.__DayoHubUnload)
end

--// Services
local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local CoreGui     = game:GetService("CoreGui")
local UIS         = game:GetService("UserInputService")
local Lighting    = game:GetService("Lighting")
local Workspace   = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local Stats       = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera

--// Fast Math & Constructors
local C3    = Color3.fromRGB
local V3    = Vector3.new
local V2    = Vector2.new
local CF    = CFrame.new
local floor = math.floor
local clamp = math.clamp
local abs   = math.abs
local sin   = math.sin
local cos   = math.cos
local atan2 = math.atan2
local rad   = math.rad
local huge  = math.huge

--// Executor Shims
local Drawingnew
do
    local ok = pcall(function() Drawingnew = Drawing.new end)
    if not ok or not Drawingnew then
        warn("[DayoHub v3] Drawing API missing - visual overlays disabled.")
        Drawingnew = function()
            return setmetatable({}, {
                __index    = function() return function() end end,
                __newindex = function(t, k, v) rawset(t, k, v) end,
            })
        end
    end
end

local hasMouseMove = type(mousemoverel) == "function"
local hasMouse1    = type(mouse1press) == "function" and type(mouse1release) == "function"
local hasFS        = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"

local function HostGui()
    local h
    pcall(function() h = gethui and gethui() end)
    return h or CoreGui
end

--// Lifecycle Tracking
local Connections = {}
local function Track(c)
    table.insert(Connections, c)
    return c
end

local ChamsFolder = Instance.new("Folder")
ChamsFolder.Name = "DayoHub_Chams"
ChamsFolder.Parent = HostGui()

local MAX_HIGHLIGHTS = 30
local activeHighlights = 0

local function RGBColor()
    return Color3.fromHSV((os.clock() * 0.3) % 1, 1, 1)
end

--// Centralized Configuration
local Cfg = {
    UI = {
        Accent      = C3(0, 180, 255),
        MenuKey     = Enum.KeyCode.RightShift,
        Watermark   = true,
        KeybindList = true,
    },
    Resources = {
        Master            = true,
        MaxDistance       = 750,
        FontSize          = 13,
        BoxStyle          = "Corner",
        Name              = true,
        Distance          = true,
        Chams             = false,
        ShowSulfurNode    = false,
        ShowMetalNode     = false,
        ShowStoneNode     = false,
        ShowTree          = false,
        ShowHemp          = false,
        ShowMushroom      = false,
        ShowWoodPile      = false,
        ShowStonePile     = false,
        ShowSulfurOrePile = false,
        ShowMetalOrePile  = false,
        ShowBerryBush     = false,
        ShowCarrotPlant   = false,
        ShowPotatoPlant   = false,
        ShowLootCrate     = false,
        ShowLootBarrel    = false,
        ShowMilitaryCrate = false,
        ShowAirdrops      = false,
        ShowDrops         = false,
        DropFilter        = "All",
    },
    Players = {
        Enabled            = true,
        MaxDistance        = 0,
        FontSize           = 13,
        TeamCheck          = true,
        ShowTeammates      = false,
        HideWhitelistedESP = false,
        TeamColor          = C3(70, 220, 140),
        BoxStyle           = "Corner",
        BoxFill            = false,
        BoxColor           = C3(255, 65, 65),
        TargetColor        = C3(0, 220, 255),
        Name               = true,
        NameColor          = C3(255, 255, 255),
        Distance           = true,
        DistanceColor      = C3(205, 215, 225),
        Weapon             = true,
        WeaponColor        = C3(255, 190, 110),
        HealthBar          = true,
        HealthText         = false,
        Skeleton           = false,
        SkeletonColor      = C3(255, 255, 255),
        Snapline           = false,
        SnaplineOrigin     = "Bottom",
        SnaplineColor      = C3(255, 80, 80),
        LookLine           = false,
        LookColor          = C3(255, 220, 80),
        Chams              = false,
        ChamColor          = C3(255, 65, 65),
        RGB                = false,
        OffscreenArrows    = false,
        ArrowRadius        = 220,
        SleeperEnabled     = false,
        SleeperMaxDistance = 0,
        SleeperFontSize    = 13,
        SleeperBox         = true,
        SleeperName        = true,
        SleeperDistance    = true,
        SleeperChams       = false,
        SleeperColor       = C3(160, 160, 255),
    },
    AI = {
        Enabled          = true,
        MaxDistance      = 0,
        FontSize         = 13,
        BoxStyle         = "Corner",
        Name             = true,
        Distance         = true,
        Weapon           = false,
        HealthBar        = true,
        Skeleton         = false,
        Chams            = false,
        RGB              = false,
        Color            = C3(255, 120, 60),
        WeaponColor      = C3(255, 190, 110),
        FilterGuards     = true,
        FilterScavengers = true,
        FilterAnimals    = true,
    },
    Combat = {
        Enabled                = false,
        Mode                   = "Camera",
        KeyMode                = "Hold",
        Keybind                = Enum.UserInputType.MouseButton2,
        StickyTarget           = true,
        ShowFOV                = true,
        FOV                    = 120,
        FOVColor               = C3(0, 180, 255),
        Smoothness             = 45,
        MaxDistance            = 600,
        HitPart                = "Head",
        WallCheck              = true,
        TeamCheck              = true,
        TargetAI               = false,
        Prediction             = true,
        PredictionScale        = 1.0,
        BulletDropCompensation = true,
        RecoilCompensation     = false,
        ShowTargetLine         = true,
        ShowTargetHUD          = true,
        TriggerEnabled         = false,
        TriggerDelayMs         = 40,
        TriggerMaxDistance     = 350,
        HitboxEnabled          = false,
        HitboxPart             = "Head",
        HitboxSize             = 4,
        CrosshairEnabled       = false,
        CrosshairStyle         = "Cross",
        CrosshairSize          = 8,
        CrosshairGap           = 4,
        CrosshairColor         = C3(0, 210, 255),
    },
    World = {
        Fullbright     = false,
        NoFog          = false,
        FOVOverride    = false,
        CustomFOV      = 90,
        RadarEnabled   = false,
        RadarSize      = 155,
        RadarRange     = 400,
        ProximityAlert = false,
        AlertDistance  = 150,
    },
    Rage = {
        PSilent         = false,
        PSilentChance   = 100,
        PSilentFOV      = 120,
        PSilentShowFOV  = true,
        PSilentFOVColor = C3(255, 80, 80),
        PSilentSnapline       = false,
        PSilentSnaplineOrigin = "Bottom",
        PSilentSnaplineColor  = C3(255, 80, 80),
        AutoAim         = false,
        IgnoreFOV       = false,
        InstantSnap     = false,
        TargetPriority  = "Crosshair",
        AutoFire        = false,
        AutoFireRateMs  = 50,
        Hitmarker       = false,
        HitboxIncludeAI = false,
        SpeedEnabled    = false,
        SpeedMode       = "CFrame",
        SpeedValue      = 42,
        FlyEnabled      = false,
        FlySpeed        = 65,
        InfJump         = false,
        Noclip          = false,
        HighJump        = false,
        JumpPower       = 85,
        Spinbot         = false,
        SpinSpeed       = 35,
        UnlockZoom      = false,
    },
}

-- Manual Player Whitelist (persists across target checks)
local Whitelist = {} -- [player.Name] = true

--// 3-Layer Teammate Detection
local TeamAttrKeys = { "Team", "TeamId", "Clan", "Squad", "Party", "Group", "Faction" }
local function GetCustomTeamTag(plr)
    for _, key in ipairs(TeamAttrKeys) do
        local v = plr:GetAttribute(key)
        if v ~= nil and v ~= "" and v ~= 0 then return tostring(v) end
        local ch = plr.Character
        if ch then
            local cv = ch:GetAttribute(key)
            if cv ~= nil and cv ~= "" and cv ~= 0 then return tostring(cv) end
        end
    end
    return nil
end

local function IsTeammate(plr)
    if not plr or plr == LocalPlayer then return false end
    if Whitelist[plr.Name] then return true end
    if LocalPlayer.Team and plr.Team and LocalPlayer.Team == plr.Team then
        return true
    end
    local myTag = GetCustomTeamTag(LocalPlayer)
    if myTag then
        local theirTag = GetCustomTeamTag(plr)
        if theirTag and theirTag == myTag then
            return true
        end
    end
    return false
end

--// State Backups & Restoration
local AimHolding   = false
local AimToggled   = false
local LockedTarget = nil
local SilentTarget = nil

local OrigLighting = {
    Ambient        = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness     = Lighting.Brightness,
    FogEnd         = Lighting.FogEnd,
    FogStart       = Lighting.FogStart,
    GlobalShadows  = Lighting.GlobalShadows,
}
local OrigFOV = Camera and Camera.FieldOfView or 70
local AtmosphereBackups = {}

local function RestoreLighting()
    pcall(function()
        Lighting.Ambient        = OrigLighting.Ambient
        Lighting.OutdoorAmbient = OrigLighting.OutdoorAmbient
        Lighting.Brightness     = OrigLighting.Brightness
        Lighting.GlobalShadows  = OrigLighting.GlobalShadows
    end)
end

local function RestoreFog()
    pcall(function()
        Lighting.FogEnd   = OrigLighting.FogEnd
        Lighting.FogStart = OrigLighting.FogStart
        for inst, origDensity in pairs(AtmosphereBackups) do
            if inst and inst.Parent then inst.Density = origDensity end
        end
        AtmosphereBackups = {}
    end)
end

local ModifiedHitboxes = {}
local function RestoreHitboxes()
    for part, orig in pairs(ModifiedHitboxes) do
        if part and part.Parent then
            pcall(function()
                part.Size         = orig.Size
                part.Transparency = orig.Transparency
                part.CanCollide   = orig.CanCollide
            end)
        end
    end
    ModifiedHitboxes = {}
end

local OrigWalkSpeed = 16
local OrigJumpPower = 50
local OrigMaxZoom   = LocalPlayer.CameraMaxZoomDistance
local SavedMovement = false
local NoclipParts   = {}

local function RestoreMovement()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum and SavedMovement then
        pcall(function()
            hum.WalkSpeed  = OrigWalkSpeed
            hum.JumpPower  = OrigJumpPower
            hum.AutoRotate = true
        end)
    end
    for part, origCol in pairs(NoclipParts) do
        if part and part.Parent then
            pcall(function() part.CanCollide = origCol end)
        end
    end
    NoclipParts = {}
    pcall(function() LocalPlayer.CameraMaxZoomDistance = OrigMaxZoom end)
end

--// Utility Helpers
local WHITE = C3(255, 255, 255)
local BLACK = C3(0, 0, 0)
local MAX_ABS_DIST = 5000

local function SetProp(obj, prop, val)
    if obj[prop] ~= val then obj[prop] = val end
end

local CharPartNames = { "FustBodyCollider", "HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso", "Head" }
local function CharPos(char)
    if not char then return nil end
    for i = 1, #CharPartNames do
        local p = char:FindFirstChild(CharPartNames[i])
        if p and p:IsA("BasePart") then return p.Position, p end
    end
    local p = char:FindFirstChildWhichIsA("BasePart")
    return p and p.Position or nil, p
end

local PosCache = setmetatable({}, { __mode = "k" })
local function FastPos(model, ttl)
    if not model then return nil end
    local now = os.clock()
    local c = PosCache[model]
    if c and (now - c.t) < (ttl or 2) and c.parent == model.Parent then return c.pos end
    local pos
    local ok, pivot = pcall(function() return model:GetPivot().Position end)
    if ok and pivot then
        pos = pivot
    elseif model:IsA("BasePart") then
        pos = model.Position
    elseif model.PrimaryPart then
        pos = model.PrimaryPart.Position
    else
        local p = model:FindFirstChildWhichIsA("BasePart")
        pos = p and p.Position
    end
    if pos then PosCache[model] = { pos = pos, t = now, parent = model.Parent } end
    return pos
end

local function GetWeapon(char)
    if not char then return nil end
    local tool = char:FindFirstChildOfClass("Tool")
    return tool and tool.Name or nil
end

--// Drawing Object Builders
local function NewLine(thickness, color)
    local l = Drawingnew("Line")
    l.Thickness = thickness or 1
    l.Color     = color or WHITE
    l.Visible   = false
    return l
end

local function NewText(size, center)
    local t = Drawingnew("Text")
    t.Size    = size or 13
    t.Center  = center ~= false
    t.Outline = true
    t.Font    = 2
    t.Visible = false
    return t
end

local function CreateBaseDraw()
    local boxFill = Drawingnew("Square")
    boxFill.Filled       = true
    boxFill.Transparency = 0.16
    boxFill.Visible      = false

    local boxOutline = Drawingnew("Square")
    boxOutline.Thickness = 3
    boxOutline.Filled    = false
    boxOutline.Color     = BLACK
    boxOutline.Visible   = false

    local box = Drawingnew("Square")
    box.Thickness = 1
    box.Filled    = false
    box.Visible   = false

    local corners, cornerOutlines = {}, {}
    for i = 1, 8 do
        cornerOutlines[i] = NewLine(3, BLACK)
        corners[i]        = NewLine(1, WHITE)
    end

    return {
        box            = box,
        boxOutline     = boxOutline,
        boxFill        = boxFill,
        corners        = corners,
        cornerOutlines = cornerOutlines,
        name           = NewText(13, true),
        dist           = NewText(12, true),
        hidden         = true,
        last           = 0,
    }
end

local function AddActorExtras(d)
    d.weapon           = NewText(12, true)
    d.hpText           = NewText(11, false)
    d.healthBarOutline = NewLine(4, BLACK)
    d.healthBar        = NewLine(2, WHITE)
    d.snaplineOutline  = NewLine(3, BLACK)
    d.snapline         = NewLine(1, WHITE)
    d.lookLine         = NewLine(1.5, WHITE)
    d.bones            = {}
    for i = 1, 15 do d.bones[i] = NewLine(1.5, WHITE) end
end

local function HideDraw(d)
    if not d or d.hidden then return end
    d.hidden = true
    pcall(function()
        d.box.Visible, d.boxOutline.Visible, d.boxFill.Visible = false, false, false
        d.name.Visible, d.dist.Visible = false, false
        for i = 1, 8 do
            d.corners[i].Visible, d.cornerOutlines[i].Visible = false, false
        end
    end)
    if d.weapon then
        pcall(function()
            d.weapon.Visible, d.hpText.Visible = false, false
            d.healthBar.Visible, d.healthBarOutline.Visible = false, false
            d.snapline.Visible, d.snaplineOutline.Visible = false, false
            d.lookLine.Visible = false
            for i = 1, #d.bones do d.bones[i].Visible = false end
        end)
    end
    if d.cham and d.cham.Enabled then
        pcall(function() d.cham.Enabled = false end)
        activeHighlights = math.max(0, activeHighlights - 1)
    end
end

local function DestroyDraw(d)
    if not d then return end
    HideDraw(d)
    pcall(function()
        d.box:Remove(); d.boxOutline:Remove(); d.boxFill:Remove()
        d.name:Remove(); d.dist:Remove()
        for i = 1, 8 do d.corners[i]:Remove(); d.cornerOutlines[i]:Remove() end
    end)
    if d.weapon then
        pcall(function()
            d.weapon:Remove(); d.hpText:Remove()
            d.healthBar:Remove(); d.healthBarOutline:Remove()
            d.snapline:Remove(); d.snaplineOutline:Remove(); d.lookLine:Remove()
            for i = 1, #d.bones do d.bones[i]:Remove() end
        end)
    end
    if d.cham then pcall(function() d.cham:Destroy() end) end
end

local function SweepMap(map, now)
    for key, d in pairs(map) do
        if d.last ~= now then
            HideDraw(d)
            if not key.Parent or (now - d.last) > 1.2 then
                DestroyDraw(d)
                map[key] = nil
                PosCache[key] = nil
            end
        end
    end
end

local function ComputeCharBox(char, fallbackPos)
    local head = char:FindFirstChild("Head")
    local _, root = CharPos(char)
    local topWorld, botWorld
    if head and head:IsA("BasePart") and root then
        topWorld = head.Position + V3(0, 0.85, 0)
        botWorld = root.Position - V3(0, 3.1, 0)
    else
        topWorld = fallbackPos + V3(0, 2.8, 0)
        botWorld = fallbackPos - V3(0, 2.8, 0)
    end
    local topSP, topOn = Camera:WorldToViewportPoint(topWorld)
    local botSP, botOn = Camera:WorldToViewportPoint(botWorld)
    if topSP.Z <= 0 or botSP.Z <= 0 or (not topOn and not botOn) then return nil end
    local h = clamp(abs(botSP.Y - topSP.Y), 12, 900)
    local w = clamp(h * 0.56, 8, 550)
    return V2(topSP.X - w * 0.5, topSP.Y), V2(w, h)
end

local function ComputeObjectBox(pos, hStuds)
    local h = hStuds or 3
    local top = Camera:WorldToViewportPoint(pos + V3(0, h * 0.5, 0))
    local bot = Camera:WorldToViewportPoint(pos - V3(0, h * 0.5, 0))
    if top.Z <= 0 or bot.Z <= 0 then return nil end
    local height = clamp(abs(bot.Y - top.Y), 10, 500)
    local width  = clamp(height * 0.75, 10, 500)
    return V2(top.X - width * 0.5, top.Y), V2(width, height)
end

local function DrawBox(d, boxPos, boxSize, style, color, fill)
    if style == "Full" then
        for i = 1, 8 do
            SetProp(d.corners[i], "Visible", false)
            SetProp(d.cornerOutlines[i], "Visible", false)
        end
        d.boxOutline.Position, d.boxOutline.Size = boxPos, boxSize
        SetProp(d.boxOutline, "Visible", true)
        d.box.Position, d.box.Size = boxPos, boxSize
        SetProp(d.box, "Color", color)
        SetProp(d.box, "Visible", true)
    elseif style == "Corner" then
        SetProp(d.box, "Visible", false)
        SetProp(d.boxOutline, "Visible", false)
        local x, y, w, h = boxPos.X, boxPos.Y, boxSize.X, boxSize.Y
        local cw, ch = clamp(w * 0.28, 4, 18), clamp(h * 0.24, 4, 18)
        local segs = {
            { V2(x, y),         V2(x + cw, y) },
            { V2(x, y),         V2(x, y + ch) },
            { V2(x + w, y),     V2(x + w - cw, y) },
            { V2(x + w, y),     V2(x + w, y + ch) },
            { V2(x, y + h),     V2(x + cw, y + h) },
            { V2(x, y + h),     V2(x, y + h - ch) },
            { V2(x + w, y + h), V2(x + w - cw, y + h) },
            { V2(x + w, y + h), V2(x + w, y + h - ch) },
        }
        for i = 1, 8 do
            d.cornerOutlines[i].From, d.cornerOutlines[i].To = segs[i][1], segs[i][2]
            SetProp(d.cornerOutlines[i], "Visible", true)
            d.corners[i].From, d.corners[i].To = segs[i][1], segs[i][2]
            SetProp(d.corners[i], "Color", color)
            SetProp(d.corners[i], "Visible", true)
        end
    else
        SetProp(d.box, "Visible", false)
        SetProp(d.boxOutline, "Visible", false)
        for i = 1, 8 do
            SetProp(d.corners[i], "Visible", false)
            SetProp(d.cornerOutlines[i], "Visible", false)
        end
    end
    if fill and style ~= "Off" then
        d.boxFill.Position, d.boxFill.Size = boxPos, boxSize
        SetProp(d.boxFill, "Color", color)
        SetProp(d.boxFill, "Visible", true)
    else
        d.boxFill.Visible = false
    end
end

local function UpdateCham(d, adornee, enabled, color)
    if enabled then
        if not d.cham then
            if activeHighlights >= MAX_HIGHLIGHTS then return end
            local h = Instance.new("Highlight")
            h.OutlineColor        = BLACK
            h.OutlineTransparency = 0
            h.FillTransparency    = 0.55
            h.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
            h.Parent              = ChamsFolder
            d.cham                = h
            activeHighlights      = activeHighlights + 1
        end
        if d.cham.Adornee ~= adornee then d.cham.Adornee = adornee end
        SetProp(d.cham, "FillColor", color)
        if not d.cham.Enabled and activeHighlights < MAX_HIGHLIGHTS then
            d.cham.Enabled   = true
            activeHighlights = activeHighlights + 1
        end
    elseif d.cham and d.cham.Enabled then
        d.cham.Enabled   = false
        activeHighlights = math.max(0, activeHighlights - 1)
    end
end

local R15Bones = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },  { "LeftUpperArm", "LeftLowerArm" },  { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" },{ "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },  { "LeftUpperLeg", "LeftLowerLeg" },  { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" },{ "RightLowerLeg", "RightFoot" },
}
local R6Bones = {
    { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
    { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local function RenderSkeleton(d, char, enabled, color)
    if not enabled then
        for i = 1, #d.bones do SetProp(d.bones[i], "Visible", false) end
        return
    end
    local bones = char:FindFirstChild("UpperTorso") and R15Bones or R6Bones
    for i = 1, #d.bones do
        local pair = bones[i]
        local line = d.bones[i]
        if pair then
            local p1, p2 = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
            if p1 and p2 and p1:IsA("BasePart") and p2:IsA("BasePart") then
                local s1, on1 = Camera:WorldToViewportPoint(p1.Position)
                local s2, on2 = Camera:WorldToViewportPoint(p2.Position)
                if s1.Z > 0 and s2.Z > 0 and (on1 or on2) then
                    line.From, line.To = V2(s1.X, s1.Y), V2(s2.X, s2.Y)
                    SetProp(line, "Color", color)
                    SetProp(line, "Visible", true)
                else
                    SetProp(line, "Visible", false)
                end
            else
                SetProp(line, "Visible", false)
            end
        else
            SetProp(line, "Visible", false)
        end
    end
end

--// Event-Driven Resource & World Cache
local Colors = {
    Sulfur   = C3(255, 255, 100), Metal    = C3(180, 195, 215), Stone   = C3(200, 145, 95),
    Wood     = C3(120, 225, 130), Hemp     = C3(190, 255, 120), Mushroom= C3(255, 170, 220),
    Berry    = C3(255, 100, 160), Carrot   = C3(255, 150, 60),  Potato  = C3(230, 200, 120),
    Loot     = C3(255, 95, 255),  Military = C3(255, 65, 65),   Airdrop = C3(255, 240, 100),
}

local ResourceRules = {
    Nodes = {
        { match = "SulfurNode", tag = "Sulfur", color = Colors.Sulfur, key = "ShowSulfurNode" },
        { match = "MetalNode",  tag = "Metal",  color = Colors.Metal,  key = "ShowMetalNode" },
        { match = "StoneNode",  tag = "Stone",  color = Colors.Stone,  key = "ShowStoneNode" },
        { match = "Tree",       tag = "Wood",   color = Colors.Wood,   key = "ShowTree" },
    },
    Pickups = {
        { match = "Hemp",          tag = "Hemp",     color = Colors.Hemp,     key = "ShowHemp" },
        { match = "Mushroom",      tag = "Mushroom", color = Colors.Mushroom, key = "ShowMushroom" },
        { match = "WoodPile",      tag = "Wood",     color = Colors.Wood,     key = "ShowWoodPile" },
        { match = "StonePile",     tag = "Stone",    color = Colors.Stone,    key = "ShowStonePile" },
        { match = "SulfurOrePile", tag = "Sulfur",   color = Colors.Sulfur,   key = "ShowSulfurOrePile" },
        { match = "MetalOrePile",  tag = "Metal",    color = Colors.Metal,    key = "ShowMetalOrePile" },
        { match = "BerryBush",     tag = "Berry",    color = Colors.Berry,    key = "ShowBerryBush" },
        { match = "CarrotPlant",   tag = "Carrot",   color = Colors.Carrot,   key = "ShowCarrotPlant" },
        { match = "PotatoPlant",   tag = "Potato",   color = Colors.Potato,   key = "ShowPotatoPlant" },
    },
    Loot = {
        { match = "LootCrate",     tag = "Crate",    color = Colors.Loot,     key = "ShowLootCrate" },
        { match = "LootBarrel",    tag = "Barrel",   color = Colors.Loot,     key = "ShowLootBarrel" },
        { match = "MilitaryCrate", tag = "Military", color = Colors.Military, key = "ShowMilitaryCrate" },
    },
    Airdrops = {
        { match = "", tag = "Airdrop", color = Colors.Airdrop, key = "ShowAirdrops" },
    },
}

local function ClassifyDrop(rawName)
    local low = rawName:lower()
    local cat, col = "Other", WHITE
    if low:find("wood") or low:find("stone") or low:find("metal") or low:find("sulfur") or low:find("scrap") or low:find("cloth") or low:find("charcoal") or low:find("hqm") or low:find("leather") then
        cat, col = "Resources", C3(255, 220, 100)
    elseif low:find("rifle") or low:find("smg") or low:find("revolver") or low:find("pistol") or low:find("shotgun") or low:find("bow") or low:find("ammo") or low:find("shell") or low:find("bullet") or low:find("c4") or low:find("satchel") or low:find("rocket") or low:find("scar") then
        cat, col = "Guns/Ammo", C3(255, 80, 80)
    elseif low:find("helmet") or low:find("chest") or low:find("pants") or low:find("jacket") or low:find("shirt") or low:find("boots") or low:find("armor") or low:find("mask") or low:find("kilt") then
        cat, col = "Armor", C3(80, 160, 255)
    elseif low:find("hatchet") or low:find("pickaxe") or low:find("torch") or low:find("hammer") or low:find("jackhammer") or low:find("chainsaw") then
        cat, col = "Tools", C3(200, 110, 255)
    elseif low:find("meat") or low:find("berry") or low:find("apple") or low:find("can_") or low:find("mushroom") or low:find("corn") or low:find("pumpkin") or low:find("carrot") or low:find("potato") or low:find("bandage") or low:find("med") then
        cat, col = "Food", C3(100, 255, 115)
    end
    return rawName:gsub("_", " "):gsub("^%l", string.upper), cat, col
end

local TrackedResources, HookedFolders = {}, {}
local function IndexResourceChild(folderName, obj)
    if folderName == "DroppedItems" or folderName == "Items" then
        local disp, cat, col = ClassifyDrop(obj.Name)
        TrackedResources[obj] = { isDrop = true, disp = disp, cat = cat, col = col }
        return
    end
    local list = ResourceRules[folderName]
    if not list then return end
    local n = obj.Name
    for i = 1, #list do
        local r = list[i]
        if r.match == "" or n:find(r.match, 1, true) then
            TrackedResources[obj] = { rule = r, isDrop = false }
            return
        end
    end
end

local function HookFolder(folder, alias)
    if not folder or HookedFolders[folder] then return end
    HookedFolders[folder] = true
    for _, child in ipairs(folder:GetChildren()) do IndexResourceChild(alias, child) end
    Track(folder.ChildAdded:Connect(function(child) IndexResourceChild(alias, child) end))
    Track(folder.ChildRemoved:Connect(function(child) TrackedResources[child] = nil end))
end

local function SyncResourceFolders()
    for folderName in pairs(ResourceRules) do
        local f = Workspace:FindFirstChild(folderName)
        if f then HookFolder(f, folderName) end
    end
    local df = Workspace:FindFirstChild("DroppedItems") or Workspace:FindFirstChild("Items")
    if df then HookFolder(df, "DroppedItems") end
end
SyncResourceFolders()

--// Resource ESP Loop
local ResourceDraws = {}
local resAccum, syncAccum = 0, 0
Track(RunService.RenderStepped:Connect(function(dt)
    syncAccum = syncAccum + dt
    if syncAccum >= 5 then syncAccum = 0; SyncResourceFolders() end
    resAccum = resAccum + dt
    if resAccum < 0.05 then return end
    resAccum = 0

    local _, root = CharPos(LocalPlayer.Character)
    if not Cfg.Resources.Master or not root then
        for _, d in pairs(ResourceDraws) do HideDraw(d) end
        return
    end

    local myPos, now, resCfg = root.Position, os.clock(), Cfg.Resources
    for obj, info in pairs(TrackedResources) do
        if not obj.Parent then
            TrackedResources[obj] = nil
        else
            local show, tag, col, hStuds, ttl = false
            if info.isDrop then
                if resCfg.ShowDrops and (resCfg.DropFilter == "All" or resCfg.DropFilter == info.cat) then
                    show, tag, col, hStuds, ttl = true, info.disp, info.col, 1.5, 0.4
                end
            else
                local r = info.rule
                if r and resCfg[r.key] then
                    show, tag, col, hStuds, ttl = true, r.tag, r.color, 3.0, 20
                end
            end
            if show then
                local pos = FastPos(obj, ttl)
                if pos then
                    local dist = (myPos - pos).Magnitude
                    if dist <= resCfg.MaxDistance and dist <= MAX_ABS_DIST then
                        local boxPos, boxSize = ComputeObjectBox(pos, hStuds)
                        if boxPos then
                            local sp = Camera:WorldToViewportPoint(pos)
                            local d = ResourceDraws[obj]
                            if not d then d = CreateBaseDraw(); ResourceDraws[obj] = d end
                            d.last, d.hidden = now, false
                            DrawBox(d, boxPos, boxSize, resCfg.BoxStyle, col, false)
                            SetProp(d.name, "Text", tag); SetProp(d.name, "Size", resCfg.FontSize); SetProp(d.name, "Color", col)
                            d.name.Position = V2(sp.X, boxPos.Y - 16); SetProp(d.name, "Visible", resCfg.Name)
                            SetProp(d.dist, "Text", "[" .. floor(dist) .. "m]"); SetProp(d.dist, "Size", resCfg.FontSize - 1); SetProp(d.dist, "Color", col)
                            d.dist.Position = V2(sp.X, boxPos.Y + boxSize.Y + 2); SetProp(d.dist, "Visible", resCfg.Distance)
                            UpdateCham(d, obj, resCfg.Chams, col)
                        end
                    end
                end
            end
        end
    end
    SweepMap(ResourceDraws, now)
end))

--// Offscreen Arrows, 2D Radar & Alert Drawings
local OffscreenArrows = {}
local function GetArrow(idx)
    local a = OffscreenArrows[idx]
    if not a then a = Drawingnew("Triangle"); a.Filled = true; a.Visible = false; OffscreenArrows[idx] = a end
    return a
end

local RadarBG = Drawingnew("Square"); RadarBG.Filled = true; RadarBG.Color = C3(10, 14, 23); RadarBG.Transparency = 0.78; RadarBG.Visible = false
local RadarBorder = Drawingnew("Square"); RadarBorder.Filled = false; RadarBorder.Thickness = 1; RadarBorder.Color = Cfg.UI.Accent; RadarBorder.Visible = false
local RadarCrossH = NewLine(1, C3(35, 45, 65))
local RadarCrossV = NewLine(1, C3(35, 45, 65))
local RadarSelf = Drawingnew("Triangle"); RadarSelf.Filled = true; RadarSelf.Color = Cfg.UI.Accent; RadarSelf.Visible = false
local RadarDots = {}
local function GetRadarDot(idx)
    local dot = RadarDots[idx]
    if not dot then dot = Drawingnew("Circle"); dot.Filled = true; dot.Radius = 3; dot.Visible = false; RadarDots[idx] = dot end
    return dot
end
local AlertText = NewText(15, true); AlertText.Color = C3(255, 70, 70)

--// Player & Sleeper ESP
local PlayerDraws, SleeperDraws = {}, {}
Track(Players.PlayerRemoving:Connect(function(plr)
    if PlayerDraws[plr] then DestroyDraw(PlayerDraws[plr]); PlayerDraws[plr] = nil end
end))

local function GetSnapOrigin(originType, vp)
    if originType == "Top" then return V2(vp.X * 0.5, 0)
    elseif originType == "Center" then return V2(vp.X * 0.5, vp.Y * 0.5)
    elseif originType == "Mouse" then return UIS:GetMouseLocation() end
    return V2(vp.X * 0.5, vp.Y)
end

--// Aimbot & Ballistics
local RecoilPatterns = {
    ["assault_rifle"]   = { { 1.3, 0 }, { 1.6, -0.1 }, { 1.9, -0.2 }, { 2.1, -0.25 }, { 2.2, -0.3 } },
    ["scar"]            = { { 1.8, 0 }, { 2.2, 0.1 },  { 2.5, 0.2 },  { 2.6, 0.3 },   { 2.6, 0.35 } },
    ["custom_smg"]      = { { 0.8, 0 }, { 1.0, 0.1 },  { 1.1, 0.2 },  { 1.2, 0.3 },   { 1.2, 0.35 } },
    ["semi_auto_rifle"] = { { 1.8, 0.2 }, { 2.0, 0.3 }, { 2.1, 0.3 }, { 2.1, -0.1 },  { 2.0, -0.4 } },
    ["pump_shotgun"]    = { { 6.5, 0.4 } },
    ["revolver"]        = { { 2.8, 0.4 }, { 2.9, 0.6 }, { 2.9, 0.5 }, { 2.9, -0.3 }, { 2.9, -0.6 } },
}
local BulletSpecs = {
    ["assault_rifle"]     = { speed = 900,  gravity = 30 },
    ["scar"]              = { speed = 900,  gravity = 30 },
    ["bolt_action_rifle"] = { speed = 1400, gravity = 30 },
    ["semi_auto_rifle"]   = { speed = 900,  gravity = 30 },
    ["custom_smg"]        = { speed = 650,  gravity = 25 },
    ["revolver"]          = { speed = 600,  gravity = 25 },
}

local VelHistory, VelCache = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local function GetVelocity(model, part)
    if not model or not part then return V3(0, 0, 0) end
    local ok, av = pcall(function() return part.AssemblyLinearVelocity end)
    if ok and av and av.Magnitude < 300 then VelCache[model] = av; return av end
    local now = os.clock()
    local prev = VelHistory[model]
    local cur = part.Position
    if prev then
        local dt = now - prev.t
        if dt > 0.001 and dt < 0.35 then
            local inst = (cur - prev.pos) / dt
            if inst.Magnitude < 300 then
                local old = VelCache[model] or inst
                VelCache[model] = old:Lerp(inst, 0.4)
            end
        end
    end
    VelHistory[model] = { pos = cur, t = now }
    return VelCache[model] or V3(0, 0, 0)
end

local function PredictAimPos(targetModel, targetPart, dist)
    local pos = targetPart.Position
    local wpn = GetWeapon(LocalPlayer.Character)
    local spec = wpn and BulletSpecs[wpn]
    local speed, gravity = (spec and spec.speed) or 900, (spec and spec.gravity) or 30
    local t = dist / speed
    if Cfg.Combat.Prediction then
        local vel = GetVelocity(targetModel, targetPart)
        for _ = 1, 2 do
            local pred = pos + vel * (t * Cfg.Combat.PredictionScale)
            t = (pred - Camera.CFrame.Position).Magnitude / speed
        end
        pos = pos + vel * (t * Cfg.Combat.PredictionScale)
    end
    if Cfg.Combat.BulletDropCompensation then
        pos = pos + V3(0, 0.5 * gravity * t * t, 0)
    end
    return pos
end

--// Main Player + Sleeper + Radar Loop
local fpsFrames, fpsAccum, currentFPS = 0, 0, 0

Track(RunService.RenderStepped:Connect(function(dt)
    local cam = Workspace.CurrentCamera
    if cam and cam ~= Camera then Camera = cam end

    fpsFrames = fpsFrames + 1
    fpsAccum  = fpsAccum + dt
    if fpsAccum >= 0.5 then
        currentFPS = floor(fpsFrames / fpsAccum + 0.5)
        fpsFrames, fpsAccum = 0, 0
    end

    local vp = Camera.ViewportSize
    local screenCenter = V2(vp.X * 0.5, vp.Y * 0.5)
    local _, root = CharPos(LocalPlayer.Character)

    if not root then
        for _, d in pairs(PlayerDraws) do HideDraw(d) end
        for _, d in pairs(SleeperDraws) do HideDraw(d) end
        for _, a in ipairs(OffscreenArrows) do a.Visible = false end
        RadarBG.Visible, RadarBorder.Visible, RadarCrossH.Visible, RadarCrossV.Visible, RadarSelf.Visible = false, false, false, false, false
        for _, dot in ipairs(RadarDots) do dot.Visible = false end
        AlertText.Visible = false
        return
    end

    local rootPos, now, pCfg = root.Position, os.clock(), Cfg.Players
    local rgb = pCfg.RGB and RGBColor() or nil
    local arrowIdx, radarIdx = 0, 0
    local closestEnemyDist, closestEnemyName = huge, nil

    -- Radar
    local rEnabled = Cfg.World.RadarEnabled
    local rSize = Cfg.World.RadarSize
    local rX, rY = 20, 70
    local rCenter = V2(rX + rSize * 0.5, rY + rSize * 0.5)
    local camLook = Camera.CFrame.LookVector
    local camYaw = atan2(camLook.X, camLook.Z)

    if rEnabled then
        RadarBG.Position, RadarBG.Size, RadarBG.Visible = V2(rX, rY), V2(rSize, rSize), true
        RadarBorder.Position, RadarBorder.Size, RadarBorder.Color, RadarBorder.Visible = V2(rX, rY), V2(rSize, rSize), Cfg.UI.Accent, true
        RadarCrossH.From, RadarCrossH.To, RadarCrossH.Visible = V2(rX, rCenter.Y), V2(rX + rSize, rCenter.Y), true
        RadarCrossV.From, RadarCrossV.To, RadarCrossV.Visible = V2(rCenter.X, rY), V2(rCenter.X, rY + rSize), true
        RadarSelf.PointA, RadarSelf.PointB, RadarSelf.PointC = V2(rCenter.X, rCenter.Y - 6), V2(rCenter.X - 4, rCenter.Y + 4), V2(rCenter.X + 4, rCenter.Y + 4)
        RadarSelf.Color, RadarSelf.Visible = Cfg.UI.Accent, true
    else
        RadarBG.Visible, RadarBorder.Visible, RadarCrossH.Visible, RadarCrossV.Visible, RadarSelf.Visible = false, false, false, false, false
    end

    if not pCfg.Enabled then
        for _, d in pairs(PlayerDraws) do HideDraw(d) end
    else
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local rendered = false
                local isMate = pCfg.TeamCheck and IsTeammate(player)
                local hideWL = pCfg.HideWhitelistedESP and Whitelist[player.Name]
                if (not isMate or pCfg.ShowTeammates) and not hideWL then
                    local eChar = player.Character
                    if eChar then
                        local hum = eChar:FindFirstChildOfClass("Humanoid")
                        if not hum or hum.Health > 0 then
                            local pos = CharPos(eChar)
                            if pos then
                                local dist = (rootPos - pos).Magnitude
                                if not isMate and dist < closestEnemyDist then
                                    closestEnemyDist, closestEnemyName = dist, player.Name
                                end

                                if rEnabled and dist <= Cfg.World.RadarRange then
                                    local delta = pos - rootPos
                                    local cosY, sinY = cos(camYaw), sin(camYaw)
                                    local rx = (delta.X * cosY - delta.Z * sinY)
                                    local rz = (delta.X * sinY + delta.Z * cosY)
                                    local scale = (rSize * 0.48) / Cfg.World.RadarRange
                                    radarIdx = radarIdx + 1
                                    local dot = GetRadarDot(radarIdx)
                                    dot.Position = V2(clamp(rCenter.X + rx * scale, rX + 4, rX + rSize - 4), clamp(rCenter.Y - rz * scale, rY + 4, rY + rSize - 4))
                                    dot.Color, dot.Visible = isMate and pCfg.TeamColor or pCfg.BoxColor, true
                                end

                                if (pCfg.MaxDistance == 0 or dist <= pCfg.MaxDistance) and dist <= MAX_ABS_DIST then
                                    local sp, onScreen = Camera:WorldToViewportPoint(pos)
                                    local activeTgt = LockedTarget or SilentTarget
                                    local isTarget = activeTgt and activeTgt.Model == eChar
                                    local baseCol = isTarget and pCfg.TargetColor or (isMate and pCfg.TeamColor or (rgb or pCfg.BoxColor))

                                    if pCfg.OffscreenArrows and (not onScreen or sp.Z <= 0) then
                                        local dir2D = V2(sp.X - screenCenter.X, sp.Y - screenCenter.Y)
                                        if sp.Z <= 0 then dir2D = -dir2D end
                                        if dir2D.Magnitude > 0.01 then
                                            local unit = dir2D.Unit
                                            local perp = V2(-unit.Y, unit.X)
                                            local tip  = screenCenter + unit * pCfg.ArrowRadius
                                            local base = tip - unit * 14
                                            arrowIdx = arrowIdx + 1
                                            local tri = GetArrow(arrowIdx)
                                            tri.PointA, tri.PointB, tri.PointC = tip, base + perp * 7, base - perp * 7
                                            tri.Color, tri.Visible = baseCol, true
                                        end
                                    end

                                    local boxPos, boxSize = ComputeCharBox(eChar, pos)
                                    if boxPos then
                                        local d = PlayerDraws[player]
                                        if not d then d = CreateBaseDraw(); AddActorExtras(d); PlayerDraws[player] = d end
                                        d.last, d.hidden, rendered = now, false, true

                                        DrawBox(d, boxPos, boxSize, pCfg.BoxStyle, baseCol, pCfg.BoxFill)

                                        local topY = boxPos.Y - 16
                                        SetProp(d.name, "Text", isMate and (player.Name .. " [TEAM]") or player.Name)
                                        SetProp(d.name, "Size", pCfg.FontSize)
                                        SetProp(d.name, "Color", isTarget and pCfg.TargetColor or (isMate and pCfg.TeamColor or (rgb or pCfg.NameColor)))
                                        d.name.Position = V2(boxPos.X + boxSize.X * 0.5, topY)
                                        SetProp(d.name, "Visible", pCfg.Name)

                                        local wpn = pCfg.Weapon and GetWeapon(eChar)
                                        if wpn then
                                            SetProp(d.weapon, "Text", "[" .. wpn .. "]"); SetProp(d.weapon, "Size", pCfg.FontSize - 1)
                                            SetProp(d.weapon, "Color", pCfg.WeaponColor); d.weapon.Position = V2(boxPos.X + boxSize.X * 0.5, topY - 14)
                                            SetProp(d.weapon, "Visible", true)
                                        else
                                            SetProp(d.weapon, "Visible", false)
                                        end

                                        SetProp(d.dist, "Text", "[" .. floor(dist) .. "m]"); SetProp(d.dist, "Size", pCfg.FontSize - 1)
                                        SetProp(d.dist, "Color", pCfg.DistanceColor); d.dist.Position = V2(boxPos.X + boxSize.X * 0.5, boxPos.Y + boxSize.Y + 2)
                                        SetProp(d.dist, "Visible", pCfg.Distance)

                                        if hum and pCfg.HealthBar then
                                            local hpPct = clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                                            local barX = boxPos.X - 6
                                            d.healthBarOutline.From, d.healthBarOutline.To = V2(barX, boxPos.Y - 1), V2(barX, boxPos.Y + boxSize.Y + 1)
                                            SetProp(d.healthBarOutline, "Visible", true)
                                            d.healthBar.From, d.healthBar.To = V2(barX, boxPos.Y + boxSize.Y * (1 - hpPct)), V2(barX, boxPos.Y + boxSize.Y)
                                            SetProp(d.healthBar, "Color", C3(floor(255 * (1 - hpPct)), floor(255 * hpPct), 40))
                                            SetProp(d.healthBar, "Visible", true)
                                            if pCfg.HealthText then
                                                SetProp(d.hpText, "Text", tostring(floor(hum.Health))); SetProp(d.hpText, "Color", WHITE)
                                                d.hpText.Position = V2(barX - 20, boxPos.Y + boxSize.Y * (1 - hpPct) - 5); SetProp(d.hpText, "Visible", true)
                                            else
                                                SetProp(d.hpText, "Visible", false)
                                            end
                                        else
                                            SetProp(d.healthBar, "Visible", false); SetProp(d.healthBarOutline, "Visible", false); SetProp(d.hpText, "Visible", false)
                                        end

                                        if pCfg.Snapline then
                                            local orig = GetSnapOrigin(pCfg.SnaplineOrigin, vp)
                                            local dest = V2(boxPos.X + boxSize.X * 0.5, boxPos.Y + boxSize.Y)
                                            d.snaplineOutline.From, d.snaplineOutline.To = orig, dest; SetProp(d.snaplineOutline, "Visible", true)
                                            d.snapline.From, d.snapline.To = orig, dest; SetProp(d.snapline, "Color", isTarget and pCfg.TargetColor or pCfg.SnaplineColor); SetProp(d.snapline, "Visible", true)
                                        else
                                            SetProp(d.snapline, "Visible", false); SetProp(d.snaplineOutline, "Visible", false)
                                        end

                                        if pCfg.LookLine then
                                            local head = eChar:FindFirstChild("Head")
                                            if head and head:IsA("BasePart") then
                                                local hSP, hOn = Camera:WorldToViewportPoint(head.Position)
                                                local lSP, lOn = Camera:WorldToViewportPoint(head.Position + head.CFrame.LookVector * 8)
                                                if hSP.Z > 0 and lSP.Z > 0 and (hOn or lOn) then
                                                    d.lookLine.From, d.lookLine.To = V2(hSP.X, hSP.Y), V2(lSP.X, lSP.Y)
                                                    SetProp(d.lookLine, "Color", pCfg.LookColor); SetProp(d.lookLine, "Visible", true)
                                                else
                                                    SetProp(d.lookLine, "Visible", false)
                                                end
                                            else
                                                SetProp(d.lookLine, "Visible", false)
                                            end
                                        else
                                            SetProp(d.lookLine, "Visible", false)
                                        end

                                        RenderSkeleton(d, eChar, pCfg.Skeleton, isTarget and pCfg.TargetColor or pCfg.SkeletonColor)
                                        UpdateCham(d, eChar, pCfg.Chams, isMate and pCfg.TeamColor or (rgb or pCfg.ChamColor))
                                    end
                                end
                            end
                        end
                    end
                end
                if not rendered then HideDraw(PlayerDraws[player]) end
            end
        end
    end

    for i = arrowIdx + 1, #OffscreenArrows do OffscreenArrows[i].Visible = false end
    for i = radarIdx + 1, #RadarDots do RadarDots[i].Visible = false end

    if Cfg.World.ProximityAlert and closestEnemyName and closestEnemyDist <= Cfg.World.AlertDistance then
        AlertText.Text     = string.format("! ENEMY NEARBY: %s [%dm] !", closestEnemyName, floor(closestEnemyDist))
        AlertText.Position = V2(screenCenter.X, 42)
        AlertText.Visible  = true
    else
        AlertText.Visible = false
    end

    if not pCfg.SleeperEnabled then
        for _, d in pairs(SleeperDraws) do HideDraw(d) end
    else
        local sf = Workspace:FindFirstChild("Sleepers")
        if sf then
            for _, sleeper in ipairs(sf:GetChildren()) do
                local pos = CharPos(sleeper)
                if pos then
                    local dist = (rootPos - pos).Magnitude
                    if (pCfg.SleeperMaxDistance == 0 or dist <= pCfg.SleeperMaxDistance) and dist <= MAX_ABS_DIST then
                        local boxPos, boxSize = ComputeCharBox(sleeper, pos)
                        if boxPos then
                            local d = SleeperDraws[sleeper]
                            if not d then d = CreateBaseDraw(); SleeperDraws[sleeper] = d end
                            d.last, d.hidden = now, false
                            DrawBox(d, boxPos, boxSize, pCfg.SleeperBox and "Corner" or "Off", pCfg.SleeperColor, false)
                            SetProp(d.name, "Text", sleeper.Name .. " [Sleeper]"); SetProp(d.name, "Size", pCfg.SleeperFontSize); SetProp(d.name, "Color", pCfg.SleeperColor)
                            d.name.Position = V2(boxPos.X + boxSize.X * 0.5, boxPos.Y - 16); SetProp(d.name, "Visible", pCfg.SleeperName)
                            SetProp(d.dist, "Text", "[" .. floor(dist) .. "m]"); SetProp(d.dist, "Size", pCfg.SleeperFontSize - 1); SetProp(d.dist, "Color", pCfg.SleeperColor)
                            d.dist.Position = V2(boxPos.X + boxSize.X * 0.5, boxPos.Y + boxSize.Y + 2); SetProp(d.dist, "Visible", pCfg.SleeperDistance)
                            UpdateCham(d, sleeper, pCfg.SleeperChams, pCfg.SleeperColor)
                        end
                    end
                end
            end
        end
        SweepMap(SleeperDraws, now)
    end
end))

--// AI / NPC / Animal ESP Loop
local AIDraws, aiAccum = {}, 0
Track(RunService.RenderStepped:Connect(function(dt)
    if not Cfg.AI.Enabled then for _, d in pairs(AIDraws) do HideDraw(d) end; return end
    aiAccum = aiAccum + dt; if aiAccum < 0.016 then return end; aiAccum = 0

    local _, root = CharPos(LocalPlayer.Character)
    if not root then for _, d in pairs(AIDraws) do HideDraw(d) end; return end

    local myPos, now, aCfg = root.Position, os.clock(), Cfg.AI
    local rgb = aCfg.RGB and RGBColor() or nil

    for fi = 1, 2 do
        local folder = Workspace:FindFirstChild(fi == 1 and "Npcs" or "Animals")
        if folder then
            for _, model in ipairs(folder:GetChildren()) do
                local hum = model:FindFirstChildOfClass("Humanoid")
                if (not hum or hum.Health > 0) and model:GetAttribute("Dead") ~= true then
                    local kind, species, isScav = model:GetAttribute("NpcKind") or "Animal", model:GetAttribute("Species"), model:GetAttribute("Scavenger") == true
                    local show, dName = false, model.Name
                    if species and aCfg.FilterAnimals then show, dName = true, species
                    elseif kind == "guard" and isScav and aCfg.FilterScavengers then show, dName = true, "Scavenger"
                    elseif kind == "guard" and not isScav and aCfg.FilterGuards then show, dName = true, "Guard" end

                    if show then
                        local pos = CharPos(model) or FastPos(model)
                        if pos then
                            local dist = (myPos - pos).Magnitude
                            if (aCfg.MaxDistance == 0 or dist <= aCfg.MaxDistance) and dist <= MAX_ABS_DIST then
                                local boxPos, boxSize = ComputeCharBox(model, pos)
                                if boxPos then
                                    local d = AIDraws[model]
                                    if not d then d = CreateBaseDraw(); AddActorExtras(d); AIDraws[model] = d end
                                    d.last, d.hidden = now, false
                                    local col = rgb or aCfg.Color
                                    DrawBox(d, boxPos, boxSize, aCfg.BoxStyle, col, false)
                                    local state = model:GetAttribute("State")
                                    SetProp(d.name, "Text", state and (dName .. " [" .. tostring(state) .. "]") or dName)
                                    SetProp(d.name, "Size", aCfg.FontSize); SetProp(d.name, "Color", col)
                                    d.name.Position = V2(boxPos.X + boxSize.X * 0.5, boxPos.Y - 16); SetProp(d.name, "Visible", aCfg.Name)
                                    SetProp(d.dist, "Text", "[" .. floor(dist) .. "m]"); SetProp(d.dist, "Size", aCfg.FontSize - 1); SetProp(d.dist, "Color", WHITE)
                                    d.dist.Position = V2(boxPos.X + boxSize.X * 0.5, boxPos.Y + boxSize.Y + 2); SetProp(d.dist, "Visible", aCfg.Distance)

                                    local wpn = aCfg.Weapon and GetWeapon(model)
                                    if wpn then
                                        SetProp(d.weapon, "Text", "[" .. wpn .. "]"); SetProp(d.weapon, "Size", aCfg.FontSize - 1)
                                        SetProp(d.weapon, "Color", aCfg.WeaponColor); d.weapon.Position = V2(boxPos.X + boxSize.X * 0.5, boxPos.Y - 30)
                                        SetProp(d.weapon, "Visible", true)
                                    else
                                        SetProp(d.weapon, "Visible", false)
                                    end

                                    if hum and aCfg.HealthBar then
                                        local hpPct = clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                                        local barX = boxPos.X - 6
                                        d.healthBarOutline.From, d.healthBarOutline.To = V2(barX, boxPos.Y - 1), V2(barX, boxPos.Y + boxSize.Y + 1)
                                        SetProp(d.healthBarOutline, "Visible", true)
                                        d.healthBar.From, d.healthBar.To = V2(barX, boxPos.Y + boxSize.Y * (1 - hpPct)), V2(barX, boxPos.Y + boxSize.Y)
                                        SetProp(d.healthBar, "Color", C3(floor(255 * (1 - hpPct)), floor(255 * hpPct), 40))
                                        SetProp(d.healthBar, "Visible", true)
                                    else
                                        SetProp(d.healthBar, "Visible", false); SetProp(d.healthBarOutline, "Visible", false)
                                    end
                                    RenderSkeleton(d, model, aCfg.Skeleton, col)
                                    UpdateCham(d, model, aCfg.Chams, col)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    SweepMap(AIDraws, now)
end))

--// Combat: Aimbot, pSilent, Triggerbot, Crosshair, Hitmarker
local FOVCircle = Drawingnew("Circle"); FOVCircle.Thickness = 1; FOVCircle.NumSides = 64; FOVCircle.Filled = false; FOVCircle.Transparency = 0.75; FOVCircle.Visible = false
local PSilentFOVCircle = Drawingnew("Circle"); PSilentFOVCircle.Thickness = 1; PSilentFOVCircle.NumSides = 64; PSilentFOVCircle.Filled = false; PSilentFOVCircle.Transparency = 0.75; PSilentFOVCircle.Visible = false
local TargetLine = NewLine(1.2, C3(0, 180, 255))
local TargetSnaplineOutline = NewLine(3, BLACK)
local TargetSnapline        = NewLine(1.5, C3(255, 80, 80))
local TargetHUD  = NewText(13, true); TargetHUD.Color = C3(0, 180, 255)
local CrosshairLines, CrosshairOutlines = {}, {}
for i = 1, 4 do CrosshairOutlines[i] = NewLine(3, BLACK); CrosshairLines[i] = NewLine(1.5, WHITE) end
local CrosshairDot = Drawingnew("Circle"); CrosshairDot.Filled = true; CrosshairDot.Radius = 2; CrosshairDot.Visible = false
local HitmarkerLines = {}
for i = 1, 4 do HitmarkerLines[i] = NewLine(2, C3(255, 60, 60)) end

local function InputMatches(input, keyEnum)
    if not keyEnum then return false end
    if keyEnum.EnumType == Enum.UserInputType then return input.UserInputType == keyEnum end
    return input.KeyCode == keyEnum
end

Track(UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if InputMatches(input, Cfg.Combat.Keybind) then
        if Cfg.Combat.KeyMode == "Toggle" then AimToggled = not AimToggled else AimHolding = true end
    end
end))
Track(UIS.InputEnded:Connect(function(input)
    if InputMatches(input, Cfg.Combat.Keybind) and Cfg.Combat.KeyMode == "Hold" then AimHolding = false end
end))

local function GetHitPart(char, screenCenter)
    if not char then return nil end
    local mode = Cfg.Combat.HitPart
    if mode == "Head" then return char:FindFirstChild("Head") or char:FindFirstChild("FustBodyCollider")
    elseif mode == "Torso" then return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("FustBodyCollider") or char:FindFirstChild("HumanoidRootPart")
    elseif mode == "Closest" then
        local bestPart, bestD = nil, huge
        for _, name in ipairs({ "Head", "UpperTorso", "Torso", "FustBodyCollider", "HumanoidRootPart" }) do
            local p = char:FindFirstChild(name)
            if p and p:IsA("BasePart") then
                local sp, on = Camera:WorldToViewportPoint(p.Position)
                if on and sp.Z > 0 then
                    local d = (V2(sp.X, sp.Y) - screenCenter).Magnitude
                    if d < bestD then bestD, bestPart = d, p end
                end
            end
        end
        return bestPart
    else
        local valid = {}
        for _, name in ipairs({ "Head", "UpperTorso", "FustBodyCollider", "HumanoidRootPart" }) do
            local p = char:FindFirstChild(name)
            if p and p:IsA("BasePart") then table.insert(valid, p) end
        end
        return #valid > 0 and valid[math.random(1, #valid)] or nil
    end
end

local function IsVisible(targetPart, targetModel)
    if not Cfg.Combat.WallCheck then return true end
    local origin = Camera.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LocalPlayer.Character, Camera }
    params.IgnoreWater = true
    local hit = Workspace:Raycast(origin, targetPart.Position - origin, params)
    if not hit then return true end
    return hit.Instance == targetPart or hit.Instance:IsDescendantOf(targetModel)
end

local function ValidateTarget(entry, myPos, screenCenter, fovRadius)
    if not entry or not entry.Model or not entry.Model.Parent then return false end
    local plr = Players:GetPlayerFromCharacter(entry.Model)
    if plr and Cfg.Combat.TeamCheck and IsTeammate(plr) then return false end
    local hum = entry.Model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return false end
    if entry.Model:GetAttribute("Dead") == true then return false end
    local part = GetHitPart(entry.Model, screenCenter)
    if not part then return false end
    local dist = (myPos - part.Position).Magnitude
    if dist > Cfg.Combat.MaxDistance then return false end
    local aimPos = PredictAimPos(entry.Model, part, dist)
    local sp, on = Camera:WorldToViewportPoint(aimPos)
    if not Cfg.Rage.IgnoreFOV then
        if not (on and sp.Z > 0) then return false end
        if (V2(sp.X, sp.Y) - screenCenter).Magnitude > (fovRadius or Cfg.Combat.FOV) * 1.15 then return false end
    end
    if not IsVisible(part, entry.Model) then return false end
    entry.Part, entry.Distance, entry.Screen = part, dist, V2(sp.X, sp.Y)
    return true
end

local function FindBestTarget(myPos, screenCenter, fovRadius)
    local best, bestScore = nil, huge
    local prio, ignoreFOV = Cfg.Rage.TargetPriority, Cfg.Rage.IgnoreFOV
    local fovLimit = fovRadius or Cfg.Combat.FOV

    local function Eval(model, label, kind, hum)
        local part = GetHitPart(model, screenCenter)
        if not part then return end
        local dist = (myPos - part.Position).Magnitude
        if dist > Cfg.Combat.MaxDistance then return end
        local checkPos = PredictAimPos(model, part, dist)
        local sp, on = Camera:WorldToViewportPoint(checkPos)
        local sv = V2(sp.X, sp.Y)
        local fovDist = (sv - screenCenter).Magnitude
        if not ignoreFOV then
            if not (on and sp.Z > 0) or fovDist > fovLimit then return end
        end
        if not IsVisible(part, model) then return end
        local score
        if prio == "Closest" then score = dist + (kind == "ai" and 40 or 0)
        elseif prio == "LowestHP" then score = (hum and hum.Health or 100) + dist * 0.05 + (kind == "ai" and 50 or 0)
        else score = (on and sp.Z > 0 and fovDist or 9999) + dist * 0.02 + (kind == "ai" and 18 or 0) end
        if score < bestScore then
            bestScore = score
            best = { Part = part, Label = label, Kind = kind, Model = model, Screen = sv, Distance = dist }
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and not (Cfg.Combat.TeamCheck and IsTeammate(plr)) then
            local eChar = plr.Character
            if eChar then
                local hum = eChar:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then Eval(eChar, plr.Name, "player", hum) end
            end
        end
    end
    if Cfg.Combat.TargetAI then
        for _, folder in ipairs({ Workspace:FindFirstChild("Npcs"), Workspace:FindFirstChild("Animals") }) do
            if folder then
                for _, model in ipairs(folder:GetChildren()) do
                    local hum = model:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and model:GetAttribute("Dead") ~= true then Eval(model, model.Name, "ai", hum) end
                end
            end
        end
    end
    return best
end

--// pSilent Metamethod Hooks
local LocalMouse = nil
pcall(function() LocalMouse = LocalPlayer:GetMouse() end)
local canHookMeta = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"
local wrapClosure = type(newcclosure) == "function" and newcclosure or function(f) return f end
local isExecutorCaller = type(checkcaller) == "function" and checkcaller or function() return false end
local OldNamecall, OldIndex

if canHookMeta then
    pcall(function()
        OldNamecall = hookmetamethod(game, "__namecall", wrapClosure(function(self, ...)
            if isExecutorCaller() or not Cfg.Rage.PSilent or not SilentTarget or not SilentTarget.Part or not SilentTarget.Part.Parent then
                return OldNamecall(self, ...)
            end
            local method = getnamecallmethod()
            if self == Workspace then
                if method == "Raycast" then
                    local args = { ... }
                    local origin, dir = args[1], args[2]
                    if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and dir.Magnitude > 20 then
                        local camPos = Camera and Camera.CFrame.Position
                        if camPos and (origin - camPos).Magnitude < 25 and math.random(1, 100) <= Cfg.Rage.PSilentChance then
                            local aimPos = PredictAimPos(SilentTarget.Model, SilentTarget.Part, SilentTarget.Distance)
                            args[2] = (aimPos - origin).Unit * dir.Magnitude
                            return OldNamecall(self, table.unpack(args))
                        end
                    end
                elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
                    local args = { ... }
                    local ray = args[1]
                    if typeof(ray) == "Ray" and ray.Direction.Magnitude > 20 then
                        local camPos = Camera and Camera.CFrame.Position
                        if camPos and (ray.Origin - camPos).Magnitude < 25 and math.random(1, 100) <= Cfg.Rage.PSilentChance then
                            local aimPos = PredictAimPos(SilentTarget.Model, SilentTarget.Part, SilentTarget.Distance)
                            args[1] = Ray.new(ray.Origin, (aimPos - ray.Origin).Unit * ray.Direction.Magnitude)
                            return OldNamecall(self, table.unpack(args))
                        end
                    end
                end
            end
            return OldNamecall(self, ...)
        end))

        OldIndex = hookmetamethod(game, "__index", wrapClosure(function(self, key)
            if not isExecutorCaller() and Cfg.Rage.PSilent and LocalMouse and self == LocalMouse and SilentTarget and SilentTarget.Part and SilentTarget.Part.Parent then
                if key == "Hit" and math.random(1, 100) <= Cfg.Rage.PSilentChance then
                    return CF(PredictAimPos(SilentTarget.Model, SilentTarget.Part, SilentTarget.Distance))
                elseif key == "Target" and math.random(1, 100) <= Cfg.Rage.PSilentChance then
                    return SilentTarget.Part
                end
            end
            return OldIndex(self, key)
        end))
    end)
end

local lastTriggerTime, triggerHeld, lastAutoFireTime = 0, false, 0
local lastTargetHP, hitmarkerUntil = {}, 0

Track(RunService.RenderStepped:Connect(function()
    local vp = Camera.ViewportSize
    local screenCenter = V2(vp.X * 0.5, vp.Y * 0.5)
    local cCfg = Cfg.Combat
    local rCfg = Cfg.Rage

    if cCfg.ShowFOV and cCfg.Enabled then
        FOVCircle.Position, FOVCircle.Radius, FOVCircle.Color, FOVCircle.Visible = screenCenter, cCfg.FOV, cCfg.FOVColor, true
    else
        FOVCircle.Visible = false
    end

    if rCfg.PSilentShowFOV and rCfg.PSilent and not rCfg.IgnoreFOV then
        PSilentFOVCircle.Position, PSilentFOVCircle.Radius, PSilentFOVCircle.Color, PSilentFOVCircle.Visible = screenCenter, rCfg.PSilentFOV, rCfg.PSilentFOVColor, true
    else
        PSilentFOVCircle.Visible = false
    end

    local active = (cCfg.Enabled and ((cCfg.KeyMode == "Toggle" and AimToggled) or (cCfg.KeyMode == "Hold" and AimHolding))) or Cfg.Rage.AutoAim
    if not Cfg.Rage.AutoAim and cCfg.KeyMode == "Hold" and AimHolding then
        pcall(function()
            if cCfg.Keybind.EnumType == Enum.UserInputType then
                if not UIS:IsMouseButtonPressed(cCfg.Keybind) then AimHolding = false; active = false end
            else
                if not UIS:IsKeyDown(cCfg.Keybind) then AimHolding = false; active = false end
            end
        end)
    end

    local char = LocalPlayer.Character
    local _, root = CharPos(char)

    if active and root then
        local myPos = root.Position
        if not (cCfg.StickyTarget and ValidateTarget(LockedTarget, myPos, screenCenter)) then
            LockedTarget = FindBestTarget(myPos, screenCenter)
        end
        if LockedTarget then
            SilentTarget = LockedTarget
            local aimPos = PredictAimPos(LockedTarget.Model, LockedTarget.Part, LockedTarget.Distance)
            local sp, on = Camera:WorldToViewportPoint(aimPos)
            local alpha = Cfg.Rage.InstantSnap and 1 or clamp(cCfg.Smoothness / 100, 0.02, 1)

            if cCfg.Mode == "Mouse" and not Cfg.Rage.InstantSnap and hasMouseMove and on and sp.Z > 0 then
                local delta = V2(sp.X - screenCenter.X, sp.Y - screenCenter.Y) * alpha
                mousemoverel(delta.X, delta.Y)
            else
                local camCF  = Camera.CFrame
                local lookCF = CF(camCF.Position, aimPos)
                Camera.CFrame = alpha >= 1 and lookCF or camCF:Lerp(lookCF, alpha)
            end

            if cCfg.RecoilCompensation then
                local wpn = GetWeapon(char)
                local pat = wpn and RecoilPatterns[wpn]
                if pat and pat[1] then Camera.CFrame = Camera.CFrame * CFrame.Angles(-rad(pat[1][1]), -rad(pat[1][2]), 0) end
            end

            local hum = LockedTarget.Model:FindFirstChildOfClass("Humanoid")
            if hum then
                local prevHP = lastTargetHP[LockedTarget.Model]
                if prevHP and hum.Health < prevHP then hitmarkerUntil = os.clock() + 0.18 end
                lastTargetHP[LockedTarget.Model] = hum.Health
            end

            if Cfg.Rage.AutoFire and hasMouse1 then
                local nowAF = os.clock()
                if (nowAF - lastAutoFireTime) * 1000 >= Cfg.Rage.AutoFireRateMs then
                    lastAutoFireTime = nowAF
                    task.spawn(function() pcall(mouse1press); task.wait(0.015); pcall(mouse1release) end)
                end
            end

            if cCfg.ShowTargetLine and on and sp.Z > 0 then
                TargetLine.From, TargetLine.To, TargetLine.Color, TargetLine.Visible = screenCenter, V2(sp.X, sp.Y), Cfg.UI.Accent, true
            else TargetLine.Visible = false end

            if cCfg.ShowTargetHUD then
                local hpStr = hum and (" | " .. floor(hum.Health) .. " HP") or ""
                TargetHUD.Text = string.format("Target: %s [%dm]%s", LockedTarget.Label, floor(LockedTarget.Distance), hpStr)
                TargetHUD.Position, TargetHUD.Color, TargetHUD.Visible = V2(screenCenter.X, screenCenter.Y + cCfg.FOV + 10), Cfg.UI.Accent, true
            else TargetHUD.Visible = false end
        else
            SilentTarget, TargetLine.Visible, TargetHUD.Visible = nil, false, false
        end
    else
        LockedTarget = nil
        if Cfg.Rage.PSilent and root then
            local myPos = root.Position
            local pfov = rCfg.PSilentFOV
            if not (cCfg.StickyTarget and ValidateTarget(SilentTarget, myPos, screenCenter, pfov)) then
                SilentTarget = FindBestTarget(myPos, screenCenter, pfov)
            end
            if SilentTarget then
                local aimPos = PredictAimPos(SilentTarget.Model, SilentTarget.Part, SilentTarget.Distance)
                local sp, on = Camera:WorldToViewportPoint(aimPos)
                if cCfg.ShowTargetLine and on and sp.Z > 0 then
                    TargetLine.From, TargetLine.To, TargetLine.Color, TargetLine.Visible = screenCenter, V2(sp.X, sp.Y), Cfg.UI.Accent, true
                else TargetLine.Visible = false end
                if cCfg.ShowTargetHUD then
                    local hum = SilentTarget.Model:FindFirstChildOfClass("Humanoid")
                    local hpStr = hum and (" | " .. floor(hum.Health) .. " HP") or ""
                    TargetHUD.Text = string.format("pSilent: %s [%dm]%s", SilentTarget.Label, floor(SilentTarget.Distance), hpStr)
                    TargetHUD.Position, TargetHUD.Color, TargetHUD.Visible = V2(screenCenter.X, screenCenter.Y + pfov + 10), Cfg.UI.Accent, true
                else TargetHUD.Visible = false end
            else
                TargetLine.Visible, TargetHUD.Visible = false, false
            end
        else
            SilentTarget, TargetLine.Visible, TargetHUD.Visible = nil, false, false
        end
    end

    -- Rage / pSilent Snapline To Target
    if rCfg.PSilentSnapline and SilentTarget and SilentTarget.Part and SilentTarget.Part.Parent then
        local aimPos = PredictAimPos(SilentTarget.Model, SilentTarget.Part, SilentTarget.Distance)
        local sp, on = Camera:WorldToViewportPoint(aimPos)
        if on and sp.Z > 0 then
            local orig, dest = GetSnapOrigin(rCfg.PSilentSnaplineOrigin, vp), V2(sp.X, sp.Y)
            TargetSnaplineOutline.From, TargetSnaplineOutline.To, TargetSnaplineOutline.Visible = orig, dest, true
            TargetSnapline.From, TargetSnapline.To, TargetSnapline.Color, TargetSnapline.Visible = orig, dest, rCfg.PSilentSnaplineColor, true
        else
            TargetSnapline.Visible, TargetSnaplineOutline.Visible = false, false
        end
    else
        TargetSnapline.Visible, TargetSnaplineOutline.Visible = false, false
    end

    if Cfg.Rage.Hitmarker and os.clock() < hitmarkerUntil then
        local g, s = 5, 11
        HitmarkerLines[1].From, HitmarkerLines[1].To = V2(screenCenter.X - s, screenCenter.Y - s), V2(screenCenter.X - g, screenCenter.Y - g)
        HitmarkerLines[2].From, HitmarkerLines[2].To = V2(screenCenter.X + s, screenCenter.Y - s), V2(screenCenter.X + g, screenCenter.Y - g)
        HitmarkerLines[3].From, HitmarkerLines[3].To = V2(screenCenter.X - s, screenCenter.Y + s), V2(screenCenter.X - g, screenCenter.Y + g)
        HitmarkerLines[4].From, HitmarkerLines[4].To = V2(screenCenter.X + s, screenCenter.Y + s), V2(screenCenter.X + g, screenCenter.Y + g)
        for i = 1, 4 do HitmarkerLines[i].Visible = true end
    else
        for i = 1, 4 do HitmarkerLines[i].Visible = false end
    end

    -- Triggerbot
    if cCfg.TriggerEnabled and hasMouse1 and root then
        local ray = Camera:ViewportPointToRay(screenCenter.X, screenCenter.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { char, Camera }
        local hit = Workspace:Raycast(ray.Origin, ray.Direction * cCfg.TriggerMaxDistance, params)
        local hitEnemy = false
        if hit and hit.Instance then
            local mdl = hit.Instance:FindFirstAncestorOfClass("Model")
            if mdl then
                local plr = Players:GetPlayerFromCharacter(mdl)
                if plr and plr ~= LocalPlayer and not (cCfg.TeamCheck and IsTeammate(plr)) then
                    local hum = mdl:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then hitEnemy = true end
                else
                    local npcsFolder, animFolder = Workspace:FindFirstChild("Npcs"), Workspace:FindFirstChild("Animals")
                    if cCfg.TargetAI and ((npcsFolder and mdl:IsDescendantOf(npcsFolder)) or (animFolder and mdl:IsDescendantOf(animFolder))) then
                        local hum = mdl:FindFirstChildOfClass("Humanoid")
                        if hum and hum.Health > 0 and mdl:GetAttribute("Dead") ~= true then hitEnemy = true end
                    end
                end
            end
        end
        local now = os.clock()
        if hitEnemy and not triggerHeld and (now - lastTriggerTime) * 1000 >= cCfg.TriggerDelayMs then
            mouse1press(); triggerHeld = true; lastTriggerTime = now
        elseif not hitEnemy and triggerHeld then
            mouse1release(); triggerHeld = false
        end
    elseif triggerHeld and hasMouse1 then
        mouse1release(); triggerHeld = false
    end

    -- Custom Crosshair
    if cCfg.CrosshairEnabled then
        local chCol = (LockedTarget or SilentTarget) and C3(255, 70, 70) or cCfg.CrosshairColor
        local sz, gap = cCfg.CrosshairSize, cCfg.CrosshairGap
        if cCfg.CrosshairStyle == "Dot" then
            for i = 1, 4 do CrosshairLines[i].Visible, CrosshairOutlines[i].Visible = false, false end
            CrosshairDot.Position, CrosshairDot.Color, CrosshairDot.Visible = screenCenter, chCol, true
        else
            CrosshairDot.Visible = false
            local dirs = {
                { V2(screenCenter.X - gap - sz, screenCenter.Y), V2(screenCenter.X - gap, screenCenter.Y) },
                { V2(screenCenter.X + gap, screenCenter.Y),      V2(screenCenter.X + gap + sz, screenCenter.Y) },
                { V2(screenCenter.X, screenCenter.Y + gap),      V2(screenCenter.X, screenCenter.Y + gap + sz) },
                { V2(screenCenter.X, screenCenter.Y - gap - sz), V2(screenCenter.X, screenCenter.Y - gap) },
            }
            local count = (cCfg.CrosshairStyle == "T-Cross") and 3 or 4
            for i = 1, 4 do
                if i <= count then
                    CrosshairOutlines[i].From, CrosshairOutlines[i].To, CrosshairOutlines[i].Visible = dirs[i][1], dirs[i][2], true
                    CrosshairLines[i].From, CrosshairLines[i].To, CrosshairLines[i].Color, CrosshairLines[i].Visible = dirs[i][1], dirs[i][2], chCol, true
                else
                    CrosshairLines[i].Visible, CrosshairOutlines[i].Visible = false, false
                end
            end
        end
    else
        CrosshairDot.Visible = false
        for i = 1, 4 do CrosshairLines[i].Visible, CrosshairOutlines[i].Visible = false, false end
    end
end))

--// World & Hitbox Periodic Loop
local worldAccum = 0
Track(RunService.RenderStepped:Connect(function(dt)
    worldAccum = worldAccum + dt
    if worldAccum < 0.2 then return end
    worldAccum = 0

    if Cfg.World.Fullbright then
        pcall(function()
            Lighting.Ambient, Lighting.OutdoorAmbient = C3(185, 185, 185), C3(185, 185, 185)
            Lighting.Brightness, Lighting.GlobalShadows = 2, false
        end)
    end
    if Cfg.World.NoFog then
        pcall(function()
            Lighting.FogEnd, Lighting.FogStart = 100000, 99999
            for _, child in ipairs(Lighting:GetChildren()) do
                if child:IsA("Atmosphere") then
                    if AtmosphereBackups[child] == nil then AtmosphereBackups[child] = child.Density end
                    child.Density = 0
                end
            end
        end)
    end
    if Cfg.World.FOVOverride and Camera then Camera.FieldOfView = Cfg.World.CustomFOV end

    if Cfg.Combat.HitboxEnabled then
        local sz = Cfg.Combat.HitboxSize
        local targetPartName = Cfg.Combat.HitboxPart == "Head" and "Head" or "HumanoidRootPart"
        local function ExpandModel(mdl)
            local p = mdl:FindFirstChild(targetPartName) or mdl:FindFirstChild("FustBodyCollider") or mdl:FindFirstChildWhichIsA("BasePart")
            if p and p:IsA("BasePart") then
                if not ModifiedHitboxes[p] then
                    ModifiedHitboxes[p] = { Size = p.Size, Transparency = p.Transparency, CanCollide = p.CanCollide }
                end
                p.Size, p.Transparency, p.CanCollide = V3(sz, sz, sz), 0.65, false
            end
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and not (Cfg.Combat.TeamCheck and IsTeammate(plr)) then
                local eChar = plr.Character
                local hum = eChar and eChar:FindFirstChildOfClass("Humanoid")
                if eChar and hum and hum.Health > 0 then ExpandModel(eChar) end
            end
        end
        if Cfg.Rage.HitboxIncludeAI then
            for _, folder in ipairs({ Workspace:FindFirstChild("Npcs"), Workspace:FindFirstChild("Animals") }) do
                if folder then
                    for _, mdl in ipairs(folder:GetChildren()) do
                        local hum = mdl:FindFirstChildOfClass("Humanoid")
                        if (not hum or hum.Health > 0) and mdl:GetAttribute("Dead") ~= true then ExpandModel(mdl) end
                    end
                end
            end
        end
    elseif next(ModifiedHitboxes) ~= nil then
        RestoreHitboxes()
    end
end))

--// Rage Movement & Character Loop
Track(UIS.JumpRequest:Connect(function()
    if Cfg.Rage.InfJump then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
    end
end))

Track(RunService.Stepped:Connect(function()
    local char = LocalPlayer.Character
    if not char then return end
    if Cfg.Rage.Noclip or Cfg.Rage.FlyEnabled then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                if NoclipParts[part] == nil then NoclipParts[part] = part.CanCollide end
                part.CanCollide = false
            end
        end
    elseif next(NoclipParts) ~= nil then
        for part, origCol in pairs(NoclipParts) do
            if part and part.Parent then pcall(function() part.CanCollide = origCol end) end
        end
        NoclipParts = {}
    end
end))

local spinAngle = 0
Track(RunService.RenderStepped:Connect(function(dt)
    local rCfg = Cfg.Rage
    if rCfg.UnlockZoom then pcall(function() LocalPlayer.CameraMaxZoomDistance = 500 end) end
    local char = LocalPlayer.Character
    local _, root = CharPos(char)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (char and root and hum) then return end

    if not SavedMovement then
        OrigWalkSpeed, OrigJumpPower, SavedMovement = hum.WalkSpeed, hum.JumpPower, true
    end

    if rCfg.HighJump then
        pcall(function() hum.UseJumpPower = true; hum.JumpPower = rCfg.JumpPower end)
    elseif SavedMovement and hum.JumpPower ~= OrigJumpPower then
        pcall(function() hum.JumpPower = OrigJumpPower end)
    end

    if rCfg.FlyEnabled then
        local move, camCF = V3(0, 0, 0), Camera.CFrame
        if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + camCF.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - camCF.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + camCF.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - camCF.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then move = move + V3(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - V3(0, 1, 0) end
        pcall(function() root.AssemblyLinearVelocity = V3(0, 0, 0) end)
        if move.Magnitude > 0.01 then root.CFrame = root.CFrame + (move.Unit * rCfg.FlySpeed * dt) end
    elseif rCfg.SpeedEnabled then
        if rCfg.SpeedMode == "WalkSpeed" then
            pcall(function() hum.WalkSpeed = rCfg.SpeedValue end)
        else
            local moveDir = hum.MoveDirection
            if moveDir.Magnitude > 0.01 then
                root.CFrame = root.CFrame + (moveDir.Unit * math.max(0, rCfg.SpeedValue - 16) * dt)
            end
        end
    elseif SavedMovement and hum.WalkSpeed ~= OrigWalkSpeed then
        pcall(function() hum.WalkSpeed = OrigWalkSpeed end)
    end

    if rCfg.Spinbot and not rCfg.FlyEnabled then
        hum.AutoRotate = false
        spinAngle = (spinAngle + rCfg.SpinSpeed) % 360
        root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, rad(spinAngle), 0)
    elseif not hum.AutoRotate then
        hum.AutoRotate = true
    end
end))

--// =========================================================================
--// NEVERLOSE CS2 HVH UI ENGINE (Self-Contained, Fully Configurable)
--// =========================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name           = "DayoHub_Neverlose"
ScreenGui.ResetOnSpawn   = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent         = HostGui()

local NL = {
    Bg         = C3(10, 14, 23),
    MainBg     = C3(13, 18, 29),
    CardBg     = C3(17, 24, 39),
    CardHead   = C3(20, 28, 45),
    Border     = C3(30, 41, 59),
    ControlBg  = C3(24, 33, 52),
    HoverBg    = C3(32, 44, 68),
    Text       = C3(236, 242, 248),
    Muted      = C3(138, 154, 178),
}

local AccentSubscribers = {}
local function BindAccent(obj, prop)
    table.insert(AccentSubscribers, { obj = obj, prop = prop })
    obj[prop] = Cfg.UI.Accent
end
local function SetAccent(col)
    Cfg.UI.Accent = col
    for _, sub in ipairs(AccentSubscribers) do
        if sub.obj and sub.obj.Parent then
            pcall(function() sub.obj[sub.prop] = col end)
        end
    end
end

local UIRefreshers = {}
local function RegisterRefresher(fn)
    table.insert(UIRefreshers, fn)
end
local function RefreshAllUI()
    for _, fn in ipairs(UIRefreshers) do pcall(fn) end
end

local function Corner(parent, radPx)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radPx or 6)
    c.Parent = parent
    return c
end

local function Stroke(parent, col, thick)
    local s = Instance.new("UIStroke")
    s.Color = col or NL.Border
    s.Thickness = thick or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

--// Neverlose Watermark & Keybinds HUD
local WatermarkFrame = Instance.new("Frame")
WatermarkFrame.Size             = UDim2.fromOffset(340, 26)
WatermarkFrame.Position         = UDim2.new(1, -356, 0, 14)
WatermarkFrame.BackgroundColor3 = NL.Bg
WatermarkFrame.BorderSizePixel  = 0
WatermarkFrame.Parent           = ScreenGui
Corner(WatermarkFrame, 4)
Stroke(WatermarkFrame, NL.Border, 1)

local WMTopBar = Instance.new("Frame")
WMTopBar.Size            = UDim2.new(1, 0, 0, 2)
WMTopBar.BorderSizePixel = 0
WMTopBar.Parent          = WatermarkFrame
BindAccent(WMTopBar, "BackgroundColor3")

local WMLabel = Instance.new("TextLabel")
WMLabel.Size                   = UDim2.new(1, -14, 1, 0)
WMLabel.Position               = UDim2.fromOffset(8, 0)
WMLabel.BackgroundTransparency = 1
WMLabel.Font                   = Enum.Font.GothamBold
WMLabel.TextSize               = 12
WMLabel.TextColor3             = NL.Text
WMLabel.TextXAlignment         = Enum.TextXAlignment.Left
WMLabel.Parent                 = WatermarkFrame

local KeybindsFrame = Instance.new("Frame")
KeybindsFrame.Size             = UDim2.fromOffset(175, 28)
KeybindsFrame.Position         = UDim2.fromOffset(16, 250)
KeybindsFrame.BackgroundColor3 = NL.Bg
KeybindsFrame.BorderSizePixel  = 0
KeybindsFrame.AutomaticSize  = Enum.AutomaticSize.Y
KeybindsFrame.Parent           = ScreenGui
Corner(KeybindsFrame, 4)
Stroke(KeybindsFrame, NL.Border, 1)

local KBTopBar = Instance.new("Frame")
KBTopBar.Size            = UDim2.new(1, 0, 0, 2)
KBTopBar.BorderSizePixel = 0
KBTopBar.Parent          = KeybindsFrame
BindAccent(KBTopBar, "BackgroundColor3")

local KBHeader = Instance.new("TextLabel")
KBHeader.Size                   = UDim2.new(1, 0, 0, 22)
KBHeader.BackgroundTransparency = 1
KBHeader.Font                   = Enum.Font.GothamBold
KBHeader.TextSize               = 11
KBHeader.TextColor3             = NL.Text
KBHeader.Text                   = "KEYBINDS"
KBHeader.Parent                 = KeybindsFrame

local KBBody = Instance.new("Frame")
KBBody.Position               = UDim2.fromOffset(0, 22)
KBBody.Size                   = UDim2.new(1, 0, 0, 0)
KBBody.AutomaticSize          = Enum.AutomaticSize.Y
KBBody.BackgroundTransparency = 1
KBBody.Parent                 = KeybindsFrame
local KBList = Instance.new("UIListLayout")
KBList.Padding = UDim.new(0, 2)
KBList.Parent  = KBBody
local KBPad = Instance.new("UIPadding")
KBPad.PaddingLeft, KBPad.PaddingRight, KBPad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 6)
KBPad.Parent = KBBody

local kbAccum = 0
Track(RunService.RenderStepped:Connect(function(dt)
    kbAccum = kbAccum + dt
    if kbAccum < 0.2 then return end
    kbAccum = 0

    WatermarkFrame.Visible = Cfg.UI.Watermark
    if Cfg.UI.Watermark then
        local ping = 0
        pcall(function() ping = floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
        WMLabel.Text = string.format("NEVERLOSE  |  %s  |  %d fps  |  %d ms", LocalPlayer.Name, currentFPS, ping)
    end

    KeybindsFrame.Visible = Cfg.UI.KeybindList
    if Cfg.UI.KeybindList then
        for _, ch in ipairs(KBBody:GetChildren()) do
            if ch:IsA("TextLabel") then ch:Destroy() end
        end
        local activeBinds = {}
        if Cfg.Rage.PSilent then table.insert(activeBinds, { "pSilent", "ON" }) end
        if Cfg.Rage.AutoAim then table.insert(activeBinds, { "Auto-Aim", "ON" }) end
        if Cfg.Combat.Enabled and (AimHolding or AimToggled) then table.insert(activeBinds, { "Aimbot", Cfg.Combat.KeyMode:upper() }) end
        if Cfg.Rage.AutoFire then table.insert(activeBinds, { "Auto-Fire", "ON" }) end
        if Cfg.Rage.FlyEnabled then table.insert(activeBinds, { "Fly", "ON" }) end
        if Cfg.Rage.SpeedEnabled then table.insert(activeBinds, { "Speed", Cfg.Rage.SpeedMode:upper() }) end
        if Cfg.Rage.Spinbot then table.insert(activeBinds, { "Spinbot", "ON" }) end
        if Cfg.Rage.Noclip then table.insert(activeBinds, { "Noclip", "ON" }) end
        if Cfg.Combat.HitboxEnabled then table.insert(activeBinds, { "Hitbox", tostring(Cfg.Combat.HitboxSize) }) end
        for _, b in ipairs(activeBinds) do
            local lbl = Instance.new("TextLabel")
            lbl.Size                   = UDim2.new(1, 0, 0, 15)
            lbl.BackgroundTransparency = 1
            lbl.Font                   = Enum.Font.Gotham
            lbl.TextSize               = 11
            lbl.TextColor3             = NL.Muted
            lbl.TextXAlignment         = Enum.TextXAlignment.Left
            lbl.Text                   = string.format("%s  [%s]", b[1], b[2])
            lbl.Parent                 = KBBody
        end
        KeybindsFrame.Visible = #activeBinds > 0
    end
end))

--// Main Neverlose Window
local Main = Instance.new("Frame")
Main.Size             = UDim2.fromOffset(820, 560)
Main.Position         = UDim2.new(0.5, -410, 0.5, -280)
Main.BackgroundColor3 = NL.MainBg
Main.BorderSizePixel  = 0
Main.ClipsDescendants = true
Main.Parent           = ScreenGui
Corner(Main, 6)
Stroke(Main, NL.Border, 1)

-- Sidebar
local Sidebar = Instance.new("Frame")
Sidebar.Size             = UDim2.fromOffset(175, 560)
Sidebar.BackgroundColor3 = NL.Bg
Sidebar.BorderSizePixel  = 0
Sidebar.Parent           = Main

local SideLine = Instance.new("Frame")
SideLine.Size             = UDim2.new(0, 1, 1, 0)
SideLine.Position         = UDim2.new(1, -1, 0, 0)
SideLine.BackgroundColor3 = NL.Border
SideLine.BorderSizePixel  = 0
SideLine.Parent           = Sidebar

local Brand = Instance.new("TextLabel")
Brand.Size                   = UDim2.new(1, -16, 0, 44)
Brand.Position               = UDim2.fromOffset(14, 6)
Brand.BackgroundTransparency = 1
Brand.Font                   = Enum.Font.GothamBlack
Brand.TextSize               = 20
Brand.TextColor3             = NL.Text
Brand.TextXAlignment         = Enum.TextXAlignment.Left
Brand.Text                   = "DayoHub"
Brand.Parent                 = Sidebar

local SubBrand = Instance.new("TextLabel")
SubBrand.Size                   = UDim2.new(1, -16, 0, 14)
SubBrand.Position               = UDim2.fromOffset(14, 38)
SubBrand.BackgroundTransparency = 1
SubBrand.Font                   = Enum.Font.GothamBold
SubBrand.TextSize               = 10
SubBrand.TextXAlignment         = Enum.TextXAlignment.Left
SubBrand.Text                   = "FUST SURVIVAL  •  HVH"
SubBrand.Parent                 = Sidebar
BindAccent(SubBrand, "TextColor3")

local TabListFrame = Instance.new("ScrollingFrame")
TabListFrame.Position               = UDim2.fromOffset(8, 64)
TabListFrame.Size                   = UDim2.new(1, -16, 1, -110)
TabListFrame.BackgroundTransparency = 1
TabListFrame.ScrollBarThickness     = 0
TabListFrame.CanvasSize             = UDim2.new(0, 0, 0, 0)
TabListFrame.AutomaticCanvasSize    = Enum.AutomaticSize.Y
TabListFrame.Parent                 = Sidebar
local TabListLayout = Instance.new("UIListLayout")
TabListLayout.Padding = UDim.new(0, 4)
TabListLayout.Parent  = TabListFrame

local SideFooter = Instance.new("TextLabel")
SideFooter.Size                   = UDim2.new(1, -16, 0, 32)
SideFooter.Position               = UDim2.new(0, 12, 1, -36)
SideFooter.BackgroundTransparency = 1
SideFooter.Font                   = Enum.Font.Gotham
SideFooter.TextSize               = 11
SideFooter.TextColor3             = NL.Muted
SideFooter.TextXAlignment         = Enum.TextXAlignment.Left
SideFooter.Text                   = "User: " .. LocalPlayer.Name
SideFooter.Parent                 = Sidebar

-- Dragging Support
do
    local dragging, dragStart, startPos = false, nil, nil
    Track(Sidebar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging, dragStart, startPos = true, inp.Position, Main.Position
        end
    end))
    Track(UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end))
    Track(UIS.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = inp.Position - dragStart
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

-- Content Host
local ContentHost = Instance.new("Frame")
ContentHost.Position               = UDim2.fromOffset(176, 0)
ContentHost.Size                   = UDim2.new(1, -176, 1, 0)
ContentHost.BackgroundTransparency = 1
ContentHost.Parent                 = Main

-- Active Floating Overlay (for Dropdowns & ColorPickers)
local ActivePopup = nil
local function ClosePopup()
    if ActivePopup then pcall(function() ActivePopup:Destroy() end); ActivePopup = nil end
end

local function KeyName(k)
    if not k then return "NONE" end
    local n = tostring(k.Name or k)
    local short = { MouseButton1 = "LMB", MouseButton2 = "RMB", MouseButton3 = "MMB", LeftShift = "LSHIFT", LeftAlt = "LALT", RightShift = "RSHIFT", CapsLock = "CAPS" }
    return short[n] or n:upper()
end

--// Neverlose Component Builders
local Tabs = {}
local function CreateTab(name)
    local btn = Instance.new("TextButton")
    btn.Size             = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = NL.Bg
    btn.BorderSizePixel  = 0
    btn.AutoButtonColor  = false
    btn.Text             = ""
    btn.Parent           = TabListFrame
    Corner(btn, 5)

    local bar = Instance.new("Frame")
    bar.Size            = UDim2.fromOffset(3, 18)
    bar.Position        = UDim2.new(0, 2, 0.5, -9)
    bar.BorderSizePixel = 0
    bar.Visible         = false
    bar.Parent          = btn
    Corner(bar, 2)
    BindAccent(bar, "BackgroundColor3")

    local lbl = Instance.new("TextLabel")
    lbl.Size                   = UDim2.new(1, -18, 1, 0)
    lbl.Position               = UDim2.fromOffset(14, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font                   = Enum.Font.GothamBold
    lbl.TextSize               = 12
    lbl.TextColor3             = NL.Muted
    lbl.TextXAlignment         = Enum.TextXAlignment.Left
    lbl.Text                   = name
    lbl.Parent                 = btn

    local page = Instance.new("ScrollingFrame")
    page.Size                   = UDim2.new(1, -16, 1, -16)
    page.Position               = UDim2.fromOffset(8, 8)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness     = 3
    page.ScrollBarImageColor3   = NL.Border
    page.CanvasSize             = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize    = Enum.AutomaticSize.Y
    page.Visible                = false
    page.Parent                 = ContentHost

    local leftCol = Instance.new("Frame")
    leftCol.Size                   = UDim2.new(0.5, -5, 0, 0)
    leftCol.AutomaticSize          = Enum.AutomaticSize.Y
    leftCol.BackgroundTransparency = 1
    leftCol.Parent                 = page
    local lLayout = Instance.new("UIListLayout"); lLayout.Padding = UDim.new(0, 10); lLayout.Parent = leftCol

    local rightCol = Instance.new("Frame")
    rightCol.Size                   = UDim2.new(0.5, -5, 0, 0)
    rightCol.Position               = UDim2.new(0.5, 5, 0, 0)
    rightCol.AutomaticSize          = Enum.AutomaticSize.Y
    rightCol.BackgroundTransparency = 1
    rightCol.Parent                 = page
    local rLayout = Instance.new("UIListLayout"); rLayout.Padding = UDim.new(0, 10); rLayout.Parent = rightCol

    local tabObj = { btn = btn, bar = bar, lbl = lbl, page = page }
    table.insert(Tabs, tabObj)

    local function Select()
        ClosePopup()
        for _, t in ipairs(Tabs) do
            t.page.Visible         = false
            t.bar.Visible          = false
            t.btn.BackgroundColor3 = NL.Bg
            t.lbl.TextColor3       = NL.Muted
        end
        page.Visible         = true
        bar.Visible          = true
        btn.BackgroundColor3 = NL.CardBg
        lbl.TextColor3       = NL.Text
    end
    btn.MouseButton1Click:Connect(Select)
    if #Tabs == 1 then Select() end

    function tabObj:Group(title, side)
        local parentCol = (side == "Right") and rightCol or leftCol
        local card = Instance.new("Frame")
        card.Size             = UDim2.new(1, 0, 0, 0)
        card.AutomaticSize    = Enum.AutomaticSize.Y
        card.BackgroundColor3 = NL.CardBg
        card.BorderSizePixel  = 0
        card.Parent           = parentCol
        Corner(card, 5)
        Stroke(card, NL.Border, 1)

        local head = Instance.new("Frame")
        head.Size             = UDim2.new(1, 0, 0, 26)
        head.BackgroundColor3 = NL.CardHead
        head.BorderSizePixel  = 0
        head.Parent           = card
        Corner(head, 5)

        local headTitle = Instance.new("TextLabel")
        headTitle.Size                   = UDim2.new(1, -16, 1, 0)
        headTitle.Position               = UDim2.fromOffset(10, 0)
        headTitle.BackgroundTransparency = 1
        headTitle.Font                   = Enum.Font.GothamBold
        headTitle.TextSize               = 11
        headTitle.TextColor3             = NL.Text
        headTitle.TextXAlignment         = Enum.TextXAlignment.Left
        headTitle.Text                   = title:upper()
        headTitle.Parent                 = head

        local body = Instance.new("Frame")
        body.Position               = UDim2.fromOffset(0, 28)
        body.Size                   = UDim2.new(1, 0, 0, 0)
        body.AutomaticSize          = Enum.AutomaticSize.Y
        body.BackgroundTransparency = 1
        body.Parent                 = card
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10), UDim.new(0, 4), UDim.new(0, 10)
        pad.Parent = body
        local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 6); lay.Parent = body

        local grp = { body = body }

        function grp:Toggle(labelText, getFn, setFn)
            local row = Instance.new("Frame")
            row.Size                   = UDim2.new(1, 0, 0, 20)
            row.BackgroundTransparency = 1
            row.Parent                 = body

            local lblT = Instance.new("TextLabel")
            lblT.Size                   = UDim2.new(1, -44, 1, 0)
            lblT.BackgroundTransparency = 1
            lblT.Font                   = Enum.Font.Gotham
            lblT.TextSize               = 12
            lblT.TextColor3             = NL.Text
            lblT.TextXAlignment         = Enum.TextXAlignment.Left
            lblT.Text                   = labelText
            lblT.Parent                 = row

            local pill = Instance.new("TextButton")
            pill.Size             = UDim2.fromOffset(34, 16)
            pill.Position         = UDim2.new(1, -34, 0.5, -8)
            pill.BackgroundColor3 = NL.ControlBg
            pill.BorderSizePixel  = 0
            pill.AutoButtonColor  = false
            pill.Text             = ""
            pill.Parent           = row
            Corner(pill, 8)
            Stroke(pill, NL.Border, 1)

            local knob = Instance.new("Frame")
            knob.Size             = UDim2.fromOffset(10, 10)
            knob.Position         = UDim2.fromOffset(3, 3)
            knob.BackgroundColor3 = NL.Muted
            knob.BorderSizePixel  = 0
            knob.Parent           = pill
            Corner(knob, 5)

            local function Sync()
                local on = getFn()
                pill.BackgroundColor3 = on and Cfg.UI.Accent or NL.ControlBg
                knob.Position         = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3)
                knob.BackgroundColor3 = on and WHITE or NL.Muted
            end
            Sync()
            RegisterRefresher(Sync)

            pill.MouseButton1Click:Connect(function()
                setFn(not getFn())
                Sync()
            end)
            return row
        end

        function grp:Slider(labelText, minV, maxV, suffix, getFn, setFn)
            local box = Instance.new("Frame")
            box.Size                   = UDim2.new(1, 0, 0, 32)
            box.BackgroundTransparency = 1
            box.Parent                 = body

            local lblS = Instance.new("TextLabel")
            lblS.Size                   = UDim2.new(0.65, 0, 0, 14)
            lblS.BackgroundTransparency = 1
            lblS.Font                   = Enum.Font.Gotham
            lblS.TextSize               = 12
            lblS.TextColor3             = NL.Text
            lblS.TextXAlignment         = Enum.TextXAlignment.Left
            lblS.Text                   = labelText
            lblS.Parent                 = box

            local valLbl = Instance.new("TextLabel")
            valLbl.Size                   = UDim2.new(0.35, 0, 0, 14)
            valLbl.Position               = UDim2.new(0.65, 0, 0, 0)
            valLbl.BackgroundTransparency = 1
            valLbl.Font                   = Enum.Font.GothamBold
            valLbl.TextSize               = 11
            valLbl.TextColor3             = NL.Muted
            valLbl.TextXAlignment         = Enum.TextXAlignment.Right
            valLbl.Parent                 = box

            local track = Instance.new("TextButton")
            track.Size             = UDim2.new(1, 0, 0, 6)
            track.Position         = UDim2.fromOffset(0, 20)
            track.BackgroundColor3 = NL.ControlBg
            track.BorderSizePixel  = 0
            track.AutoButtonColor  = false
            track.Text             = ""
            track.Parent           = box
            Corner(track, 3)

            local fill = Instance.new("Frame")
            fill.Size            = UDim2.new(0, 0, 1, 0)
            fill.BorderSizePixel = 0
            fill.Parent          = track
            Corner(fill, 3)
            BindAccent(fill, "BackgroundColor3")

            local function Sync()
                local v = clamp(getFn(), minV, maxV)
                local pct = (v - minV) / math.max(maxV - minV, 1)
                fill.Size   = UDim2.new(pct, 0, 1, 0)
                valLbl.Text = tostring(v) .. (suffix or "")
            end
            Sync()
            RegisterRefresher(Sync)

            local sliding = false
            local function UpdateFromX(x)
                local pct = clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                local val = floor(minV + (maxV - minV) * pct + 0.5)
                setFn(val)
                Sync()
            end
            track.MouseButton1Down:Connect(function()
                sliding = true
                UpdateFromX(UIS:GetMouseLocation().X)
            end)
            Track(UIS.InputEnded:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then sliding = false end
            end))
            Track(UIS.InputChanged:Connect(function(inp)
                if sliding and inp.UserInputType == Enum.UserInputType.MouseMovement then
                    UpdateFromX(inp.Position.X)
                end
            end))
        end

        function grp:Dropdown(labelText, options, getFn, setFn)
            local box = Instance.new("Frame")
            box.Size                   = UDim2.new(1, 0, 0, 38)
            box.BackgroundTransparency = 1
            box.Parent                 = body

            local lblD = Instance.new("TextLabel")
            lblD.Size                   = UDim2.new(1, 0, 0, 14)
            lblD.BackgroundTransparency = 1
            lblD.Font                   = Enum.Font.Gotham
            lblD.TextSize               = 12
            lblD.TextColor3             = NL.Text
            lblD.TextXAlignment         = Enum.TextXAlignment.Left
            lblD.Text                   = labelText
            lblD.Parent                 = box

            local btnD = Instance.new("TextButton")
            btnD.Size             = UDim2.new(1, 0, 0, 20)
            btnD.Position         = UDim2.fromOffset(0, 17)
            btnD.BackgroundColor3 = NL.ControlBg
            btnD.BorderSizePixel  = 0
            btnD.AutoButtonColor  = false
            btnD.Font             = Enum.Font.Gotham
            btnD.TextSize         = 11
            btnD.TextColor3       = NL.Text
            btnD.TextXAlignment   = Enum.TextXAlignment.Left
            btnD.Parent           = box
            Corner(btnD, 4)
            Stroke(btnD, NL.Border, 1)
            local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 8); p.Parent = btnD

            local function Sync()
                btnD.Text = tostring(getFn()) .. "  ▾"
            end
            Sync()
            RegisterRefresher(Sync)

            btnD.MouseButton1Click:Connect(function()
                if ActivePopup then ClosePopup(); return end
                local pop = Instance.new("Frame")
                pop.Size             = UDim2.fromOffset(btnD.AbsoluteSize.X, math.min(#options * 22 + 6, 160))
                pop.Position         = UDim2.fromOffset(btnD.AbsolutePosition.X, btnD.AbsolutePosition.Y + 22)
                pop.BackgroundColor3 = NL.CardHead
                pop.BorderSizePixel  = 0
                pop.ZIndex           = 50
                pop.Parent           = ScreenGui
                Corner(pop, 4)
                Stroke(pop, Cfg.UI.Accent, 1)
                ActivePopup = pop

                local sf = Instance.new("ScrollingFrame")
                sf.Size                   = UDim2.new(1, 0, 1, 0)
                sf.BackgroundTransparency = 1
                sf.ScrollBarThickness     = 2
                sf.CanvasSize             = UDim2.new(0, 0, 0, 0)
                sf.AutomaticCanvasSize    = Enum.AutomaticSize.Y
                sf.ZIndex                 = 51
                sf.Parent                 = pop
                local l = Instance.new("UIListLayout"); l.Parent = sf

                for _, opt in ipairs(options) do
                    local ob = Instance.new("TextButton")
                    ob.Size                   = UDim2.new(1, 0, 0, 22)
                    ob.BackgroundTransparency = 1
                    ob.Font                   = Enum.Font.Gotham
                    ob.TextSize               = 11
                    ob.TextColor3             = (getFn() == opt) and Cfg.UI.Accent or NL.Text
                    ob.Text                   = "  " .. tostring(opt)
                    ob.TextXAlignment         = Enum.TextXAlignment.Left
                    ob.ZIndex                 = 52
                    ob.Parent                 = sf
                    ob.MouseButton1Click:Connect(function()
                        setFn(opt)
                        Sync()
                        ClosePopup()
                    end)
                end
            end)
        end

        function grp:ColorPicker(labelText, getFn, setFn)
            local row = Instance.new("Frame")
            row.Size                   = UDim2.new(1, 0, 0, 20)
            row.BackgroundTransparency = 1
            row.Parent                 = body

            local lblC = Instance.new("TextLabel")
            lblC.Size                   = UDim2.new(1, -36, 1, 0)
            lblC.BackgroundTransparency = 1
            lblC.Font                   = Enum.Font.Gotham
            lblC.TextSize               = 12
            lblC.TextColor3             = NL.Text
            lblC.TextXAlignment         = Enum.TextXAlignment.Left
            lblC.Text                   = labelText
            lblC.Parent                 = row

            local swatch = Instance.new("TextButton")
            swatch.Size            = UDim2.fromOffset(26, 14)
            swatch.Position        = UDim2.new(1, -26, 0.5, -7)
            swatch.BorderSizePixel = 0
            swatch.AutoButtonColor = false
            swatch.Text            = ""
            swatch.Parent          = row
            Corner(swatch, 3)
            Stroke(swatch, NL.Border, 1)

            local function Sync()
                swatch.BackgroundColor3 = getFn()
            end
            Sync()
            RegisterRefresher(Sync)

            swatch.MouseButton1Click:Connect(function()
                if ActivePopup then ClosePopup(); return end
                local h, s, v = Color3.toHSV(getFn())
                local pop = Instance.new("Frame")
                pop.Size             = UDim2.fromOffset(170, 120)
                pop.Position         = UDim2.fromOffset(swatch.AbsolutePosition.X - 140, swatch.AbsolutePosition.Y + 18)
                pop.BackgroundColor3 = NL.CardHead
                pop.BorderSizePixel  = 0
                pop.ZIndex           = 50
                pop.Parent           = ScreenGui
                Corner(pop, 5)
                Stroke(pop, Cfg.UI.Accent, 1)
                ActivePopup = pop

                local function MakeBar(yOff, label, initPct, onChange)
                    local t = Instance.new("TextLabel")
                    t.Size, t.Position, t.BackgroundTransparency = UDim2.fromOffset(30, 14), UDim2.fromOffset(8, yOff), 1
                    t.Font, t.TextSize, t.TextColor3, t.Text, t.ZIndex = Enum.Font.GothamBold, 10, NL.Muted, label, 51
                    t.TextXAlignment = Enum.TextXAlignment.Left
                    t.Parent = pop

                    local tr = Instance.new("TextButton")
                    tr.Size, tr.Position, tr.BackgroundColor3 = UDim2.fromOffset(115, 10), UDim2.fromOffset(44, yOff + 2), NL.ControlBg
                    tr.BorderSizePixel, tr.AutoButtonColor, tr.Text, tr.ZIndex = 0, false, "", 51
                    tr.Parent = pop; Corner(tr, 3)

                    local fl = Instance.new("Frame")
                    fl.Size, fl.BackgroundColor3, fl.BorderSizePixel, fl.ZIndex = UDim2.new(initPct, 0, 1, 0), Cfg.UI.Accent, 0, 52
                    fl.Parent = tr; Corner(fl, 3)

                    tr.MouseButton1Down:Connect(function()
                        local pct = clamp((UIS:GetMouseLocation().X - tr.AbsolutePosition.X) / 115, 0, 1)
                        fl.Size = UDim2.new(pct, 0, 1, 0)
                        onChange(pct)
                    end)
                end

                local function Apply()
                    local col = Color3.fromHSV(h, s, v)
                    setFn(col)
                    Sync()
                end
                MakeBar(14, "HUE", h, function(p) h = p; Apply() end)
                MakeBar(44, "SAT", s, function(p) s = p; Apply() end)
                MakeBar(74, "VAL", v, function(p) v = p; Apply() end)

                local closeB = Instance.new("TextButton")
                closeB.Size, closeB.Position = UDim2.fromOffset(154, 18), UDim2.fromOffset(8, 96)
                closeB.BackgroundColor3, closeB.BorderSizePixel = NL.ControlBg, 0
                closeB.Font, closeB.TextSize, closeB.TextColor3, closeB.Text, closeB.ZIndex = Enum.Font.GothamBold, 10, NL.Text, "DONE", 51
                closeB.Parent = pop; Corner(closeB, 3)
                closeB.MouseButton1Click:Connect(ClosePopup)
            end)
        end

        function grp:Keybind(labelText, getFn, setFn)
            local row = Instance.new("Frame")
            row.Size                   = UDim2.new(1, 0, 0, 20)
            row.BackgroundTransparency = 1
            row.Parent                 = body

            local lblK = Instance.new("TextLabel")
            lblK.Size                   = UDim2.new(1, -72, 1, 0)
            lblK.BackgroundTransparency = 1
            lblK.Font                   = Enum.Font.Gotham
            lblK.TextSize               = 12
            lblK.TextColor3             = NL.Text
            lblK.TextXAlignment         = Enum.TextXAlignment.Left
            lblK.Text                   = labelText
            lblK.Parent                 = row

            local kBtn = Instance.new("TextButton")
            kBtn.Size             = UDim2.fromOffset(64, 16)
            kBtn.Position         = UDim2.new(1, -64, 0.5, -8)
            kBtn.BackgroundColor3 = NL.ControlBg
            kBtn.BorderSizePixel  = 0
            kBtn.AutoButtonColor  = false
            kBtn.Font             = Enum.Font.GothamBold
            kBtn.TextSize         = 10
            kBtn.TextColor3       = NL.Text
            kBtn.Parent           = row
            Corner(kBtn, 3)
            Stroke(kBtn, NL.Border, 1)

            local function Sync()
                kBtn.Text = "[" .. KeyName(getFn()) .. "]"
            end
            Sync()
            RegisterRefresher(Sync)

            local listening = false
            kBtn.MouseButton1Click:Connect(function()
                if listening then return end
                listening = true
                kBtn.Text = "[...]"
                local conn
                conn = UIS.InputBegan:Connect(function(inp)
                    local chosen
                    if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode ~= Enum.KeyCode.Unknown then
                        chosen = inp.KeyCode
                    elseif inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.MouseButton2 or inp.UserInputType == Enum.UserInputType.MouseButton3 then
                        chosen = inp.UserInputType
                    end
                    if chosen then
                        conn:Disconnect()
                        listening = false
                        setFn(chosen)
                        Sync()
                    end
                end)
            end)
        end

        function grp:Button(labelText, onClick)
            local btn = Instance.new("TextButton")
            btn.Size             = UDim2.new(1, 0, 0, 24)
            btn.BackgroundColor3 = NL.ControlBg
            btn.BorderSizePixel  = 0
            btn.AutoButtonColor  = false
            btn.Font             = Enum.Font.GothamBold
            btn.TextSize         = 11
            btn.TextColor3       = NL.Text
            btn.Text             = labelText
            btn.Parent           = body
            Corner(btn, 4)
            Stroke(btn, NL.Border, 1)
            btn.MouseEnter:Connect(function() btn.BackgroundColor3 = NL.HoverBg end)
            btn.MouseLeave:Connect(function() btn.BackgroundColor3 = NL.ControlBg end)
            btn.MouseButton1Click:Connect(onClick)
            return btn
        end

        return grp
    end

    return tabObj
end

--// Config Serialization (JSON via writefile/readfile)
local ConfigSlot = "Rage"
local function SerializeVal(v)
    if typeof(v) == "Color3" then
        return { __c3 = { floor(v.R * 255 + 0.5), floor(v.G * 255 + 0.5), floor(v.B * 255 + 0.5) } }
    elseif typeof(v) == "EnumItem" then
        return nil
    elseif type(v) == "table" then
        local out = {}
        for k, val in pairs(v) do
            local sv = SerializeVal(val)
            if sv ~= nil then out[k] = sv end
        end
        return out
    end
    return v
end

local function ApplyLoadedTable(dst, src)
    for k, val in pairs(src) do
        if type(val) == "table" and val.__c3 then
            dst[k] = C3(val.__c3[1], val.__c3[2], val.__c3[3])
        elseif type(val) == "table" and type(dst[k]) == "table" then
            ApplyLoadedTable(dst[k], val)
        elseif dst[k] ~= nil then
            dst[k] = val
        end
    end
end

local function SaveConfig(slot)
    if not hasFS then warn("[DayoHub v3] Executor lacks writefile."); return end
    local ok, encoded = pcall(function() return HttpService:JSONEncode(SerializeVal(Cfg)) end)
    if ok and encoded then
        pcall(writefile, "DayoHub_Fust_" .. slot .. ".json", encoded)
        print("[DayoHub v3] Saved config:", slot)
    end
end

local function LoadConfig(slot)
    if not hasFS then warn("[DayoHub v3] Executor lacks readfile."); return end
    local path = "DayoHub_Fust_" .. slot .. ".json"
    if not isfile(path) then warn("[DayoHub v3] Config not found:", path); return end
    local ok, decoded = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if ok and type(decoded) == "table" then
        ApplyLoadedTable(Cfg, decoded)
        SetAccent(Cfg.UI.Accent)
        RefreshAllUI()
        print("[DayoHub v3] Loaded config:", slot)
    end
end

--// =========================================================================
--// POPULATE NEVERLOSE TABS
--// =========================================================================

-- 1. RAGEBOT TAB
local RageTab = CreateTab("RAGEBOT")
local RMain = RageTab:Group("Rage Aimbot", "Left")
RMain:Toggle("pSilent (Silent Aim)", function() return Cfg.Rage.PSilent end, function(v) Cfg.Rage.PSilent = v end)
RMain:Slider("pSilent Hit Chance", 1, 100, "%", function() return Cfg.Rage.PSilentChance end, function(v) Cfg.Rage.PSilentChance = v end)
RMain:Slider("pSilent FOV Radius", 20, 450, "px", function() return Cfg.Rage.PSilentFOV end, function(v) Cfg.Rage.PSilentFOV = v end)
RMain:Toggle("pSilent Show FOV Circle", function() return Cfg.Rage.PSilentShowFOV end, function(v) Cfg.Rage.PSilentShowFOV = v end)
RMain:ColorPicker("pSilent FOV Color", function() return Cfg.Rage.PSilentFOVColor end, function(v) Cfg.Rage.PSilentFOVColor = v end)
RMain:Toggle("Snapline To Target", function() return Cfg.Rage.PSilentSnapline end, function(v) Cfg.Rage.PSilentSnapline = v end)
RMain:Dropdown("Snapline Origin", { "Bottom", "Center", "Top", "Mouse" }, function() return Cfg.Rage.PSilentSnaplineOrigin end, function(v) Cfg.Rage.PSilentSnaplineOrigin = v end)
RMain:ColorPicker("Snapline Color", function() return Cfg.Rage.PSilentSnaplineColor end, function(v) Cfg.Rage.PSilentSnaplineColor = v end)
RMain:Toggle("Auto-Aim (Always On)", function() return Cfg.Rage.AutoAim end, function(v) Cfg.Rage.AutoAim = v end)
RMain:Toggle("360° Ignore FOV", function() return Cfg.Rage.IgnoreFOV end, function(v) Cfg.Rage.IgnoreFOV = v end)
RMain:Toggle("Instant Snap (100%)", function() return Cfg.Rage.InstantSnap end, function(v) Cfg.Rage.InstantSnap = v end)
RMain:Dropdown("Target Priority", { "Crosshair", "Closest", "LowestHP" }, function() return Cfg.Rage.TargetPriority end, function(v) Cfg.Rage.TargetPriority = v end)
RMain:Toggle("Auto-Fire When Locked", function() return Cfg.Rage.AutoFire end, function(v) Cfg.Rage.AutoFire = v end)
RMain:Slider("Auto-Fire Rate", 15, 300, "ms", function() return Cfg.Rage.AutoFireRateMs end, function(v) Cfg.Rage.AutoFireRateMs = v end)
RMain:Toggle("Hitmarker X Overlay", function() return Cfg.Rage.Hitmarker end, function(v) Cfg.Rage.Hitmarker = v end)

local RHit = RageTab:Group("Hitbox Expander", "Left")
RHit:Toggle("Enable Hitbox Expander", function() return Cfg.Combat.HitboxEnabled end, function(v) Cfg.Combat.HitboxEnabled = v; if not v then RestoreHitboxes() end end)
RHit:Dropdown("Expanded Part", { "Head", "Body" }, function() return Cfg.Combat.HitboxPart end, function(v) RestoreHitboxes(); Cfg.Combat.HitboxPart = v end)
RHit:Slider("Hitbox Size", 2, 25, " st", function() return Cfg.Combat.HitboxSize end, function(v) Cfg.Combat.HitboxSize = v end)
RHit:Toggle("Include AI in Hitbox", function() return Cfg.Rage.HitboxIncludeAI end, function(v) RestoreHitboxes(); Cfg.Rage.HitboxIncludeAI = v end)

local RMove = RageTab:Group("Movement & HvH", "Right")
RMove:Toggle("Speed Hack", function() return Cfg.Rage.SpeedEnabled end, function(v) Cfg.Rage.SpeedEnabled = v; if not v then RestoreMovement() end end)
RMove:Dropdown("Speed Mode", { "CFrame", "WalkSpeed" }, function() return Cfg.Rage.SpeedMode end, function(v) Cfg.Rage.SpeedMode = v end)
RMove:Slider("Speed Value", 16, 120, "", function() return Cfg.Rage.SpeedValue end, function(v) Cfg.Rage.SpeedValue = v end)
RMove:Toggle("Fly Hack (WASD + Space/Ctrl)", function() return Cfg.Rage.FlyEnabled end, function(v) Cfg.Rage.FlyEnabled = v end)
RMove:Slider("Fly Speed", 20, 180, "", function() return Cfg.Rage.FlySpeed end, function(v) Cfg.Rage.FlySpeed = v end)
RMove:Toggle("Infinite Jump", function() return Cfg.Rage.InfJump end, function(v) Cfg.Rage.InfJump = v end)
RMove:Toggle("High Jump", function() return Cfg.Rage.HighJump end, function(v) Cfg.Rage.HighJump = v; if not v then RestoreMovement() end end)
RMove:Slider("Jump Power", 50, 160, "", function() return Cfg.Rage.JumpPower end, function(v) Cfg.Rage.JumpPower = v end)
RMove:Toggle("Noclip", function() return Cfg.Rage.Noclip end, function(v) Cfg.Rage.Noclip = v end)
RMove:Toggle("Spinbot", function() return Cfg.Rage.Spinbot end, function(v) Cfg.Rage.Spinbot = v; if not v then RestoreMovement() end end)
RMove:Slider("Spin Speed", 5, 75, "", function() return Cfg.Rage.SpinSpeed end, function(v) Cfg.Rage.SpinSpeed = v end)
RMove:Toggle("Unlock Max Camera Zoom", function() return Cfg.Rage.UnlockZoom end, function(v) Cfg.Rage.UnlockZoom = v; if not v then pcall(function() LocalPlayer.CameraMaxZoomDistance = OrigMaxZoom end) end end)

-- 2. AIMBOT TAB
local AimTab = CreateTab("AIMBOT")
local AMain = AimTab:Group("Aimbot Settings", "Left")
AMain:Toggle("Enable Aimbot", function() return Cfg.Combat.Enabled end, function(v) Cfg.Combat.Enabled = v end)
AMain:Keybind("Aimbot Key", function() return Cfg.Combat.Keybind end, function(k) Cfg.Combat.Keybind = k; AimHolding = false; AimToggled = false end)
AMain:Dropdown("Key Mode", { "Hold", "Toggle" }, function() return Cfg.Combat.KeyMode end, function(v) Cfg.Combat.KeyMode = v; AimToggled = false end)
AMain:Dropdown("Aim Mode", { "Camera", "Mouse" }, function() return Cfg.Combat.Mode end, function(v) Cfg.Combat.Mode = v end)
AMain:Dropdown("Hit Part", { "Head", "Torso", "Closest", "Random" }, function() return Cfg.Combat.HitPart end, function(v) Cfg.Combat.HitPart = v end)
AMain:Toggle("Sticky Target Lock", function() return Cfg.Combat.StickyTarget end, function(v) Cfg.Combat.StickyTarget = v end)
AMain:Toggle("Ignore Teammates", function() return Cfg.Combat.TeamCheck end, function(v) Cfg.Combat.TeamCheck = v end)
AMain:Toggle("Wall Check", function() return Cfg.Combat.WallCheck end, function(v) Cfg.Combat.WallCheck = v end)
AMain:Toggle("Target AI (NPCs / Animals)", function() return Cfg.Combat.TargetAI end, function(v) Cfg.Combat.TargetAI = v end)
AMain:Slider("FOV Radius", 20, 450, "px", function() return Cfg.Combat.FOV end, function(v) Cfg.Combat.FOV = v end)
AMain:Slider("Smoothness", 2, 100, "%", function() return Cfg.Combat.Smoothness end, function(v) Cfg.Combat.Smoothness = v end)
AMain:Slider("Max Distance", 50, 2000, "m", function() return Cfg.Combat.MaxDistance end, function(v) Cfg.Combat.MaxDistance = v end)

local ABall = AimTab:Group("Ballistics & Visuals", "Right")
ABall:Toggle("Iterative Prediction", function() return Cfg.Combat.Prediction end, function(v) Cfg.Combat.Prediction = v end)
ABall:Slider("Prediction Scale (%)", 20, 180, "%", function() return floor(Cfg.Combat.PredictionScale * 100) end, function(v) Cfg.Combat.PredictionScale = v / 100 end)
ABall:Toggle("Bullet Drop Compensation", function() return Cfg.Combat.BulletDropCompensation end, function(v) Cfg.Combat.BulletDropCompensation = v end)
ABall:Toggle("Recoil Compensation", function() return Cfg.Combat.RecoilCompensation end, function(v) Cfg.Combat.RecoilCompensation = v end)
ABall:Toggle("Show FOV Circle", function() return Cfg.Combat.ShowFOV end, function(v) Cfg.Combat.ShowFOV = v end)
ABall:ColorPicker("FOV Color", function() return Cfg.Combat.FOVColor end, function(v) Cfg.Combat.FOVColor = v end)
ABall:Toggle("Show Target Line", function() return Cfg.Combat.ShowTargetLine end, function(v) Cfg.Combat.ShowTargetLine = v end)
ABall:Toggle("Show Target HUD", function() return Cfg.Combat.ShowTargetHUD end, function(v) Cfg.Combat.ShowTargetHUD = v end)

local ATrig = AimTab:Group("Triggerbot & Crosshair", "Right")
ATrig:Toggle("Enable Triggerbot", function() return Cfg.Combat.TriggerEnabled end, function(v) Cfg.Combat.TriggerEnabled = v end)
ATrig:Slider("Trigger Delay", 0, 250, "ms", function() return Cfg.Combat.TriggerDelayMs end, function(v) Cfg.Combat.TriggerDelayMs = v end)
ATrig:Slider("Trigger Distance", 25, 1000, "m", function() return Cfg.Combat.TriggerMaxDistance end, function(v) Cfg.Combat.TriggerMaxDistance = v end)
ATrig:Toggle("Custom Crosshair", function() return Cfg.Combat.CrosshairEnabled end, function(v) Cfg.Combat.CrosshairEnabled = v end)
ATrig:Dropdown("Crosshair Style", { "Cross", "T-Cross", "Dot" }, function() return Cfg.Combat.CrosshairStyle end, function(v) Cfg.Combat.CrosshairStyle = v end)
ATrig:Slider("Crosshair Size", 3, 24, "px", function() return Cfg.Combat.CrosshairSize end, function(v) Cfg.Combat.CrosshairSize = v end)
ATrig:Slider("Crosshair Gap", 0, 16, "px", function() return Cfg.Combat.CrosshairGap end, function(v) Cfg.Combat.CrosshairGap = v end)
ATrig:ColorPicker("Crosshair Color", function() return Cfg.Combat.CrosshairColor end, function(v) Cfg.Combat.CrosshairColor = v end)

-- 3. PLAYERS TAB
local PlrTab = CreateTab("PLAYERS")
local PMain = PlrTab:Group("Player ESP", "Left")
PMain:Toggle("Enable Player ESP", function() return Cfg.Players.Enabled end, function(v) Cfg.Players.Enabled = v end)
PMain:Slider("Max Distance (0 = inf)", 0, 3000, "m", function() return Cfg.Players.MaxDistance end, function(v) Cfg.Players.MaxDistance = v end)
PMain:Slider("Font Size", 8, 24, "px", function() return Cfg.Players.FontSize end, function(v) Cfg.Players.FontSize = v end)
PMain:Dropdown("Box Style", { "Corner", "Full", "Off" }, function() return Cfg.Players.BoxStyle end, function(v) Cfg.Players.BoxStyle = v end)
PMain:Toggle("Box Fill", function() return Cfg.Players.BoxFill end, function(v) Cfg.Players.BoxFill = v end)
PMain:Toggle("Name", function() return Cfg.Players.Name end, function(v) Cfg.Players.Name = v end)
PMain:Toggle("Distance", function() return Cfg.Players.Distance end, function(v) Cfg.Players.Distance = v end)
PMain:Toggle("Weapon", function() return Cfg.Players.Weapon end, function(v) Cfg.Players.Weapon = v end)
PMain:Toggle("Health Bar", function() return Cfg.Players.HealthBar end, function(v) Cfg.Players.HealthBar = v end)
PMain:Toggle("Health Text", function() return Cfg.Players.HealthText end, function(v) Cfg.Players.HealthText = v end)
PMain:Toggle("Skeleton ESP", function() return Cfg.Players.Skeleton end, function(v) Cfg.Players.Skeleton = v end)
PMain:Toggle("Snaplines", function() return Cfg.Players.Snapline end, function(v) Cfg.Players.Snapline = v end)
PMain:Dropdown("Snapline Origin", { "Bottom", "Center", "Top", "Mouse" }, function() return Cfg.Players.SnaplineOrigin end, function(v) Cfg.Players.SnaplineOrigin = v end)
PMain:Toggle("Look Direction Line", function() return Cfg.Players.LookLine end, function(v) Cfg.Players.LookLine = v end)
PMain:Toggle("Off-Screen Arrows", function() return Cfg.Players.OffscreenArrows end, function(v) Cfg.Players.OffscreenArrows = v end)
PMain:Slider("Arrow Radius", 100, 450, "px", function() return Cfg.Players.ArrowRadius end, function(v) Cfg.Players.ArrowRadius = v end)
PMain:Toggle("Chams", function() return Cfg.Players.Chams end, function(v) Cfg.Players.Chams = v end)
PMain:Toggle("RGB ESP", function() return Cfg.Players.RGB end, function(v) Cfg.Players.RGB = v end)

local PTeam = PlrTab:Group("Teammates & Whitelist", "Right")
PTeam:Toggle("Ignore Teammates (Auto)", function() return Cfg.Players.TeamCheck end, function(v) Cfg.Players.TeamCheck = v end)
PTeam:Toggle("Show Teammates on ESP", function() return Cfg.Players.ShowTeammates end, function(v) Cfg.Players.ShowTeammates = v end)
PTeam:Toggle("Hide Whitelisted on ESP", function() return Cfg.Players.HideWhitelistedESP end, function(v) Cfg.Players.HideWhitelistedESP = v end)
PTeam:ColorPicker("Team Color", function() return Cfg.Players.TeamColor end, function(v) Cfg.Players.TeamColor = v end)

local WhitelistRows = {}
local function RebuildWhitelistUI()
    for _, r in ipairs(WhitelistRows) do pcall(function() r:Destroy() end) end
    WhitelistRows = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local row = PTeam:Toggle("Ignore: " .. plr.Name, function() return Whitelist[plr.Name] == true end, function(v) Whitelist[plr.Name] = v or nil end)
            table.insert(WhitelistRows, row)
        end
    end
end
PTeam:Button("Refresh Player List", RebuildWhitelistUI)
RebuildWhitelistUI()

local PCol = PlrTab:Group("Player Colors & Sleepers", "Right")
PCol:ColorPicker("Box Color", function() return Cfg.Players.BoxColor end, function(v) Cfg.Players.BoxColor = v end)
PCol:ColorPicker("Target Highlight", function() return Cfg.Players.TargetColor end, function(v) Cfg.Players.TargetColor = v end)
PCol:ColorPicker("Name Color", function() return Cfg.Players.NameColor end, function(v) Cfg.Players.NameColor = v end)
PCol:ColorPicker("Weapon Color", function() return Cfg.Players.WeaponColor end, function(v) Cfg.Players.WeaponColor = v end)
PCol:ColorPicker("Skeleton Color", function() return Cfg.Players.SkeletonColor end, function(v) Cfg.Players.SkeletonColor = v end)
PCol:ColorPicker("Cham Color", function() return Cfg.Players.ChamColor end, function(v) Cfg.Players.ChamColor = v end)
PCol:Toggle("Sleeper ESP", function() return Cfg.Players.SleeperEnabled end, function(v) Cfg.Players.SleeperEnabled = v end)
PCol:ColorPicker("Sleeper Color", function() return Cfg.Players.SleeperColor end, function(v) Cfg.Players.SleeperColor = v end)

-- 4. AI TAB
local AITab = CreateTab("AI / ENEMIES")
local AIMain = AITab:Group("AI ESP", "Left")
AIMain:Toggle("Enable AI ESP", function() return Cfg.AI.Enabled end, function(v) Cfg.AI.Enabled = v end)
AIMain:Slider("Max Distance (0 = inf)", 0, 3000, "m", function() return Cfg.AI.MaxDistance end, function(v) Cfg.AI.MaxDistance = v end)
AIMain:Slider("Font Size", 8, 24, "px", function() return Cfg.AI.FontSize end, function(v) Cfg.AI.FontSize = v end)
AIMain:Dropdown("Box Style", { "Corner", "Full", "Off" }, function() return Cfg.AI.BoxStyle end, function(v) Cfg.AI.BoxStyle = v end)
AIMain:Toggle("Name", function() return Cfg.AI.Name end, function(v) Cfg.AI.Name = v end)
AIMain:Toggle("Distance", function() return Cfg.AI.Distance end, function(v) Cfg.AI.Distance = v end)
AIMain:Toggle("Weapon", function() return Cfg.AI.Weapon end, function(v) Cfg.AI.Weapon = v end)
AIMain:Toggle("Health Bar", function() return Cfg.AI.HealthBar end, function(v) Cfg.AI.HealthBar = v end)
AIMain:Toggle("Skeleton ESP", function() return Cfg.AI.Skeleton end, function(v) Cfg.AI.Skeleton = v end)
AIMain:Toggle("Chams", function() return Cfg.AI.Chams end, function(v) Cfg.AI.Chams = v end)
AIMain:Toggle("RGB ESP", function() return Cfg.AI.RGB end, function(v) Cfg.AI.RGB = v end)

local AIFilt = AITab:Group("Filters & Colors", "Right")
AIFilt:Toggle("Guards", function() return Cfg.AI.FilterGuards end, function(v) Cfg.AI.FilterGuards = v end)
AIFilt:Toggle("Scavengers", function() return Cfg.AI.FilterScavengers end, function(v) Cfg.AI.FilterScavengers = v end)
AIFilt:Toggle("Animals", function() return Cfg.AI.FilterAnimals end, function(v) Cfg.AI.FilterAnimals = v end)
AIFilt:ColorPicker("AI Color", function() return Cfg.AI.Color end, function(v) Cfg.AI.Color = v end)
AIFilt:ColorPicker("Weapon Color", function() return Cfg.AI.WeaponColor end, function(v) Cfg.AI.WeaponColor = v end)

-- 5. LOOT / RESOURCES TAB
local ResTab = CreateTab("LOOT & FARM")
local ResM = ResTab:Group("Master Settings", "Left")
ResM:Toggle("Enable Resource ESP", function() return Cfg.Resources.Master end, function(v) Cfg.Resources.Master = v end)
ResM:Slider("Max Distance", 100, 3000, "m", function() return Cfg.Resources.MaxDistance end, function(v) Cfg.Resources.MaxDistance = v end)
ResM:Slider("Font Size", 8, 24, "px", function() return Cfg.Resources.FontSize end, function(v) Cfg.Resources.FontSize = v end)
ResM:Dropdown("Box Style", { "Corner", "Full", "Off" }, function() return Cfg.Resources.BoxStyle end, function(v) Cfg.Resources.BoxStyle = v end)
ResM:Toggle("Name", function() return Cfg.Resources.Name end, function(v) Cfg.Resources.Name = v end)
ResM:Toggle("Distance", function() return Cfg.Resources.Distance end, function(v) Cfg.Resources.Distance = v end)
ResM:Toggle("Chams", function() return Cfg.Resources.Chams end, function(v) Cfg.Resources.Chams = v end)

local ResN = ResTab:Group("Nodes & Loot", "Left")
ResN:Toggle("Sulfur Node", function() return Cfg.Resources.ShowSulfurNode end, function(v) Cfg.Resources.ShowSulfurNode = v end)
ResN:Toggle("Metal Node", function() return Cfg.Resources.ShowMetalNode end, function(v) Cfg.Resources.ShowMetalNode = v end)
ResN:Toggle("Stone Node", function() return Cfg.Resources.ShowStoneNode end, function(v) Cfg.Resources.ShowStoneNode = v end)
ResN:Toggle("Tree (Wood)", function() return Cfg.Resources.ShowTree end, function(v) Cfg.Resources.ShowTree = v end)
ResN:Toggle("Loot Crate", function() return Cfg.Resources.ShowLootCrate end, function(v) Cfg.Resources.ShowLootCrate = v end)
ResN:Toggle("Loot Barrel", function() return Cfg.Resources.ShowLootBarrel end, function(v) Cfg.Resources.ShowLootBarrel = v end)
ResN:Toggle("Military Crate", function() return Cfg.Resources.ShowMilitaryCrate end, function(v) Cfg.Resources.ShowMilitaryCrate = v end)
ResN:Toggle("Airdrops", function() return Cfg.Resources.ShowAirdrops end, function(v) Cfg.Resources.ShowAirdrops = v end)

local ResP = ResTab:Group("Pickups & Dropped Items", "Right")
ResP:Toggle("Hemp", function() return Cfg.Resources.ShowHemp end, function(v) Cfg.Resources.ShowHemp = v end)
ResP:Toggle("Mushroom", function() return Cfg.Resources.ShowMushroom end, function(v) Cfg.Resources.ShowMushroom = v end)
ResP:Toggle("Wood Pile", function() return Cfg.Resources.ShowWoodPile end, function(v) Cfg.Resources.ShowWoodPile = v end)
ResP:Toggle("Stone Pile", function() return Cfg.Resources.ShowStonePile end, function(v) Cfg.Resources.ShowStonePile = v end)
ResP:Toggle("Sulfur Ore", function() return Cfg.Resources.ShowSulfurOrePile end, function(v) Cfg.Resources.ShowSulfurOrePile = v end)
ResP:Toggle("Metal Ore", function() return Cfg.Resources.ShowMetalOrePile end, function(v) Cfg.Resources.ShowMetalOrePile = v end)
ResP:Toggle("Berry Bush", function() return Cfg.Resources.ShowBerryBush end, function(v) Cfg.Resources.ShowBerryBush = v end)
ResP:Toggle("Carrot Plant", function() return Cfg.Resources.ShowCarrotPlant end, function(v) Cfg.Resources.ShowCarrotPlant = v end)
ResP:Toggle("Potato Plant", function() return Cfg.Resources.ShowPotatoPlant end, function(v) Cfg.Resources.ShowPotatoPlant = v end)
ResP:Toggle("Dropped Item ESP", function() return Cfg.Resources.ShowDrops end, function(v) Cfg.Resources.ShowDrops = v end)
ResP:Dropdown("Drop Filter", { "All", "Resources", "Guns/Ammo", "Armor", "Tools", "Food", "Other" }, function() return Cfg.Resources.DropFilter end, function(v) Cfg.Resources.DropFilter = v end)

-- 6. WORLD & CONFIG TAB
local CfgTab = CreateTab("CONFIG & WORLD")
local WEnv = CfgTab:Group("Environment & Radar", "Left")
WEnv:Toggle("Fullbright", function() return Cfg.World.Fullbright end, function(v) Cfg.World.Fullbright = v; if not v then RestoreLighting() end end)
WEnv:Toggle("No Fog", function() return Cfg.World.NoFog end, function(v) Cfg.World.NoFog = v; if not v then RestoreFog() end end)
WEnv:Toggle("Override Camera FOV", function() return Cfg.World.FOVOverride end, function(v) Cfg.World.FOVOverride = v; if not v and Camera then Camera.FieldOfView = OrigFOV end end)
WEnv:Slider("Camera FOV", 60, 120, "°", function() return Cfg.World.CustomFOV end, function(v) Cfg.World.CustomFOV = v end)
WEnv:Toggle("2D Corner Radar", function() return Cfg.World.RadarEnabled end, function(v) Cfg.World.RadarEnabled = v end)
WEnv:Slider("Radar Size", 100, 260, "px", function() return Cfg.World.RadarSize end, function(v) Cfg.World.RadarSize = v end)
WEnv:Slider("Radar Range", 100, 1000, "m", function() return Cfg.World.RadarRange end, function(v) Cfg.World.RadarRange = v end)
WEnv:Toggle("Enemy Proximity Alert", function() return Cfg.World.ProximityAlert end, function(v) Cfg.World.ProximityAlert = v end)
WEnv:Slider("Alert Distance", 30, 500, "m", function() return Cfg.World.AlertDistance end, function(v) Cfg.World.AlertDistance = v end)

local CfgSys = CfgTab:Group("Menu & Configs", "Right")
CfgSys:Keybind("Menu Toggle Key", function() return Cfg.UI.MenuKey end, function(k) Cfg.UI.MenuKey = k end)
CfgSys:ColorPicker("Neverlose Accent", function() return Cfg.UI.Accent end, function(col) SetAccent(col) end)
CfgSys:Toggle("Show Watermark", function() return Cfg.UI.Watermark end, function(v) Cfg.UI.Watermark = v end)
CfgSys:Toggle("Show Keybinds List", function() return Cfg.UI.KeybindList end, function(v) Cfg.UI.KeybindList = v end)
CfgSys:Dropdown("Config Slot", { "Rage", "Legit", "HvH", "Farm" }, function() return ConfigSlot end, function(v) ConfigSlot = v end)
CfgSys:Button("Save Config", function() SaveConfig(ConfigSlot) end)
CfgSys:Button("Load Config", function() LoadConfig(ConfigSlot) end)
CfgSys:Button("Unload Cheat", function() if genv.__DayoHubUnload then task.defer(genv.__DayoHubUnload) end end)

-- Menu Toggle Keybind
Track(UIS.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if InputMatches(inp, Cfg.UI.MenuKey) then
        Main.Visible = not Main.Visible
        if not Main.Visible then ClosePopup() end
    end
end))

--// Clean Unload
local Unloaded = false
local function Unload()
    if Unloaded then return end
    Unloaded = true
    Cfg.Rage.PSilent = false
    SilentTarget = nil

    if canHookMeta then
        pcall(function()
            if OldNamecall then hookmetamethod(game, "__namecall", OldNamecall) end
            if OldIndex then hookmetamethod(game, "__index", OldIndex) end
        end)
    end

    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    Connections = {}

    if triggerHeld and hasMouse1 then pcall(mouse1release) end

    RestoreHitboxes()
    RestoreMovement()
    RestoreLighting()
    RestoreFog()
    if Camera then pcall(function() Camera.FieldOfView = OrigFOV end) end

    for _, map in ipairs({ ResourceDraws, PlayerDraws, SleeperDraws, AIDraws }) do
        for _, d in pairs(map) do DestroyDraw(d) end
    end

    local singleDraws = {
        FOVCircle, PSilentFOVCircle, TargetLine, TargetSnapline, TargetSnaplineOutline, TargetHUD, AlertText,
        RadarBG, RadarBorder, RadarCrossH, RadarCrossV, RadarSelf, CrosshairDot,
    }
    for _, obj in ipairs(singleDraws) do pcall(function() obj:Remove() end) end
    for _, list in ipairs({ OffscreenArrows, RadarDots, CrosshairLines, CrosshairOutlines, HitmarkerLines }) do
        for _, obj in ipairs(list) do pcall(function() obj:Remove() end) end
    end

    pcall(function() ChamsFolder:Destroy() end)
    pcall(function() ScreenGui:Destroy() end)
    if genv.__DayoHubUnload == Unload then genv.__DayoHubUnload = nil end
    print("[DayoHub v3] Unloaded cleanly.")
end
genv.__DayoHubUnload = Unload

print("[DayoHub v3] Neverlose Edition loaded successfully.")