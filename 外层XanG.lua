local XaiG = loadstring(game:HttpGet("https://raw.githubusercontent.com/mdhn2013/roblox-script/refs/heads/main/XaiG.lua"))()
if not XaiG then error("Critical file error") end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LP = Players.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")
local CoreGui = game:GetService("CoreGui")

local Window = XaiG.Window({
    name = "👑Xain01.gg",
    subtitle = "Criminal Simulator",
    configName = "game05_game",
    folded = true,
})

local function scriptEnv()
    if type(getgenv) == "function" then
        local ok, e = pcall(getgenv)
        if ok and type(e) == "table" then return e end
    end
    if type(_G) == "table" then return _G end
    return nil
end

local function clearLoadedFlag()
    local e = scriptEnv()
    if e then e.XaiGLoaded = false end
end

do
    local rawDestroy = Window.Destroy
    Window.Destroy = function(self, ...)
        clearLoadedFlag()
        return rawDestroy(self, ...)
    end
    local rawShutdown = Window.Core and Window.Core.Shutdown
    if type(rawShutdown) == "function" then
        local core = Window.Core
        core.Shutdown = function(c, ...)
            clearLoadedFlag()
            return rawShutdown(c, ...)
        end
    end
end

Window:CreateApp({ name = "How to use", icon = "🎈" })
Window:CreateApp({ name = "ESP Item", icon = "💰" })
Window:CreateApp({ name = "ESP NPC", icon = "🕶️" })
Window:CreateApp({ name = "Power Up", icon = "⭐" })
Window:CreateApp({ name = "Hotkey", icon = "🕹️" })

local Shared = {
    contexts = {},
    actions = {},
    setters = {},
    masterESP = true,
    gunShot = nil,
    gunFire = nil,
    aimAvailable = false,
    aimActive = false,
    aimTarget = nil,
    aimPos = nil,
}










local HL_BUDGET = 31


local NPC_HL_SHARE = 31
local VISIBLE_BUDGET = 200

Shared.arbiter = {
    cap = HL_BUDGET,
    frame = 0,
    used = 0,
    lastFrame = 0,
    share = {},
}

function Shared.arbiter.beginFrame()
    if Shared.arbiter.lastFrame ~= Shared.arbiter.frame then
        Shared.arbiter.lastFrame = Shared.arbiter.frame
        Shared.arbiter.used = 0
        table.clear(Shared.arbiter.share)
    end
end


function Shared.arbiter.claim(who, quota)
    Shared.arbiter.beginFrame()
    if Shared.arbiter.used >= Shared.arbiter.cap then return false end
    if who then
        local n = Shared.arbiter.share[who] or 0
        if quota and n >= quota then return false end
        Shared.arbiter.share[who] = n + 1
    end
    Shared.arbiter.used = Shared.arbiter.used + 1
    return true
end

RunService.Heartbeat:Connect(function()
    Shared.arbiter.frame = Shared.arbiter.frame + 1
    Shared.arbiter.lastFrame = Shared.arbiter.frame
    Shared.arbiter.used = 0
end)



function Shared.actions.setMaster(v)
    v = v == true
    Shared.masterESP = v
    local pctx = Shared.contexts.power
    if pctx and pctx.state then
        pctx.state.power_master = v
        pctx:Set("master", v)
    else
        pcall(function()
            Window.Core:_setStored("Game05.PowerUp", "master", v)
            Window.Core:_queueSave()
        end)
    end
end


do
    local ok, stored = pcall(function()
        return Window.Core.Store:Get("Game05.PowerUp").master
    end)
    if ok and (stored == true or stored == false) then
        Shared.masterESP = stored
    end
end




Shared.actions.espItem = function()
    Shared.actions.setMaster(not Shared.masterESP)
end

Shared.actions.minimize = function()
    if Window.Device and not Window.Device.Destroyed then
        Window.Device:Minimize()
    end
end

local function overlayGui(name)
    local gui = Instance.new("ScreenGui")
    gui.Name = name
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 2147483646
    local placed = false
    pcall(function()
        gui.Parent = CoreGui
        placed = (gui.Parent == CoreGui)
    end)
    if not placed then
        local ok, h = pcall(function() return gethui and gethui() end)
        if ok and h then
            pcall(function() gui.Parent = h; placed = true end)
        end
    end
    if not placed then
        gui.Parent = PG
    end
    return gui
end

local PALETTE = {
    Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 190, 70),
    Color3.fromRGB(120, 255, 140), Color3.fromRGB(90, 200, 255),
    Color3.fromRGB(190, 130, 255), Color3.fromRGB(255, 130, 220),
    Color3.fromRGB(255, 255, 255),
}
local function hashColor(k)
    local n = 0
    for i = 1, #k do n = (n * 31 + string.byte(k, i)) % 1000003 end
    return PALETTE[n % #PALETTE + 1]
end
local function money(n)
    return "$" .. tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local CARDS = { CreditCard = true, GiftCard = true }
local STASH_KINDS = {
    MedKit = true, BananaPeel = true, Package = true, ACGas = true, SpikeStrip = true,
    Jammer = true, TruckKey = true, HeliKeys = true, DesertMap = true, SprayCan = true,
    Sponge = true, EmptyCan = true, Tool = true,
}
local function itemInfo(model)
    local kind = model:GetAttribute("Kind")
    if CARDS[kind] then
        local dn = model:GetAttribute("DisplayName")
        if not dn or dn == "" then dn = kind end
        return "card:" .. dn, dn, true
    end
    local name = kind
    if not name or name == "" then name = model:GetAttribute("Template") end
    if not name or name == "" then name = model.Name end
    return "kind:" .. name, name, false
end
local function itemValue(model, card)
    if card then return math.huge end
    local v = model:GetAttribute("Value")
    if typeof(v) == "number" and v > 0 then return v end
    local fv = model:GetAttribute("FreeValue")
    if typeof(fv) == "number" and fv > 0 then return fv end
    return 0
end
local function stashable(m)
    local f = m:GetAttribute("Stashable")
    if f ~= nil then return f == true end
    local kind = m:GetAttribute("Kind")
    if kind == "Tool" then return true end
    if STASH_KINDS[kind] == true then return true end
    if CARDS[kind] then return true end
    local w = m:GetAttribute("Weight") or 1
    if typeof(w) ~= "number" then w = 1 end
    if w >= 2 then return false end
    local v = m:GetAttribute("Value") or 0
    local fv = m:GetAttribute("FreeValue") or 0
    if (typeof(v) == "number" and v > 0) or (typeof(fv) == "number" and fv > 0) then
        return true
    end
    return false
end

local NPC_COLORS = {
    Npc = Color3.fromRGB(140, 255, 160),
    Cop = Color3.fromRGB(90, 170, 255),
    Guard = Color3.fromRGB(255, 170, 70),
    Dog = Color3.fromRGB(255, 130, 220),
}
local function npcBody(m)
    local hrp = m:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:IsA("BasePart") then return hrp end
    local head = m:FindFirstChild("Head")
    if head and head:IsA("BasePart") then return head end
    return m.PrimaryPart
end
local function npcDead(m)
    if m:GetAttribute("Pose") == "Out" then return true end
    local hum = m:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health <= 0
end
local function npcKnocked(m)
    local untilAt = m:GetAttribute("KnockedOutUntil")
    if untilAt == nil then return false end
    if typeof(untilAt) ~= "number" then return true end
    return untilAt > workspace:GetServerTimeNow()
end


Window:CreateFeature({
    name = "Game05.HowToUse",
    targetApp = "How to use",
    config = {},
    checker = function(ctx) return true end,
    init = function(ctx)
        ctx.state = {}

        local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

        local mouseKey = "M"
        local ok, stored = pcall(function()
            return Window.Core.Store:Get("Game05.Hotkey").hk_mouse
        end)
        if ok and type(stored) == "string" and stored ~= "" then
            mouseKey = stored
        end
        local render = {
            { kind = "section", label = "HOW TO USE" },
        }
        if not IS_TOUCH then
            table.insert(render, {
                kind = "label",
                label = "Press " .. mouseKey .. " for mouse on/off.",
            })
        end
        table.insert(render, {
            kind = "label",
            label = "The rest are easy to learn.",
        })
        ctx.render = render
    end,
    unload = function(ctx) end,
})


Window:CreateFeature({
    name = "Game05.NpcESP",
    targetApp = "ESP NPC",
    config = {
        enabled = true,
        range = 300,
        lineOfSight = true,
        showDistance = false,
        tagNpc = true,
        tagCop = true,
        tagGuard = true,
        tagDog = true,
    },
    checker = function(ctx) return true end,
    init = function(ctx)
        Shared.contexts.npc = ctx

        ctx.state = {
            enabled = ctx.config.enabled ~= false,
            range = tonumber(ctx.config.range) or 300,
            lineOfSight = ctx.config.lineOfSight ~= false,
            showDistance = ctx.config.showDistance == true,
            tagNpc = ctx.config.tagNpc ~= false,
            tagCop = ctx.config.tagCop ~= false,
            tagGuard = ctx.config.tagGuard ~= false,
            tagDog = ctx.config.tagDog ~= false,
        }

        local function tagOn(tag)
            if tag == "Npc" then return ctx.state.tagNpc end
            if tag == "Cop" then return ctx.state.tagCop end
            if tag == "Guard" then return ctx.state.tagGuard end
            if tag == "Dog" then return ctx.state.tagDog end
            return false
        end

        local npcGui = overlayGui("XaiGNpcGui")
        ctx:Track(npcGui)

        local lineLayer = Instance.new("Frame")
        lineLayer.Name = "XaiGNpcLines"
        lineLayer.Size = UDim2.fromScale(1, 1)
        lineLayer.BackgroundTransparency = 1
        lineLayer.BorderSizePixel = 0
        lineLayer.Active = false
        lineLayer.ZIndex = 1
        lineLayer.Parent = npcGui
        ctx:Track(lineLayer)

        local npcESPData = {}
        ctx._npcESPData = npcESPData

        local function buildNpcESP(m, tag, part)
            local col = NPC_COLORS[tag] or Color3.new(1, 1, 1)
            local head = m:FindFirstChild("Head")
            if not (head and head:IsA("BasePart")) then head = part end

            local hl = Instance.new("Highlight")
            hl.Name = "XaiGNpcHL"
            hl.Adornee = m
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillColor = col
            hl.OutlineColor = col
            hl.FillTransparency = 0.75
            hl.OutlineTransparency = 0
            hl.Enabled = true




            hl.Parent = npcGui







            local bg = Instance.new("BillboardGui")
            bg.Name = "XaiGNpcTag"
            bg.Adornee = part
            bg.Size = UDim2.fromOffset(56, 18)
            bg.StudsOffset = Vector3.new(0, 3.2, 0)
            bg.AlwaysOnTop = true
            bg.LightInfluence = 0
            bg.MaxDistance = 0
            bg.Enabled = false
            bg.Parent = part

            local txt = Instance.new("TextLabel")
            txt.Size = UDim2.fromScale(1, 1)
            txt.Position = UDim2.fromOffset(0, 0)
            txt.BackgroundTransparency = 1
            txt.Font = Enum.Font.GothamBold
            txt.Text = ""
            txt.TextScaled = true
            txt.TextColor3 = col
            txt.TextStrokeColor3 = Color3.new(0, 0, 0)
            txt.TextStrokeTransparency = 0.2
            txt.Parent = bg

            local seg = Instance.new("Frame")
            seg.Name = "XaiGNpcLine"
            seg.AnchorPoint = Vector2.new(0.5, 0.5)
            seg.Size = UDim2.fromOffset(1, 1)
            seg.BackgroundColor3 = col
            seg.BackgroundTransparency = 0.3
            seg.BorderSizePixel = 0
            seg.Visible = false
            seg.ZIndex = 1
            seg.Parent = lineLayer

            return {
                hl = hl, bg = bg, txt = txt, line = seg,
                model = m, tag = tag, part = part, head = head,
                visible = false,
            }
        end

        local function destroyNpcESP(m)
            local rec = npcESPData[m]
            if not rec then return end
            pcall(function() rec.hl:Destroy() end)
            pcall(function() rec.bg:Destroy() end)
            pcall(function() rec.line:Destroy() end)
            if rec.rig then
                for _, f in ipairs(rec.rig) do pcall(function() f:Destroy() end) end
                rec.rig = nil
            end
            npcESPData[m] = nil
        end



        local npcVisInterval = 0.2
        local npcVisNext = 0
        local RIG_LINKS = {
            { "Head", "UpperTorso" }, { "Head", "Torso" },
            { "UpperTorso", "LowerTorso" }, { "UpperTorso", "Torso" },
            { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" },
            { "LeftLowerArm", "LeftHand" }, { "UpperTorso", "RightUpperArm" },
            { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
            { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" },
            { "LeftLowerLeg", "LeftFoot" }, { "LowerTorso", "RightUpperLeg" },
            { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
            { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
            { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
        }

        local function rigFor(rec)
            if rec.rig then return rec.rig end
            local col = NPC_COLORS[rec.tag] or Color3.new(1, 1, 1)
            local rig = {}
            for k = 1, #RIG_LINKS do
                local f = Instance.new("Frame")
                f.Name = "XaiGNpcBone"
                f.AnchorPoint = Vector2.new(0.5, 0.5)
                f.Size = UDim2.fromOffset(1, 2)
                f.BackgroundColor3 = col
                f.BackgroundTransparency = 0.25
                f.BorderSizePixel = 0
                f.Visible = false
                f.ZIndex = 2
                f.Parent = lineLayer
                rig[k] = f
            end
            rec.rig = rig
            return rig
        end

        local function hideRig(rec)
            if not rec.rig then return end
            for _, f in ipairs(rec.rig) do
                if f.Visible then f.Visible = false end
            end
        end

        local function drawRig(rec, cam)
            local m = rec.model
            if not (m and m.Parent and cam) then return end
            local rig = rec.rig or rigFor(rec)
            for k = 1, #RIG_LINKS do
                local f, link = rig[k], RIG_LINKS[k]
                local a, b = m:FindFirstChild(link[1]), m:FindFirstChild(link[2])
                if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
                    local va = cam:WorldToViewportPoint(a.Position)
                    local vb = cam:WorldToViewportPoint(b.Position)
                    if va.Z > 0 and vb.Z > 0 then
                        local pa = Vector2.new(va.X, va.Y)
                        local pb = Vector2.new(vb.X, vb.Y)
                        local d = pb - pa
                        local len = d.Magnitude
                        if len > 1 then
                            f.Size = UDim2.fromOffset(len, 2)
                            f.Position = UDim2.fromOffset((pa.X + pb.X) * 0.5, (pa.Y + pb.Y) * 0.5)
                            f.Rotation = math.deg(math.atan2(d.Y, d.X))
                            f.Visible = true
                        elseif f.Visible then
                            f.Visible = false
                        end
                    elseif f.Visible then
                        f.Visible = false
                    end
                elseif f.Visible then
                    f.Visible = false
                end
            end
        end

        local function applyDistanceVisibility()
            local show = ctx.state.showDistance ~= false
            for _, rec in pairs(npcESPData) do
                if rec.visible then
                    rec.txt.Visible = show
                end
            end
        end







        local NPC_SCAN_INTERVAL = 0.25
        local npcScanNext = 0
        local npcPool, npcOrder = {}, {}
        local npcCount = 0
        local npcSeen = {}
        local byDistCand = function(a, b) return a.dist < b.dist end

        ctx:Connect(RunService.Heartbeat, function(dt)
            local enabled = ctx.state.enabled ~= false and Shared.masterESP ~= false
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local pos = hrp and hrp.Position or nil
            local now = os.clock()

            if enabled and pos then
                if now >= npcScanNext then
                    npcScanNext = now + NPC_SCAN_INTERVAL
                    local r = ctx.state.range or 300
                    local r2 = r * r
                    npcCount = 0
                    for tag in pairs(NPC_COLORS) do
                        if tagOn(tag) then
                            local tagged = CollectionService:GetTagged(tag)
                            for j = 1, #tagged do
                                local m = tagged[j]
                                if m:IsA("Model") and m:IsDescendantOf(workspace)
                                    and not npcDead(m) and not npcKnocked(m) then
                                    local b = npcBody(m)
                                    if b then
                                        local d = b.Position - pos
                                        local d2 = d.X * d.X + d.Y * d.Y + d.Z * d.Z
                                        if d2 <= r2 then
                                            npcCount = npcCount + 1
                                            local c = npcPool[npcCount]
                                            if not c then
                                                c = {}
                                                npcPool[npcCount] = c
                                            end
                                            c.m, c.tag, c.part, c.dist = m, tag, b, d2
                                            npcOrder[npcCount] = c
                                        end
                                    end
                                end
                            end
                        end
                    end
                    for i = npcCount + 1, #npcOrder do npcOrder[i] = nil end

                    if npcCount > VISIBLE_BUDGET then table.sort(npcOrder, byDistCand) end
                end
            else
                npcCount = 0
            end

            table.clear(npcSeen)
            for i = 1, math.min(npcCount, VISIBLE_BUDGET) do
                local c = npcOrder[i]
                local rec = npcESPData[c.m]
                if not rec then
                    rec = buildNpcESP(c.m, c.tag, c.part)
                    if rec then npcESPData[c.m] = rec end
                end
                if rec then






                    if not (rec.hl.Parent and rec.bg.Parent and rec.line.Parent) then
                        destroyNpcESP(c.m)
                    else
                        npcSeen[c.m] = true
                        rec.staleAt = nil
                        rec.visible = true
                        if rec.hl.Adornee ~= c.m then rec.hl.Adornee = c.m end


                        local wantHL = i <= NPC_HL_SHARE
                        if rec.hl.Enabled ~= wantHL then rec.hl.Enabled = wantHL end
                        rec.showRig = not wantHL
                        local showDist = ctx.state.showDistance ~= false
                        if rec.txt.Visible ~= showDist then rec.txt.Visible = showDist end
                        if not rec.bg.Enabled then rec.bg.Enabled = true end
                    end
                end
            end





            for m, rec in pairs(npcESPData) do
                if not npcSeen[m] then
                    if rec.visible then
                        rec.visible = false
                        pcall(function() rec.hl.Enabled = false end)
                        pcall(function() rec.bg.Enabled = false end)
                        pcall(function() rec.line.Visible = false end)
                        hideRig(rec)
                        rec.staleAt = now
                    elseif rec.staleAt and (now - rec.staleAt) > 0.75 then
                        destroyNpcESP(m)
                    end
                end
            end
        end)































        local FEET_NAMES = {
            "RightFoot", "LeftFoot", "Right Leg", "Left Leg",
            "RightLowerLeg", "LeftLowerLeg",
        }
        local FEET_DROP = Vector3.new(0, 2.6, 0)
        local function feetOf(rec)
            local f = rec.feet
            if f and f.Parent then return f.Position end
            rec.feet = nil
            local m = rec.model
            if not (m and m.Parent) then return nil end
            for i = 1, #FEET_NAMES do
                local p = m:FindFirstChild(FEET_NAMES[i])
                if p and p:IsA("BasePart") then
                    rec.feet = p
                    return p.Position
                end
            end
            local b = rec.part or npcBody(m)
            if not b then return nil end
            return b.Position - FEET_DROP
        end

        local NEAR_CLIP = 0.35
        local PIX_EPS = 0.5
        ctx:Connect(RunService.RenderStepped, function()
            local cam = workspace.CurrentCamera
            if not cam then return end

            local show = ctx.state.lineOfSight ~= false
            local vs = cam.ViewportSize





            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local fx = vs.X * 0.5
            local fy = vs.Y
            local camCF
            if show then camCF = cam.CFrame end

            local now = os.clock()
            local refreshText = now >= npcVisNext
            if refreshText then npcVisNext = now + npcVisInterval end

            for _, rec in pairs(npcESPData) do
                local line, m = rec.line, rec.model
                local part = rec.part
                if rec.visible and m and m.Parent and not (part and part.Parent) then
                    part = npcBody(m)
                    rec.part = part
                end
                if camCF == nil or not rec.visible or not line.Parent
                    or not (m and m.Parent) or not (part and part.Parent) then
                    if line.Visible then line.Visible = false end
                else
                    local pos = part.Position




                    local feet = feetOf(rec) or pos
                    local B = camCF:PointToObjectSpace(feet)
                    if -B.Z < NEAR_CLIP then
                        if line.Visible then line.Visible = false end
                    else
                        local v = cam:WorldToViewportPoint(feet)
                        local sx, sy = v.X, v.Y
                        if sx < 0 then sx = 0 elseif sx > vs.X then sx = vs.X end
                        if sy < 0 then sy = 0 elseif sy > vs.Y then sy = vs.Y end

                        local dx, dy = sx - fx, sy - fy
                        local len = math.sqrt(dx * dx + dy * dy)
                        if len > 1 then




                            local ox, oy, px, py = rec.fx, rec.fy, rec.sx, rec.sy
                            if not line.Visible or not ox or not oy or not px or not py
                                or math.abs(fx - ox) > PIX_EPS
                                or math.abs(fy - oy) > PIX_EPS
                                or math.abs(sx - px) > PIX_EPS
                                or math.abs(sy - py) > PIX_EPS then
                                line.Size = UDim2.fromOffset(len, 1)
                                line.Position = UDim2.fromOffset((fx + sx) * 0.5, (fy + sy) * 0.5)
                                line.Rotation = math.deg(math.atan2(dy, dx))
                                line.Visible = true
                                rec.fx, rec.fy, rec.sx, rec.sy = fx, fy, sx, sy
                            end
                        elseif line.Visible then
                            line.Visible = false
                        end

                        if refreshText and hrp then
                            local d = pos - hrp.Position
                            local dist = tostring(math.floor(
                                math.sqrt(d.X * d.X + d.Y * d.Y + d.Z * d.Z) + 0.5))
                            if rec.txt.Text ~= dist then rec.txt.Text = dist end
                        end
                    end
                end
            end



            for _, rec in pairs(npcESPData) do
                if rec.visible and rec.showRig then
                    drawRig(rec, cam)
                elseif rec.rig then
                    hideRig(rec)
                end
            end
        end)

        local function setNpcEnabled(v)
            v = v == true
            ctx.state.enabled = v
            ctx:Set("enabled", v)



            if v and Shared.masterESP == false then
                Shared.actions.setMaster(true)
            end
        end

        Shared.actions.espNpc = function()
            setNpcEnabled(not ctx.state.enabled)
        end

        ctx.render = {
            { kind = "section", label = "NPC ESP" },
            {
                kind = "toggle", label = "Enable NPC ESP",
                key = "enabled", configKey = "enabled",
                callback = function(v, c) setNpcEnabled(v) end,
            },
            {
                kind = "slider", label = "NPC Range",
                key = "range", configKey = "range",
                min = 100, max = 750, step = 10,
                callback = function(v, c) c.state.range = v end,
            },
            {
                kind = "toggle", label = "Show Line of Sight",
                key = "lineOfSight", configKey = "lineOfSight",
                callback = function(v, c) c.state.lineOfSight = v end,
            },
            {
                kind = "toggle", label = "Show NPC Distance",
                key = "showDistance", configKey = "showDistance",
                callback = function(v, c)
                    c.state.showDistance = v
                    applyDistanceVisibility()
                end,
            },
            { kind = "divider" },
            { kind = "section", label = "NPC TAGS" },
            {
                kind = "toggle", label = "Npc", key = "tagNpc", configKey = "tagNpc",
                callback = function(v, c) c.state.tagNpc = v end,
            },
            {
                kind = "toggle", label = "Cop", key = "tagCop", configKey = "tagCop",
                callback = function(v, c) c.state.tagCop = v end,
            },
            {
                kind = "toggle", label = "Guard", key = "tagGuard", configKey = "tagGuard",
                callback = function(v, c) c.state.tagGuard = v end,
            },
            {
                kind = "toggle", label = "Dog", key = "tagDog", configKey = "tagDog",
                callback = function(v, c) c.state.tagDog = v end,
            },
        }
    end,
    unload = function(ctx)
        for m in pairs(ctx._npcESPData or {}) do
            local rec = ctx._npcESPData[m]
            pcall(function() rec.hl:Destroy() end)
            pcall(function() rec.bg:Destroy() end)
            pcall(function() rec.line:Destroy() end)
            if rec.rig then
                for _, f in ipairs(rec.rig) do pcall(function() f:Destroy() end) end
            end
        end
        ctx._npcESPData = nil
        Shared.actions.espNpc = nil
    end,
})


Window:CreateFeature({
    name = "Game05.ItemESP",
    targetApp = "ESP Item",
    config = {
        enabled = true,
        range = 300,
        itemsJson = "{}",
    },
    checker = function(ctx)
        return true
    end,
    init = function(ctx)
        Shared.contexts.item = ctx

        local items = {}
        pcall(function()
            local ok, decoded = pcall(HttpService.JSONDecode, HttpService, ctx.config.itemsJson or "{}")
            if ok and type(decoded) == "table" then
                for k, v in pairs(decoded) do
                    if type(k) == "string" and type(v) == "boolean" then items[k] = v end
                end
            end
        end)

        ctx.state = {
            enabled = ctx.config.enabled ~= false,
            range = tonumber(ctx.config.range) or 300,
        }

        local function persistItems()
            local ok, encoded = pcall(HttpService.JSONEncode, HttpService, items)
            if ok and type(encoded) == "string" then
                ctx:Set("itemsJson", encoded)
            end
        end

        local manifest = {}
        ctx.render = manifest
        local kindEntries = {}




        local function selectEvery(v)
            v = v == true
            for key, entry in pairs(kindEntries) do
                items[key] = v
                ctx.state[entry.key] = v
            end
            persistItems()
        end









        local EXPENSIVE_MIN = 1000

        local function expensiveSpecial(label, card)
            local nm = tostring(label or ""):lower():gsub("%s+", "")
            if card then



                return nm == "blackcard" or nm == "black"
            end
            return nm == "desertmap" or nm == "heistpiece"
        end

        local function selectExpensive()




            local picked = {}
            local loot = workspace:FindFirstChild("Loot")
            if loot then
                for _, m in ipairs(loot:GetChildren()) do
                    if m:IsA("Model") then
                        local key, label, card = itemInfo(m)
                        if not picked[key] then
                            local v = itemValue(m, false)
                            if (typeof(v) == "number" and v >= EXPENSIVE_MIN)
                                or expensiveSpecial(label, card) then
                                picked[key] = true
                            end
                        end
                    end
                end
            end






            for key, entry in pairs(kindEntries) do
                if not picked[key] then
                    local ev = entry._value
                    if (typeof(ev) == "number" and ev >= EXPENSIVE_MIN)
                        or expensiveSpecial(entry._name, entry._card) then
                        picked[key] = true
                    end
                end
            end




            for key, entry in pairs(kindEntries) do
                items[key] = false
                ctx.state[entry.key] = false
            end
            for key in pairs(picked) do
                local entry = kindEntries[key]
                if entry then
                    items[key] = true
                    ctx.state[entry.key] = true
                end
            end
            persistItems()
        end


        ctx._items = items
        ctx._kindEntries = kindEntries
        ctx._kindCount = 0
        ctx._persistItems = persistItems
        ctx._selectEvery = selectEvery
        ctx._selectExpensive = selectExpensive



        local rebuildGrid
        local cellSize = 0

        local baseEntries = {
            { kind = "section", label = "ITEM ESP" },
            {
                kind = "toggle", label = "Enable Item ESP",
                key = "enabled", configKey = "enabled",
                callback = function(v, c) c.state.enabled = v end,
            },
            {
                kind = "slider", label = "Item Range",
                key = "range", configKey = "range",
                min = 100, max = 750, step = 10,
                callback = function(v, c)
                    c.state.range = v



                    if math.abs((tonumber(v) or 0) - cellSize) >= 10 then
                        if rebuildGrid then rebuildGrid() end
                    end
                end,
            },
            { kind = "divider" },
            { kind = "section", label = "ITEM FILTERS" },
            {



                kind = "button", label = "Select All",
                callback = function(c) selectEvery(true) end,
            },
            {
                kind = "button", label = "Select None",
                callback = function(c) selectEvery(false) end,
            },
            {


                kind = "button", label = "Expensive Item",
                callback = function(c) selectExpensive() end,
            },
            { kind = "divider" },
        }



        local function kindLabel(name, stash, value)
            local s = (stash and "▣ " or "▢ ") .. name
            if value and value > 0 then s = s .. "  " .. money(value) end
            return s
        end








        local NEW_KIND_MIN = 1000
        local function catalogNarrowed()
            for _, v in pairs(items) do
                if v == false then return true end
            end
            return false
        end

        local function ensureKindEntry(key, displayName, stash, card, value)
            if kindEntries[key] then return end
            local stateKey = "item_" .. key
            local on = items[key] ~= false
            if on and catalogNarrowed() then
                on = (tonumber(value) or 0) >= NEW_KIND_MIN
            end
            if items[key] == nil then items[key] = on end
            if ctx.state[stateKey] == nil then
                ctx.state[stateKey] = on
            end
            local name = tostring(displayName or key)
            if #name > 24 then name = name:sub(1, 24) end
            ctx._kindCount = (ctx._kindCount or 0) + 1
            kindEntries[key] = {
                kind = "toggle",
                label = kindLabel(name, stash, value),
                _value = value or 0,
                key = stateKey,
                callback = function(v, c)
                    items[key] = v
                    c.state[stateKey] = v
                    persistItems()
                end,
                _card = card == true,
                _stash = stash == true,
                _name = name,
            }
        end

        local function rebuildManifest()
            table.clear(manifest)
            for _, e in ipairs(baseEntries) do table.insert(manifest, e) end
            local sorted = {}
            for key in pairs(kindEntries) do table.insert(sorted, key) end
            table.sort(sorted, function(a, b)
                local x, y = kindEntries[a], kindEntries[b]
                if x._card ~= y._card then return x._card end
                if x._stash ~= y._stash then return x._stash end
                local nx, ny = x._name:lower(), y._name:lower()
                if nx ~= ny then return nx < ny end
                return a < b
            end)
            for _, key in ipairs(sorted) do table.insert(manifest, kindEntries[key]) end
        end
        rebuildManifest()

        local itemESPByModel = {}
        ctx._itemESPByModel = itemESPByModel








        local function destroyItemESP(model)
            local rec = itemESPByModel[model]
            if not rec then return end
            pcall(function() rec.bg:Destroy() end)
            itemESPByModel[model] = nil
        end



        local lootModels, lootSet = {}, {}
        local lootRef = nil

        local ITEM_SCAN_INTERVAL = 0.25
        local itemScanNext = 0








        local RERENDER_MIN = 2
        local rerenderAt = -RERENDER_MIN
        local rerenderPending = false

        local function rerenderItemPage()
            local clock = os.clock()
            if clock - rerenderAt < RERENDER_MIN then
                rerenderPending = true
                return
            end
            rerenderAt = clock
            rerenderPending = false



            local core = Window.Core
            local record = core and core.Features and core.Features["Game05.ItemESP"]
            if record and record.Ctx == ctx and core._installInjection then
                core:_installInjection(record)
                return
            end
            local rec = Window.Device.AppRecords["ESP Item"]
            if Window.Device.CurrentApp == "ESP Item" and rec and rec.buildFn then
                Window.Device:_renderAppPage(Window.Device.Apps["ESP Item"], rec.buildFn)
            end
        end






        local function scanKinds(force)
            local now = os.clock()
            if not force and now < itemScanNext then return false end
            itemScanNext = now + ITEM_SCAN_INTERVAL
            local list
            if lootRef then
                list = lootModels
            else
                local loot = workspace:FindFirstChild("Loot")
                if not loot then return false end
                list = loot:GetChildren()
            end
            local changed = false
            for i = 1, #list do
                local m = list[i]
                if m:IsA("Model") then
                    local key, label, card = itemInfo(m)
                    local value = card and 0 or itemValue(m, false)
                    local entry = kindEntries[key]
                    if not entry then
                        ensureKindEntry(key, label, stashable(m), card, value)
                        changed = true
                    elseif not card and value > 0 and value ~= entry._value then











                        entry._value = value
                        entry.label = kindLabel(entry._name, entry._stash, value)
                    end
                end
            end
            if changed then
                rebuildManifest()
                rerenderItemPage()
            end
            return changed
        end
        scanKinds(true)









        local infoCache = setmetatable({}, { __mode = "k" })

        local function infoOf(m)
            local kind = m:GetAttribute("Kind")
            local sig = kind
            if not sig or sig == "" then
                sig = m:GetAttribute("Template") or m.Name
            end
            local dn
            if CARDS[kind] then dn = m:GetAttribute("DisplayName") end
            local c = infoCache[m]
            if not (c and c.sig == sig and c.dn == dn) then
                local key, label, card = itemInfo(m)
                c = { sig = sig, dn = dn, key = key, label = label, card = card }
                infoCache[m] = c
            end
            local part = c.part
            if not (part and part.Parent) then
                part = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
                c.part = part
                c.pos, c.posAt = nil, 0
            end
            if not part then return nil end





            local t = os.clock()
            if not c.pos or t - (c.posAt or 0) > 1 then
                c.pos, c.posAt = part.Position, t
            end
            return c.key, c.label, c.card, part, c.pos
        end










        local grid, gridN = {}, {}
        local gridOf = setmetatable({}, { __mode = "k" })
        local lootIndex = {}
        local HASH_X, HASH_Y, HASH_Z = 73856093, 19349663, 83492791

        local function cellHashAt(p)
            return math.floor(p.X / cellSize) * HASH_X
                + math.floor(p.Y / cellSize) * HASH_Y
                + math.floor(p.Z / cellSize) * HASH_Z
        end

        local function gridInsert(m)
            if cellSize <= 0 then cellSize = math.max(tonumber(ctx.state.range) or 300, 50) end
            local p
            local part = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
            if part then
                p = part.Position
            else
                local ok, pivot = pcall(function() return m:GetPivot() end)
                if ok and pivot then p = pivot.Position end
            end
            if not p then return end
            local key = cellHashAt(p)
            local bucket = grid[key]
            if not bucket then
                bucket = {}
                grid[key] = bucket
            end
            local n = (gridN[key] or 0) + 1
            bucket[n] = m
            gridN[key] = n
            gridOf[m] = key
        end

        local function gridRemove(m)
            local key = gridOf[m]
            if not key then return end
            gridOf[m] = nil
            local bucket = grid[key]
            local n = gridN[key] or 0
            if not bucket or n <= 0 then return end
            for i = 1, n do
                if bucket[i] == m then
                    bucket[i] = bucket[n]
                    bucket[n] = nil
                    gridN[key] = n - 1
                    return
                end
            end
        end

        function rebuildGrid()
            table.clear(grid)
            table.clear(gridN)
            table.clear(gridOf)
            cellSize = math.max(tonumber(ctx.state.range) or 300, 50)
            for i = 1, #lootModels do gridInsert(lootModels[i]) end
        end













        local GRID_REFRESH_INTERVAL = 5
        local gridRefreshAt = 0
        local gridCellX, gridCellY, gridCellZ
        local function refreshGridIfStale(pos)
            local cs = cellSize
            if cs <= 0 then
                rebuildGrid()
                cs = cellSize
                if cs <= 0 then return end
            end
            local px = math.floor(pos.X / cs)
            local py = math.floor(pos.Y / cs)
            local pz = math.floor(pos.Z / cs)
            local now = os.clock()
            if px == gridCellX and py == gridCellY and pz == gridCellZ
                and now < gridRefreshAt then
                return
            end
            gridCellX, gridCellY, gridCellZ = px, py, pz
            gridRefreshAt = now + GRID_REFRESH_INTERVAL
            rebuildGrid()
        end

        local function lootAdd(m)
            if lootSet[m] or not m:IsA("Model") then return end
            lootSet[m] = true
            local n = #lootModels + 1
            lootModels[n] = m
            lootIndex[m] = n
            gridInsert(m)
        end

        local function lootRemove(m)
            if not lootSet[m] then return end
            lootSet[m] = nil
            gridRemove(m)

            local i = lootIndex[m]
            if i then
                local n = #lootModels
                local last = lootModels[n]
                lootModels[i] = last
                lootModels[n] = nil
                lootIndex[last] = i
                lootIndex[m] = nil
            end
            infoCache[m] = nil
            destroyItemESP(m)
        end

        local lootConns = {}
        local function bindLoot(loot)
            if lootRef == loot then return end
            for i = 1, #lootConns do pcall(function() lootConns[i]:Disconnect() end) end
            table.clear(lootConns)
            table.clear(lootSet)
            table.clear(lootModels)
            table.clear(lootIndex)
            table.clear(grid)
            table.clear(gridN)
            table.clear(gridOf)
            lootRef = loot
            if not loot then return end
            local kids = loot:GetChildren()
            for i = 1, #kids do lootAdd(kids[i]) end
            lootConns[1] = loot.ChildAdded:Connect(lootAdd)
            lootConns[2] = loot.ChildRemoved:Connect(lootRemove)
        end
        bindLoot(workspace:FindFirstChild("Loot"))




        ctx:Connect(LP.CharacterAdded, function()
            gridCellX, gridCellY, gridCellZ = nil, nil, nil
            gridRefreshAt = 0
            buildGridNow()
        end)
        ctx:Connect(workspace.ChildAdded, function(ch)
            if ch.Name == "Loot" then bindLoot(ch) end
        end)
        ctx:Connect(workspace.ChildRemoved, function(ch)
            if ch == lootRef then
                bindLoot(nil)
                for m in pairs(itemESPByModel) do destroyItemESP(m) end
            end
        end)

        local candidates = {}
        local byDist = function(a, b) return a.dist < b.dist end







        local function refillCandidates(pos, r2)
            local cn = 0
            if cellSize <= 0 then return 0 end
            local cx = math.floor(pos.X / cellSize)
            local cy = math.floor(pos.Y / cellSize)
            local cz = math.floor(pos.Z / cellSize)
            for dx = -1, 1 do
                for dy = -1, 1 do
                    for dz = -1, 1 do
                        local key = (cx + dx) * HASH_X
                            + (cy + dy) * HASH_Y
                            + (cz + dz) * HASH_Z
                        local bucket, n = grid[key], gridN[key]
                        if bucket and n and n > 0 then
                            for i = 1, n do
                                local m = bucket[i]
                                local k, label, card, part, wp = infoOf(m)
                                if k and part and wp and kindEntries[k] and items[k] ~= false then
                                    local d = wp - pos
                                    local d2 = d.X * d.X + d.Y * d.Y + d.Z * d.Z
                                    if d2 <= r2 then
                                        cn = cn + 1
                                        local c = candidates[cn]
                                        if not c then
                                            c = {}
                                            candidates[cn] = c
                                        end
                                        c.m, c.key, c.label, c.card, c.part, c.dist =
                                            m, k, label, card, part, d2
                                    end
                                end
                            end
                        end
                    end
                end
            end
            for i = cn + 1, #candidates do candidates[i] = nil end


            if cn > VISIBLE_BUDGET then table.sort(candidates, byDist) end
            return cn
        end

















        local ITEM_LABELS = 40
        local SELECT_INTERVAL = 0.1
        local LABEL_OFFSET = Vector3.new(0, 1.6, 0)

        local itemGui = overlayGui("XaiGItemGui")
        ctx:Track(itemGui)














        local LABEL_EPS = 0.5




        local LABEL_MISS_LIMIT = 20



        local frameStamp = 0
        local staleScratch = {}

        local labelOf = setmetatable({}, { __mode = "k" })
        local labelState = setmetatable({}, { __mode = "k" })
        local freeLabels = {}
        local labelMade = 0

        local function newLabel()
            local l = Instance.new("TextLabel")
            l.AnchorPoint = Vector2.new(0.5, 1)
            l.Size = UDim2.fromOffset(160, 16)
            l.BackgroundTransparency = 1
            l.Font = Enum.Font.GothamBold
            l.TextSize = 13
            l.TextStrokeTransparency = 0.7
            l.TextStrokeColor3 = Color3.new(0, 0, 0)
            l.Text = ""
            l.Visible = false
            l.Parent = itemGui
            labelMade = labelMade + 1




            labelState[l] = { px = 0, py = 0, stamp = 0, miss = 0, text = false }
            return l
        end

        local function acquireLabel(m, v, s)
            local n = #freeLabels
            local l = freeLabels[n]
            if l then
                freeLabels[n] = nil
            else
                l = newLabel()
            end
            local st = labelState[l]
            st.px, st.py = v.X, v.Y
            st.stamp = frameStamp
            st.miss = 0
            st.text = s.text
            labelOf[m] = l


            l.Position = UDim2.fromOffset(v.X, v.Y)
            l.Text = s.text
            l.TextColor3 = s.color
            l.Visible = true
            return l
        end

        local function releaseLabel(l)
            if l.Visible then l.Visible = false end
            freeLabels[#freeLabels + 1] = l
        end




        local textCache = setmetatable({}, { __mode = "k" })

        local sel, selN = {}, 0
        local selNext = 0

        ctx:Connect(RunService.Heartbeat, function()
            local now = os.clock()
            if now < selNext then return end
            selNext = now + SELECT_INTERVAL

            local enabled = ctx.state.enabled ~= false and Shared.masterESP ~= false
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local pos = hrp and hrp.Position or nil
            if not enabled or not pos then
                selN = 0
                return
            end


            scanKinds()

            if rerenderPending then rerenderItemPage() end




            refreshGridIfStale(pos)

            local r = ctx.state.range or 300
            local cn = refillCandidates(pos, r * r)


            if cn > ITEM_LABELS then table.sort(candidates, byDist) end
            local lim = cn < ITEM_LABELS and cn or ITEM_LABELS
            for i = 1, lim do
                local c = candidates[i]
                local tc = textCache[c.m]
                local v = itemValue(c.m, c.card)
                if typeof(v) ~= "number" or v <= 0 or v == math.huge then v = 0 end
                if not tc or tc.v ~= v or tc.label ~= c.label then
                    tc = {
                        v = v,
                        label = c.label,
                        text = (v > 0) and (c.label .. "  " .. money(v)) or c.label,
                        color = hashColor(c.key),
                    }
                    textCache[c.m] = tc
                end
                local s = sel[i]
                if not s then
                    s = {}
                    sel[i] = s
                end
                s.m, s.part, s.text, s.color = c.m, c.part, tc.text, tc.color
            end
            for i = lim + 1, selN do
                local s = sel[i]
                if s then s.part = nil end
            end
            selN = lim
        end)











        ctx:Connect(RunService.RenderStepped, function()
            local cam = workspace.CurrentCamera
            if not cam then return end
            local vs = cam.ViewportSize
            frameStamp = frameStamp + 1
            local stamp = frameStamp

            for i = 1, selN do
                local s = sel[i]
                local part = s.part
                if part and part.Parent then
                    local v = cam:WorldToViewportPoint(part.Position + LABEL_OFFSET)
                    if v.Z > 0 and v.X > -90 and v.X < vs.X + 90
                        and v.Y > -20 and v.Y < vs.Y + 20 then
                        local l = labelOf[s.m]
                        if l then
                            local st = labelState[l]
                            st.stamp = stamp
                            local dx = v.X - st.px
                            local dy = v.Y - st.py
                            if dx > LABEL_EPS or dx < -LABEL_EPS
                                or dy > LABEL_EPS or dy < -LABEL_EPS then
                                st.px, st.py = v.X, v.Y
                                l.Position = UDim2.fromOffset(v.X, v.Y)
                            end
                            if st.text ~= s.text then
                                st.text = s.text
                                l.Text = s.text
                                l.TextColor3 = s.color
                            end
                            if not l.Visible then l.Visible = true end
                        else


                            acquireLabel(s.m, v, s)
                        end
                    end
                end
            end



            local sn = 0
            for m, l in pairs(labelOf) do
                local st = labelState[l]
                if st and st.stamp ~= stamp then





                    if l.Visible then l.Visible = false end
                    st.miss = st.miss + 1
                    if st.miss >= LABEL_MISS_LIMIT then
                        sn = sn + 1
                        staleScratch[sn] = m
                    end
                end
            end
            for i = 1, sn do
                local m = staleScratch[i]
                local l = labelOf[m]
                if l then
                    labelOf[m] = nil




                    releaseLabel(l)
                end
                staleScratch[i] = nil
            end
        end)
    end,
    unload = function(ctx)
        for model in pairs(ctx._itemESPByModel or {}) do
            local rec = ctx._itemESPByModel[model]
            pcall(function() rec.bg:Destroy() end)
        end
        ctx._itemESPByModel = nil
    end,
})


Window:CreateFeature({
    name = "Game05.PowerUp",
    targetApp = "Power Up",
    config = {
        master = true,
        autoZip = true,
        flyJump = false,
        godCam = false,
        aim = false,
        wall = false,
        fall = false,
    },
    checker = function(ctx)
        local shared = ReplicatedStorage:FindFirstChild("Shared")
        if not shared then return false, "Shared folder missing" end
        local gunShot = shared:FindFirstChild("GunShot")
        if not gunShot then return false, "GunShot module missing" end
        local ok, mod = pcall(require, gunShot)
        if not ok or type(mod) ~= "table" or not mod.GUNS then
            return false, "GunShot module invalid"
        end
        Shared.gunShot = mod

        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if not remotes then return false, "Remotes folder missing" end
        local gunFire = remotes:FindFirstChild("GunFire")
        if not gunFire or not gunFire:IsA("RemoteEvent") then
            return false, "GunFire remote missing"
        end
        Shared.gunFire = gunFire
        Shared.aimAvailable = true
        return true
    end,
    init = function(ctx)
        Shared.contexts.power = ctx
        Shared.masterESP = ctx.config.master ~= false

        local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

        ctx.state = {
            power_master = Shared.masterESP,
            power_autoZip = ctx.config.autoZip ~= false,
            power_mouse = true,
            power_flyJump = ctx.config.flyJump == true,
            power_godCam = ctx.config.godCam == true,
            power_aim = ctx.config.aim == true,
            power_wall = ctx.config.wall == true,
            power_fall = ctx.config.fall == true,
        }



        Shared.actions.setMaster(ctx.state.power_master)

        local powerGui = overlayGui("XaiGPowerGui")
        ctx:Track(powerGui)


        local ZIPTIE_DIST = 24
        local prompts = {}
        local fired = {}
        local function tie(p)
            if not p.Parent or not p.Enabled then return end
            if p.MaxActivationDistance ~= ZIPTIE_DIST then
                p.MaxActivationDistance = ZIPTIE_DIST
                p.RequiresLineOfSight = false
                p.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
                p.HoldDuration = 0
            end
            pcall(function() p:InputHoldBegin() end)
            task.defer(function()
                if p.Parent then pcall(function() p:InputHoldEnd() end) end
            end)
        end
        local function trackPrompt(d)
            if d:IsA("ProximityPrompt") and d.Name == "ZipTiePrompt" then
                prompts[d] = true
            end
        end
        ctx:Connect(workspace.DescendantAdded, trackPrompt)
        for _, d in ipairs(workspace:GetDescendants()) do trackPrompt(d) end

        ctx:Connect(RunService.Heartbeat, function(dt)
            if not ctx.state.power_autoZip then return end
            local now = os.clock()
            for p in pairs(prompts) do
                if not p.Parent then
                    prompts[p] = nil
                    fired[p] = nil
                elseif p.Enabled then
                    local lastTry = fired[p] or 0
                    if now - lastTry >= 0.2 then
                        fired[p] = now
                        tie(p)
                    end
                end
            end
        end)


        local savedCam
        local mouseBound = false
        local function forceMouse()
            pcall(function()
                if LP.CameraMode ~= Enum.CameraMode.Classic then
                    LP.CameraMode = Enum.CameraMode.Classic
                end
            end)
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled = true
        end
        local function setMouse(onoff)
            if IS_TOUCH then
                ctx.state.power_mouse = false
                return
            end
            ctx.state.power_mouse = onoff
            if onoff then
                savedCam = LP.CameraMode
                forceMouse()
                if not mouseBound then
                    RunService:BindToRenderStep("Game05Mouse", Enum.RenderPriority.Last.Value, forceMouse)
                    mouseBound = true
                end
            else
                if mouseBound then
                    RunService:UnbindFromRenderStep("Game05Mouse")
                    mouseBound = false
                end
                pcall(function() LP.CameraMode = savedCam or Enum.CameraMode.Classic end)
            end
        end
        Shared.actions.mouse = function() setMouse(not ctx.state.power_mouse) end


        local flyConn
        local function setFly(onoff)
            ctx.state.power_flyJump = onoff
            ctx:Set("flyJump", onoff)
            if onoff then
                if not flyConn then
                    flyConn = UserInputService.JumpRequest:Connect(function()
                        local c = LP.Character
                        local h = c and c:FindFirstChildWhichIsA("Humanoid")
                        if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
                    end)
                end
            elseif flyConn then
                flyConn:Disconnect()
                flyConn = nil
            end
        end
        Shared.actions.flyJump = function() setFly(not ctx.state.power_flyJump) end


        local FCCam = workspace.CurrentCamera
        ctx:Connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
            local c = workspace.CurrentCamera
            if c then FCCam = c end
        end)

        local Spring = {}
        Spring.__index = Spring
        function Spring.new(freq, pos)
            local s = setmetatable({}, Spring)
            s.f, s.p, s.v = freq, pos, pos * 0
            return s
        end
        function Spring:Update(dt, goal)
            local f = self.f * 2 * math.pi
            local p0, v0 = self.p, self.v
            local offset = goal - p0
            local decay = math.exp(-f * dt)
            self.p = goal + (v0 * dt - offset * (f * dt + 1)) * decay
            self.v = (f * dt * (offset * f - v0) + v0) * decay
            return self.p
        end
        function Spring:Reset(pos) self.p, self.v = pos, pos * 0 end

        local cameraPos = Vector3.new()
        local cameraRot = Vector2.new()
        local cameraFov = 70
        local fcRunning = false
        local velSpring = Spring.new(5, Vector3.new())
        local panSpring = Spring.new(5, Vector2.new())
        local keyboard = { W = 0, A = 0, S = 0, D = 0, E = 0, Q = 0, Up = 0, Down = 0 }
        local mouseDelta = Vector2.new()
        local navSpeed = 1
        local NAV_KEYBOARD_SPEED = Vector3.new(1, 1, 1)
        local PAN_MOUSE_SPEED = Vector2.new(1, 1) * (math.pi / 64)
        local NAV_ADJ_SPEED = 0.75
        local NAV_SHIFT_MUL = 0.25

        local fcLook = Instance.new("Frame")
        fcLook.Size = UDim2.fromScale(1, 1)
        fcLook.BackgroundTransparency = 1
        fcLook.BorderSizePixel = 0
        fcLook.Active = true
        fcLook.Visible = false
        fcLook.ZIndex = 1
        fcLook.Parent = powerGui
        ctx:Track(fcLook)

        local fcPad = Instance.new("Frame")
        fcPad.Size = UDim2.fromOffset(170, 170)
        fcPad.Position = UDim2.new(0, 18, 1, -194)
        fcPad.BackgroundTransparency = 1
        fcPad.Visible = false
        fcPad.ZIndex = 3
        fcPad.Parent = powerGui
        ctx:Track(fcPad)

        local fcVertical = Instance.new("Frame")
        fcVertical.Size = UDim2.fromOffset(58, 122)
        fcVertical.Position = UDim2.new(1, -76, 1, -146)
        fcVertical.BackgroundTransparency = 1
        fcVertical.Visible = false
        fcVertical.ZIndex = 3
        fcVertical.Parent = powerGui
        ctx:Track(fcVertical)

        local fcExit = Instance.new("TextButton")
        fcExit.Size = UDim2.fromOffset(92, 34)
        fcExit.Position = UDim2.new(1, -106, 0, 14)
        fcExit.BackgroundColor3 = Color3.fromRGB(120, 40, 40)
        fcExit.BackgroundTransparency = 0.1
        fcExit.BorderSizePixel = 0
        fcExit.Text = "EXIT CAM"
        fcExit.TextSize = 12
        fcExit.Font = Enum.Font.GothamBold
        fcExit.TextColor3 = Color3.fromRGB(255, 230, 230)
        fcExit.AutoButtonColor = false
        fcExit.Visible = false
        fcExit.ZIndex = 4
        fcExit.Parent = powerGui
        ctx:Track(fcExit)
        do
            local c = Instance.new("UICorner")
            c.CornerRadius = UDim.new(0, 6)
            c.Parent = fcExit
        end

        local function moveButton(parent, label, key, x, y)
            local b = Instance.new("TextButton")
            b.Size = UDim2.fromOffset(54, 54)
            b.Position = UDim2.fromOffset(x, y)
            b.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
            b.BackgroundTransparency = 0.22
            b.BorderSizePixel = 0
            b.Text = label
            b.TextSize = 20
            b.Font = Enum.Font.GothamBold
            b.TextColor3 = Color3.fromRGB(235, 240, 255)
            b.AutoButtonColor = false
            b.ZIndex = 4
            b.Parent = parent
            do
                local c = Instance.new("UICorner")
                c.CornerRadius = UDim.new(1, 0)
                c.Parent = b
                local s = Instance.new("UIStroke")
                s.Color = Color3.fromRGB(100, 120, 150)
                s.Transparency = 0.35
                s.Parent = b
            end
            ctx:Track(b)
            ctx:Connect(b.InputBegan, function(input)
                if input.UserInputType == Enum.UserInputType.Touch
                    or input.UserInputType == Enum.UserInputType.MouseButton1 then
                    keyboard[key] = 1
                    b.BackgroundTransparency = 0
                end
            end)
            ctx:Connect(b.InputEnded, function(input)
                if input.UserInputType == Enum.UserInputType.Touch
                    or input.UserInputType == Enum.UserInputType.MouseButton1 then
                    keyboard[key] = 0
                    b.BackgroundTransparency = 0.22
                end
            end)
        end
        moveButton(fcPad, "▲", "W", 58, 0)
        moveButton(fcPad, "◀", "A", 0, 58)
        moveButton(fcPad, "▼", "S", 58, 58)
        moveButton(fcPad, "▶", "D", 116, 58)
        moveButton(fcVertical, "+", "E", 2, 0)
        moveButton(fcVertical, "−", "Q", 2, 64)

        local lookTouch = nil
        ctx:Connect(fcLook.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.Touch and not lookTouch then
                lookTouch = input
            end
        end)
        ctx:Connect(fcLook.InputChanged, function(input)
            if input == lookTouch and input.UserInputType == Enum.UserInputType.Touch then
                local d = input.Delta
                mouseDelta = mouseDelta + Vector2.new(-d.Y, -d.X)
            end
        end)
        ctx:Connect(UserInputService.InputEnded, function(input)
            if input == lookTouch then lookTouch = nil end
        end)

        local function InputVel(dt)
            navSpeed = math.clamp(navSpeed + dt * (keyboard.Up - keyboard.Down) * NAV_ADJ_SPEED, 0.01, 4)
            local kKeyboard = Vector3.new(
                keyboard.D - keyboard.A,
                keyboard.E - keyboard.Q,
                keyboard.S - keyboard.W
            ) * NAV_KEYBOARD_SPEED
            local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
            return kKeyboard * (navSpeed * (shift and NAV_SHIFT_MUL or 1))
        end
        local function InputPan()
            local kMouse = mouseDelta * PAN_MOUSE_SPEED
            mouseDelta = Vector2.new()
            return kMouse
        end

        local INPUT_PRIORITY = Enum.ContextActionPriority.High.Value
        local function Keypress(_, state, input)
            keyboard[input.KeyCode.Name] = state == Enum.UserInputState.Begin and 1 or 0
            return Enum.ContextActionResult.Sink
        end
        local function MousePan(_, _, input)
            local d = input.Delta
            mouseDelta = Vector2.new(-d.Y, -d.X)
            return Enum.ContextActionResult.Sink
        end
        local function Zero(t) for k in pairs(t) do t[k] = 0 end end

        local function StartCapture()
            ContextActionService:BindActionAtPriority("Game05FreecamKeyboard", Keypress, false, INPUT_PRIORITY,
                Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
                Enum.KeyCode.E, Enum.KeyCode.Q, Enum.KeyCode.Up, Enum.KeyCode.Down)
            ContextActionService:BindActionAtPriority("Game05FreecamMousePan", MousePan, false, INPUT_PRIORITY,
                Enum.UserInputType.MouseMovement)
            if UserInputService.TouchEnabled then
                fcLook.Visible = true
                fcPad.Visible = true
                fcVertical.Visible = true
                fcExit.Visible = true
            end
        end
        local function StopCapture()
            navSpeed = 1
            Zero(keyboard)
            mouseDelta = Vector2.new()
            lookTouch = nil
            ContextActionService:UnbindAction("Game05FreecamKeyboard")
            ContextActionService:UnbindAction("Game05FreecamMousePan")
            fcLook.Visible = false
            fcPad.Visible = false
            fcVertical.Visible = false
            fcExit.Visible = false
        end

        local focusParams = RaycastParams.new()
        focusParams.FilterType = Enum.RaycastFilterType.Exclude
        local function GetFocusDistance(cf)
            local znear = 0.1
            local vp = FCCam.ViewportSize
            local projy = 2 * math.tan(math.rad(FCCam.FieldOfView) / 2)
            local projx = vp.X / vp.Y * projy
            local fx, fy, fz = cf.RightVector, cf.UpVector, cf.LookVector
            focusParams.FilterDescendantsInstances = { LP.Character }
            local minVect = Vector3.new()
            local minDist = 512
            for x = 0, 1, 0.5 do
                for y = 0, 1, 0.5 do
                    local offset = fx * ((x - 0.5) * projx) - fy * ((y - 0.5) * projy) + fz
                    local origin = cf.Position + offset * znear
                    local hit = workspace:Raycast(origin, offset.Unit * minDist, focusParams)
                    local dist = hit and (hit.Position - origin).Magnitude or minDist
                    if minDist > dist then
                        minDist = dist
                        minVect = offset.Unit
                    end
                end
            end
            return fz:Dot(minVect) * minDist
        end

        local function StepFreecam(dt)
            if not FCCam then return end
            local vel = velSpring:Update(dt, InputVel(dt))
            local pan = panSpring:Update(dt, InputPan())
            local zoomFactor = math.sqrt(math.tan(math.rad(35)) / math.tan(math.rad(FCCam.FieldOfView / 2)))
            cameraRot = cameraRot + pan * Vector2.new(0.75, 1) * 8 * (dt / zoomFactor)
            cameraRot = Vector2.new(
                math.clamp(cameraRot.X, -math.rad(90), math.rad(90)),
                cameraRot.Y % (2 * math.pi)
            )
            local cf = CFrame.new(cameraPos) * CFrame.fromOrientation(cameraRot.X, cameraRot.Y, 0)
                * CFrame.new(vel * Vector3.new(1, 1, 1) * 64 * dt)
            cameraPos = cf.Position
            FCCam.CFrame = cf
            FCCam.Focus = cf * CFrame.new(0, 0, -GetFocusDistance(cf))
            FCCam.FieldOfView = cameraFov
        end

        local savedFCState = {}
        local function PushState()
            savedFCState.fov = FCCam.FieldOfView
            FCCam.FieldOfView = 70
            savedFCState.type = FCCam.CameraType
            FCCam.CameraType = Enum.CameraType.Custom
            savedFCState.cf = FCCam.CFrame
            savedFCState.focus = FCCam.Focus
            savedFCState.icon = UserInputService.MouseIconEnabled
            UserInputService.MouseIconEnabled = true
            savedFCState.behavior = UserInputService.MouseBehavior
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        end
        local function PopState()
            FCCam.FieldOfView = savedFCState.fov or 70
            FCCam.CameraType = savedFCState.type or Enum.CameraType.Custom
            if savedFCState.cf then FCCam.CFrame = savedFCState.cf end
            if savedFCState.focus then FCCam.Focus = savedFCState.focus end
            UserInputService.MouseIconEnabled = savedFCState.icon == true
            UserInputService.MouseBehavior = savedFCState.behavior or Enum.MouseBehavior.LockCenter
        end

        local function StopFreecam()
            if not fcRunning then return end
            StopCapture()
            RunService:UnbindFromRenderStep("Game05Freecam")
            PopState()
            fcRunning = false
        end
        local function StartFreecam()
            if fcRunning then StopFreecam() end
            if not FCCam then FCCam = workspace.CurrentCamera end
            if not FCCam then return false end
            local cf = FCCam.CFrame
            cameraRot = Vector2.new()
            cameraPos = cf.Position
            cameraFov = FCCam.FieldOfView
            velSpring:Reset(Vector3.new())
            panSpring:Reset(Vector2.new())
            PushState()
            RunService:BindToRenderStep("Game05Freecam", Enum.RenderPriority.Camera.Value, StepFreecam)
            StartCapture()
            fcRunning = true
            return true
        end

        local function setFC(onoff)
            ctx.state.power_godCam = onoff
            ctx:Set("godCam", onoff)
            if onoff then
                if not fcRunning and not StartFreecam() then
                    ctx.state.power_godCam = false
                    ctx:Set("godCam", false)
                end
            else
                StopFreecam()
            end
        end
        Shared.actions.godCam = function() setFC(not ctx.state.power_godCam) end

        ctx:Connect(fcExit.MouseButton1Click, function() setFC(false) end)


        local AIM_RANGE = 250
        local AIM_TAGS = { "Npc", "Cop", "Guard", "Dog" }
        local AIM_FOV = 70
        local AIM_COS = math.cos(math.rad(AIM_FOV / 2))
        local AIM_PARTS = { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }

        local function rigOf(m)
            if m:FindFirstChildOfClass("Humanoid") then return m end
            for _, d in ipairs(m:GetChildren()) do
                if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") then return d end
            end
            return m
        end
        local function humanoidOf(m) return rigOf(m):FindFirstChildOfClass("Humanoid") end
        local function partOf(m)
            local rig = rigOf(m)
            for i = 1, #AIM_PARTS do
                local p = rig:FindFirstChild(AIM_PARTS[i])
                if p and p:IsA("BasePart") then return p end
            end
            local primary = rig.PrimaryPart
            if primary and primary:IsA("BasePart") then return primary end
            return nil
        end
        local function aimKnocked(m)
            local untilAt = m:GetAttribute("KnockedOutUntil")
            if untilAt == nil then return false end
            if typeof(untilAt) ~= "number" then return true end
            return untilAt > workspace:GetServerTimeNow()
        end

        local aimParams = RaycastParams.new()
        aimParams.FilterType = Enum.RaycastFilterType.Exclude
        local function corpseOf(inst)
            local md = inst
            while md and md ~= workspace do
                if md:IsA("Model") then
                    local h = md:FindFirstChildOfClass("Humanoid")
                    if h and h.Health <= 0 then return md end
                end
                md = md.Parent
            end
            return nil
        end
        local function clearLine(origin, d, target)
            local work = {}
            local base = aimParams.FilterDescendantsInstances
            for i = 1, #base do work[i] = base[i] end
            local n = #work
            for _ = 1, 6 do
                aimParams.FilterDescendantsInstances = work
                local hit = workspace:Raycast(origin, d, aimParams)
                if not hit then return false end
                if hit.Instance:IsDescendantOf(target) then return true end
                local corpse = corpseOf(hit.Instance)
                if not corpse then return false end
                n = n + 1
                work[n] = corpse
            end
            return false
        end
        local function aimPick(origin, look)
            local skip = {}
            local ch = LP.Character
            if ch then skip[1] = ch end
            for _, v in ipairs(CollectionService:GetTagged("RustyHitBox")) do skip[#skip + 1] = v end
            aimParams.FilterDescendantsInstances = skip

            local best, bestDot = nil, AIM_COS
            for i = 1, #AIM_TAGS do
                local tagged = CollectionService:GetTagged(AIM_TAGS[i])
                for j = 1, #tagged do
                    local m = tagged[j]
                    if m:IsA("Model") and m:IsDescendantOf(workspace)
                        and m:GetAttribute("Pose") ~= "Out" and not aimKnocked(m) then
                        local hum = humanoidOf(m)
                        local head = partOf(m)
                        if hum and head and hum.Health > 0 then
                            local d = head.Position - origin
                            local dist = d.Magnitude
                            if dist <= AIM_RANGE and dist > 0.1 then
                                local u = d / dist
                                local dot = u.X * look.X + u.Y * look.Y + u.Z * look.Z
                                if dot > bestDot and clearLine(origin, d, m) then
                                    best, bestDot = head, dot
                                end
                            end
                        end
                    end
                end
            end
            return best
        end

        local aimHooked = false
        local aimOld = nil
        local function ensureAimHook()
            if aimHooked then return true end
            if type(hookmetamethod) ~= "function" or type(newcclosure) ~= "function" then return false end
            if not Shared.gunFire then return false end
            local ok = pcall(function()
                aimOld = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                    if self ~= Shared.gunFire or not Shared.aimActive then
                        return aimOld(self, ...)
                    end
                    local n = select("#", ...)
                    local a1, org, a3, pos = ...
                    if n >= 4 and org ~= nil and Shared.aimTarget ~= nil and Shared.aimPos ~= nil then
                        return aimOld(self, (Shared.aimPos - org).Unit, org, Shared.aimTarget, Shared.aimPos)
                    end
                    return aimOld(self, ...)
                end))
            end)
            aimHooked = ok and aimOld ~= nil
            return aimHooked
        end

        local spreadSaved = nil
        local function applySpread(onoff)
            local G = Shared.gunShot and Shared.gunShot.GUNS
            if not G then return end
            if onoff then
                spreadSaved = {}
                if G.Pistol then spreadSaved.Pistol = G.Pistol.spread; G.Pistol.spread = 0 end
                if G.AK47 then spreadSaved.AK47 = G.AK47.spread; G.AK47.spread = 0 end
            elseif spreadSaved then
                if G.Pistol and spreadSaved.Pistol ~= nil then G.Pistol.spread = spreadSaved.Pistol end
                if G.AK47 and spreadSaved.AK47 ~= nil then G.AK47.spread = spreadSaved.AK47 end
                spreadSaved = nil
            end
        end

        local aimNext = 0
        local function solveAim()
            local now = os.clock()
            if now < aimNext then return end
            aimNext = now + 0.05
            Shared.aimTarget, Shared.aimPos = nil, nil
            local cam = workspace.CurrentCamera
            if not (Shared.aimActive and Shared.gunShot and cam) then return end
            local ch = LP.Character
            local tool = ch and ch:FindFirstChildOfClass("Tool")
            local cfg = tool and Shared.gunShot.GUNS[tool.Name]
            if not cfg then return end
            local cf = cam.CFrame
            local ok, head = pcall(aimPick, cf.Position, cf.LookVector)
            if ok and head then
                Shared.aimTarget, Shared.aimPos = head, head.Position
            end
        end

        local function setAim(onoff)
            if onoff and not Shared.aimAvailable then
                warn("[Game05] Aim unavailable")
                ctx.state.power_aim = false
                ctx:Set("aim", false)
                return
            end
            if onoff and not ensureAimHook() then
                warn("[Game05] Aim hook install failed")
                ctx.state.power_aim = false
                ctx:Set("aim", false)
                return
            end
            ctx.state.power_aim = onoff
            ctx:Set("aim", onoff)
            Shared.aimActive = onoff
            if not onoff then
                Shared.aimTarget, Shared.aimPos = nil, nil
            end
            applySpread(onoff)
        end
        Shared.actions.aim = function() setAim(not ctx.state.power_aim) end

        ctx:Connect(RunService.RenderStepped, function(dt)
            if Shared.aimActive then solveAim() end
        end)


        local WALL = { busy = false }
        local function flatCF(pos, normal)
            return CFrame.lookAt(pos, pos - normal) * CFrame.Angles(-math.rad(90), 0, 0)
        end
        local function wallGlitch()
            if WALL.busy or not ctx.state.power_wall then return end
            local char = LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not (hrp and hum) or hum.Health <= 0 or hrp.Anchored then return end
            local cam = workspace.CurrentCamera
            local dir = cam and cam.CFrame.LookVector or hrp.CFrame.LookVector
            dir = Vector3.new(dir.X, 0, dir.Z)
            if dir.Magnitude < 1e-3 then
                dir = hrp.CFrame.LookVector
                dir = Vector3.new(dir.X, 0, dir.Z)
            end
            dir = dir.Unit
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { char }
            params.IgnoreWater = true
            params.RespectCanCollide = true
            local res = workspace:Raycast(hrp.Position, dir * 256, params)
            if not res or not res.Instance.CanCollide then return end
            local normal = res.Normal
            if math.abs(normal.Y) > 0.55 then return end
            normal = Vector3.new(normal.X, 0, normal.Z).Unit
            if normal:Dot(dir) > -0.3 then return end
            WALL.busy = true
            local wasAutoRotate = hum.AutoRotate
            hum.AutoRotate = false
            local hit = res.Position
            local target = hit - normal * 1.5
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.CFrame = flatCF(target, normal)
            task.wait(0.04)
            hrp.AssemblyLinearVelocity = -normal * 49
            task.wait(0.12)
            if (hrp.Position - hit):Dot(normal) < -0.25 then
                hrp.CFrame = CFrame.new(hrp.Position)
            end
            hum.AutoRotate = wasAutoRotate
            WALL.busy = false
        end
        local function setWall(onoff)
            ctx.state.power_wall = onoff
            ctx:Set("wall", onoff)
        end
        Shared.actions.wallTrigger = wallGlitch


        local FALL_PROBE, FALL_GRACE = 13.5, 1.0
        local Fall = {
            conn = nil, added = nil,
            char = nil, hum = nil, hrp = nil, params = nil,
            peakY = -math.huge, armed = false, graceEnd = 0,
        }
        local function fallReset()
            Fall.peakY, Fall.armed, Fall.graceEnd = -math.huge, false, 0
        end
        local function fallProbe()
            if not (Fall.hrp and Fall.hrp.Parent and Fall.params) then return false end
            return workspace:Raycast(Fall.hrp.Position, Vector3.new(0, -FALL_PROBE, 0), Fall.params) ~= nil
        end
        local function fallBind(c)
            Fall.char, Fall.hum, Fall.hrp = c, nil, nil
            Fall.params = RaycastParams.new()
            Fall.params.FilterType = Enum.RaycastFilterType.Exclude
            Fall.params.FilterDescendantsInstances = { c }
            fallReset()
            pcall(function() Fall.hum = c:WaitForChild("Humanoid", 10) end)
            pcall(function() Fall.hrp = c:WaitForChild("HumanoidRootPart", 10) end)
            if Fall.hum then
                pcall(function() Fall.hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, true) end)
            end
        end
        local function fallStep()
            if not ctx.state.power_fall or not Fall.hum or not Fall.hrp then return end
            local hum, hrp = Fall.hum, Fall.hrp
            if not hum.Parent or not hrp.Parent or hum.Health <= 0 then return end
            local y = hrp.Position.Y
            local state = hum:GetState()
            local onFloor = fallProbe()
            local now = os.clock()
            if not onFloor then
                if y > Fall.peakY then Fall.peakY = y end
                if not Fall.armed then Fall.armed = true end
            end
            if Fall.armed then
                if onFloor and Fall.graceEnd == 0 then
                    Fall.graceEnd = now + FALL_GRACE
                end
                if Fall.graceEnd ~= 0 and now >= Fall.graceEnd then
                    Fall.armed = false
                    Fall.graceEnd = 0
                    Fall.peakY = -math.huge
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
                    return
                end
                if state ~= Enum.HumanoidStateType.Swimming then
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Swimming) end)
                end
                if onFloor then
                    local v = hrp.AssemblyLinearVelocity
                    hrp.AssemblyLinearVelocity = Vector3.new(v.X, math.min(v.Y, 0), v.Z)
                end
            elseif onFloor then
                Fall.peakY = y
            end
        end
        local function fallStop()
            if Fall.conn then Fall.conn:Disconnect(); Fall.conn = nil end
            if Fall.added then Fall.added:Disconnect(); Fall.added = nil end
            if Fall.hum and Fall.armed then
                pcall(function() Fall.hum:ChangeState(Enum.HumanoidStateType.Running) end)
            end
            Fall.char, Fall.hum, Fall.hrp, Fall.params = nil, nil, nil, nil
            fallReset()
        end
        local function setFall(onoff)
            ctx.state.power_fall = onoff
            ctx:Set("fall", onoff)
            if onoff then
                fallStop()
                Fall.conn = RunService.PreSimulation:Connect(fallStep)
                Fall.added = LP.CharacterAdded:Connect(fallBind)
                if LP.Character then fallBind(LP.Character) end
            else
                fallStop()
            end
        end
        Shared.actions.autoZip = function()
            ctx.state.power_autoZip = not ctx.state.power_autoZip
            ctx:Set("autoZip", ctx.state.power_autoZip)
        end


        Shared.actions.espItem = function()
            Shared.actions.setMaster(not Shared.masterESP)
        end

        ctx._cleanup = function()
            if fcRunning then StopFreecam() end
            if mouseBound then
                RunService:UnbindFromRenderStep("Game05Mouse")
                mouseBound = false
                pcall(function() LP.CameraMode = savedCam or Enum.CameraMode.Classic end)
            end
            if flyConn then flyConn:Disconnect(); flyConn = nil end
            Shared.aimActive = false
            Shared.aimTarget, Shared.aimPos = nil, nil
            applySpread(false)
            fallStop()
        end




        Shared.setters.power = {
            mouse = setMouse, fly = setFly, godCam = setFC,
            aim = setAim, wall = setWall, fall = setFall,
        }

        if not IS_TOUCH then pcall(function() setMouse(true) end) end
        if ctx.state.power_flyJump then setFly(true) end
        if ctx.state.power_godCam then setFC(true) end
        if ctx.state.power_fall then setFall(true) end
        if ctx.state.power_aim then pcall(function() setAim(true) end) end

        ctx.render = {
            { kind = "section", label = "MASTER" },
            {
                kind = "toggle", label = "Master ESP (all items + NPCs)",
                key = "power_master", configKey = "master",
                callback = function(v, c)
                    Shared.actions.setMaster(v)
                end,
            },
            { kind = "divider" },
            { kind = "section", label = "POWER UPS" },
            {
                kind = "toggle", label = "Auto Zip", key = "power_autoZip", configKey = "autoZip",
                callback = function(v, c) c.state.power_autoZip = v end,
            },
            {
                kind = "toggle", label = "Free Mouse", key = "power_mouse",
                callback = function(v, c) setMouse(v) end,
            },
            {
                kind = "toggle", label = "Fly Jump", key = "power_flyJump", configKey = "flyJump",
                callback = function(v, c) setFly(v) end,
            },
            {
                kind = "toggle", label = "God Cam (Freecam)", key = "power_godCam", configKey = "godCam",
                callback = function(v, c) setFC(v) end,
            },
            {
                kind = "toggle", label = "Aim (silent head)", key = "power_aim", configKey = "aim",
                callback = function(v, c) setAim(v) end,
            },
            {
                kind = "toggle", label = "Teleport Wall (arm)", key = "power_wall", configKey = "wall",
                callback = function(v, c) setWall(v) end,
            },
            {


                kind = "button", label = "Trigger Teleport Wall",
                callback = function(c) wallGlitch() end,
            },
            {
                kind = "toggle", label = "Fall Protect", key = "power_fall", configKey = "fall",
                callback = function(v, c) setFall(v) end,
            },
        }
        if IS_TOUCH then
            for i = #ctx.render, 1, -1 do
                if ctx.render[i].key == "power_mouse" then table.remove(ctx.render, i) end
            end
        end
    end,
    unload = function(ctx)
        if ctx._cleanup then
            pcall(ctx._cleanup)
            ctx._cleanup = nil
        end
        Shared.setters.power = nil
        Shared.actions.espItem = function()
            Shared.actions.setMaster(not Shared.masterESP)
        end
        Shared.actions.mouse = nil
        Shared.actions.flyJump = nil
        Shared.actions.godCam = nil
        Shared.actions.aim = nil
        Shared.actions.autoZip = nil
        Shared.actions.wallTrigger = nil
    end,
})


local HOTKEY_DEFS = {
    { key = "espItem", display = "Global ESP Toggle", default = "P" },
    { key = "espNpc", display = "ESP NPC Toggle", default = "N" },
    { key = "autoZip", display = "Auto Zip", default = "U" },
    { key = "mouse", display = "Free Mouse", default = "M" },
    { key = "flyJump", display = "Fly Jump", default = "K" },
    { key = "godCam", display = "God Cam", default = "L" },
    { key = "aim", display = "Aim", default = "J" },
    { key = "wallTrigger", display = "Wall Trigger", default = "T" },
    { key = "minimize", display = "Minimize Window", default = "H" },
}
local HOTKEY_DEFAULTS = {}
for _, hk in ipairs(HOTKEY_DEFS) do
    HOTKEY_DEFAULTS["hk_" .. hk.key] = hk.default
end

local NAME_TO_DIGIT = {
    Zero = "0", One = "1", Two = "2", Three = "3", Four = "4",
    Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9",
}
local DIGIT_TO_NAME = {
    ["0"] = "Zero", ["1"] = "One", ["2"] = "Two", ["3"] = "Three", ["4"] = "Four",
    ["5"] = "Five", ["6"] = "Six", ["7"] = "Seven", ["8"] = "Eight", ["9"] = "Nine",
}
local function hotkeyMatches(bound, keyName)
    if not bound or bound == "" then return false end
    if bound:match("^%d$") then
        return DIGIT_TO_NAME[bound] == keyName
    end
    return bound == keyName
end

Window:CreateFeature({
    name = "Game05.Hotkey",
    targetApp = "Hotkey",
    config = HOTKEY_DEFAULTS,
    checker = function(ctx) return true end,
    init = function(ctx)
        local armedKey = nil
        ctx.state = { _note = "This app for PC only" }

        local function refreshDisplays()
            for _, hk in ipairs(HOTKEY_DEFS) do
                if hk.key == armedKey then
                    ctx.state["disp_" .. hk.key] = hk.display .. ": Press a key…"
                else
                    ctx.state["disp_" .. hk.key] = hk.display .. ": " .. tostring(ctx.state["hk_" .. hk.key] or hk.default)
                end
            end
        end

        for _, hk in ipairs(HOTKEY_DEFS) do
            local cfgKey = "hk_" .. hk.key
            local raw = tostring(ctx.config[cfgKey] or hk.default or "")
            local clean = raw:upper():gsub("[^A-Z0-9]", ""):sub(1, 1)
            if clean == "" then clean = hk.default end
            ctx.state[cfgKey] = clean
            ctx:Set(cfgKey, clean)
        end
        refreshDisplays()

        local function setArmed(key)
            armedKey = key
            refreshDisplays()
        end

        local manifest = {
            { kind = "section", label = "HOTKEYS (PC)" },
            { kind = "label", label = "Note", key = "_note" },
            { kind = "divider" },
        }
        for _, hk in ipairs(HOTKEY_DEFS) do
            local key = hk.key
            table.insert(manifest, {
                kind = "button",
                key = "disp_" .. key,
                callback = function(c)
                    if armedKey == key then
                        setArmed(nil)
                    else
                        setArmed(key)
                    end
                end,
            })
        end
        ctx.render = manifest

        ctx:Connect(UserInputService.InputBegan, function(input, processed)
            if armedKey then
                if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                if UserInputService:GetFocusedTextBox() then return end
                local name = input.KeyCode.Name
                if name == "Unknown" then return end
                local normalized
                if name:match("^[A-Z]$") then
                    normalized = name
                else
                    normalized = NAME_TO_DIGIT[name]
                end
                if normalized then
                    ctx.state["hk_" .. armedKey] = normalized
                    ctx:Set("hk_" .. armedKey, normalized)
                end
                setArmed(nil)
                return
            end

            if processed then return end
            if UserInputService:GetFocusedTextBox() then return end
            local kc = input.KeyCode
            if kc == Enum.KeyCode.Unknown then return end
            local name = kc.Name
            for _, hk in ipairs(HOTKEY_DEFS) do
                local bound = ctx.state["hk_" .. hk.key]
                if hotkeyMatches(bound, name) then
                    local action = Shared.actions[hk.key]
                    if action then
                        local ok, err = pcall(action)
                        if not ok then warn("[Game05] hotkey error:", err) end
                    end
                    break
                end
            end
        end)
    end,
    unload = function(ctx)
    end,
})




Window:OpenApp("How to use")