loadstring(game:HttpGet("https://raw.githubusercontent.com/mdhn2013/roblox-script/refs/heads/main/XaiG.lua"))()
if not XaiG then error("Critical file error") end

local Players =3D game:GetService("Players")
local RunService =3D game:GetService("RunService")
local UserInputService =3D game:GetService("UserInputService")
local CollectionService =3D game:GetService("CollectionService")
local ContextActionService =3D game:GetService("ContextActionService")
local HttpService =3D game:GetService("HttpService")
local ReplicatedStorage =3D game:GetService("ReplicatedStorage")

local LP =3D Players.LocalPlayer
local PG =3D LP:WaitForChild("PlayerGui")
local CoreGui =3D game:GetService("CoreGui")

local Window =3D XaiG.Window({
    name =3D "=F0=9F=91=91Xain01.gg",
    subtitle =3D "Criminal Simulator",
    configName =3D "game05_game",
    folded =3D true,
})

local function scriptEnv()
    if type(getgenv) =3D=3D "function" then
        local ok, e =3D pcall(getgenv)
        if ok and type(e) =3D=3D "table" then return e end
    end
    if type(_G) =3D=3D "table" then return _G end
    return nil
end

local function clearLoadedFlag()
    local e =3D scriptEnv()
    if e then e.XaiGLoaded =3D false end
end

do
    local rawDestroy =3D Window.Destroy
    Window.Destroy =3D function(self, ...)
        clearLoadedFlag()
        return rawDestroy(self, ...)
    end
    local rawShutdown =3D Window.Core and Window.Core.Shutdown
    if type(rawShutdown) =3D=3D "function" then
        local core =3D Window.Core
        core.Shutdown =3D function(c, ...)
            clearLoadedFlag()
            return rawShutdown(c, ...)
        end
    end
end

Window:CreateApp({ name =3D "How to use", icon =3D "=F0=9F=8E=88" })
Window:CreateApp({ name =3D "ESP Item", icon =3D "=F0=9F=92=B0" })
Window:CreateApp({ name =3D "ESP NPC", icon =3D "=F0=9F=95=B6=EF=B8=8F" })
Window:CreateApp({ name =3D "Power Up", icon =3D "=E2=AD=90" })
Window:CreateApp({ name =3D "Hotkey", icon =3D "=F0=9F=95=B9=EF=B8=8F" })

local Shared =3D {
    contexts =3D {},
    actions =3D {},
    setters =3D {},
    masterESP =3D true,
    gunShot =3D nil,
    gunFire =3D nil,
    aimAvailable =3D false,
    aimActive =3D false,
    aimTarget =3D nil,
    aimPos =3D nil,
}










local HL_BUDGET =3D 31


local NPC_HL_SHARE =3D 31
local VISIBLE_BUDGET =3D 200

Shared.arbiter =3D {
    cap =3D HL_BUDGET,
    frame =3D 0,
    used =3D 0,
    lastFrame =3D 0,
    share =3D {},
}

function Shared.arbiter.beginFrame()
    if Shared.arbiter.lastFrame ~=3D Shared.arbiter.frame then
        Shared.arbiter.lastFrame =3D Shared.arbiter.frame
        Shared.arbiter.used =3D 0
        table.clear(Shared.arbiter.share)
    end
end


function Shared.arbiter.claim(who, quota)
    Shared.arbiter.beginFrame()
    if Shared.arbiter.used &gt;=3D Shared.arbiter.cap then return false end
    if who then
        local n =3D Shared.arbiter.share[who] or 0
        if quota and n &gt;=3D quota then return false end
        Shared.arbiter.share[who] =3D n + 1
    end
    Shared.arbiter.used =3D Shared.arbiter.used + 1
    return true
end

RunService.Heartbeat:Connect(function()
    Shared.arbiter.frame =3D Shared.arbiter.frame + 1
    Shared.arbiter.lastFrame =3D Shared.arbiter.frame
    Shared.arbiter.used =3D 0
end)



function Shared.actions.setMaster(v)
    v =3D v =3D=3D true
    Shared.masterESP =3D v
    local pctx =3D Shared.contexts.power
    if pctx and pctx.state then
        pctx.state.power_master =3D v
        pctx:Set("master", v)
    else
        pcall(function()
            Window.Core:_setStored("Game05.PowerUp", "master", v)
            Window.Core:_queueSave()
        end)
    end
end


do
    local ok, stored =3D pcall(function()
        return Window.Core.Store:Get("Game05.PowerUp").master
    end)
    if ok and (stored =3D=3D true or stored =3D=3D false) then
        Shared.masterESP =3D stored
    end
end




Shared.actions.espItem =3D function()
    Shared.actions.setMaster(not Shared.masterESP)
end

Shared.actions.minimize =3D function()
    if Window.Device and not Window.Device.Destroyed then
        Window.Device:Minimize()
    end
end

local function overlayGui(name)
    local gui =3D Instance.new("ScreenGui")
    gui.Name =3D name
    gui.ResetOnSpawn =3D false
    gui.IgnoreGuiInset =3D true
    gui.ZIndexBehavior =3D Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder =3D 2147483646
    local placed =3D false
    pcall(function()
        gui.Parent =3D CoreGui
        placed =3D (gui.Parent =3D=3D CoreGui)
    end)
    if not placed then
        local ok, h =3D pcall(function() return gethui and gethui() end)
        if ok and h then
            pcall(function() gui.Parent =3D h; placed =3D true end)
        end
    end
    if not placed then
        gui.Parent =3D PG
    end
    return gui
end

local PALETTE =3D {
    Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 190, 70),
    Color3.fromRGB(120, 255, 140), Color3.fromRGB(90, 200, 255),
    Color3.fromRGB(190, 130, 255), Color3.fromRGB(255, 130, 220),
    Color3.fromRGB(255, 255, 255),
}
local function hashColor(k)
    local n =3D 0
    for i =3D 1, #k do n =3D (n * 31 + string.byte(k, i)) % 1000003 end
    return PALETTE[n % #PALETTE + 1]
end
local function money(n)
    return "$" .. tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,")=
:reverse():gsub("^,", "")
end

local CARDS =3D { CreditCard =3D true, GiftCard =3D true }
local STASH_KINDS =3D {
    MedKit =3D true, BananaPeel =3D true, Package =3D true, ACGas =3D true,=
 SpikeStrip =3D true,
    Jammer =3D true, TruckKey =3D true, HeliKeys =3D true, DesertMap =3D tr=
ue, SprayCan =3D true,
    Sponge =3D true, EmptyCan =3D true, Tool =3D true,
}
local function itemInfo(model)
    local kind =3D model:GetAttribute("Kind")
    if CARDS[kind] then
        local dn =3D model:GetAttribute("DisplayName")
        if not dn or dn =3D=3D "" then dn =3D kind end
        return "card:" .. dn, dn, true
    end
    local name =3D kind
    if not name or name =3D=3D "" then name =3D model:GetAttribute("Templat=
e") end
    if not name or name =3D=3D "" then name =3D model.Name end
    return "kind:" .. name, name, false
end
local function itemValue(model, card)
    if card then return math.huge end
    local v =3D model:GetAttribute("Value")
    if typeof(v) =3D=3D "number" and v &gt; 0 then return v end
    local fv =3D model:GetAttribute("FreeValue")
    if typeof(fv) =3D=3D "number" and fv &gt; 0 then return fv end
    return 0
end
local function stashable(m)
    local f =3D m:GetAttribute("Stashable")
    if f ~=3D nil then return f =3D=3D true end
    local kind =3D m:GetAttribute("Kind")
    if kind =3D=3D "Tool" then return true end
    if STASH_KINDS[kind] =3D=3D true then return true end
    if CARDS[kind] then return true end
    local w =3D m:GetAttribute("Weight") or 1
    if typeof(w) ~=3D "number" then w =3D 1 end
    if w &gt;=3D 2 then return false end
    local v =3D m:GetAttribute("Value") or 0
    local fv =3D m:GetAttribute("FreeValue") or 0
    if (typeof(v) =3D=3D "number" and v &gt; 0) or (typeof(fv) =3D=3D "numb=
er" and fv &gt; 0) then
        return true
    end
    return false
end

local NPC_COLORS =3D {
    Npc =3D Color3.fromRGB(140, 255, 160),
    Cop =3D Color3.fromRGB(90, 170, 255),
    Guard =3D Color3.fromRGB(255, 170, 70),
    Dog =3D Color3.fromRGB(255, 130, 220),
}
local function npcBody(m)
    local hrp =3D m:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:IsA("BasePart") then return hrp end
    local head =3D m:FindFirstChild("Head")
    if head and head:IsA("BasePart") then return head end
    return m.PrimaryPart
end
local function npcDead(m)
    if m:GetAttribute("Pose") =3D=3D "Out" then return true end
    local hum =3D m:FindFirstChildOfClass("Humanoid")
    return hum ~=3D nil and hum.Health &lt;=3D 0
end
local function npcKnocked(m)
    local untilAt =3D m:GetAttribute("KnockedOutUntil")
    if untilAt =3D=3D nil then return false end
    if typeof(untilAt) ~=3D "number" then return true end
    return untilAt &gt; workspace:GetServerTimeNow()
end


Window:CreateFeature({
    name =3D "Game05.HowToUse",
    targetApp =3D "How to use",
    config =3D {},
    checker =3D function(ctx) return true end,
    init =3D function(ctx)
        ctx.state =3D {}

        local IS_TOUCH =3D UserInputService.TouchEnabled and not UserInputS=
ervice.MouseEnabled

        local mouseKey =3D "M"
        local ok, stored =3D pcall(function()
            return Window.Core.Store:Get("Game05.Hotkey").hk_mouse
        end)
        if ok and type(stored) =3D=3D "string" and stored ~=3D "" then
            mouseKey =3D stored
        end
        local render =3D {
            { kind =3D "section", label =3D "HOW TO USE" },
        }
        if not IS_TOUCH then
            table.insert(render, {
                kind =3D "label",
                label =3D "Press " .. mouseKey .. " for mouse on/off.",
            })
        end
        table.insert(render, {
            kind =3D "label",
            label =3D "The rest are easy to learn.",
        })
        ctx.render =3D render
    end,
    unload =3D function(ctx) end,
})


Window:CreateFeature({
    name =3D "Game05.NpcESP",
    targetApp =3D "ESP NPC",
    config =3D {
        enabled =3D true,
        range =3D 300,
        lineOfSight =3D true,
        showDistance =3D false,
        tagNpc =3D true,
        tagCop =3D true,
        tagGuard =3D true,
        tagDog =3D true,
    },
    checker =3D function(ctx) return true end,
    init =3D function(ctx)
        Shared.contexts.npc =3D ctx

        ctx.state =3D {
            enabled =3D ctx.config.enabled ~=3D false,
            range =3D tonumber(ctx.config.range) or 300,
            lineOfSight =3D ctx.config.lineOfSight ~=3D false,
            showDistance =3D ctx.config.showDistance =3D=3D true,
            tagNpc =3D ctx.config.tagNpc ~=3D false,
            tagCop =3D ctx.config.tagCop ~=3D false,
            tagGuard =3D ctx.config.tagGuard ~=3D false,
            tagDog =3D ctx.config.tagDog ~=3D false,
        }

        local function tagOn(tag)
            if tag =3D=3D "Npc" then return ctx.state.tagNpc end
            if tag =3D=3D "Cop" then return ctx.state.tagCop end
            if tag =3D=3D "Guard" then return ctx.state.tagGuard end
            if tag =3D=3D "Dog" then return ctx.state.tagDog end
            return false
        end

        local npcGui =3D overlayGui("XaiGNpcGui")
        ctx:Track(npcGui)

        local lineLayer =3D Instance.new("Frame")
        lineLayer.Name =3D "XaiGNpcLines"
        lineLayer.Size =3D UDim2.fromScale(1, 1)
        lineLayer.BackgroundTransparency =3D 1
        lineLayer.BorderSizePixel =3D 0
        lineLayer.Active =3D false
        lineLayer.ZIndex =3D 1
        lineLayer.Parent =3D npcGui
        ctx:Track(lineLayer)

        local npcESPData =3D {}
        ctx._npcESPData =3D npcESPData

        local function buildNpcESP(m, tag, part)
            local col =3D NPC_COLORS[tag] or Color3.new(1, 1, 1)
            local head =3D m:FindFirstChild("Head")
            if not (head and head:IsA("BasePart")) then head =3D part end

            local hl =3D Instance.new("Highlight")
            hl.Name =3D "XaiGNpcHL"
            hl.Adornee =3D m
            hl.DepthMode =3D Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillColor =3D col
            hl.OutlineColor =3D col
            hl.FillTransparency =3D 0.75
            hl.OutlineTransparency =3D 0
            hl.Enabled =3D true




            hl.Parent =3D npcGui







            local bg =3D Instance.new("BillboardGui")
            bg.Name =3D "XaiGNpcTag"
            bg.Adornee =3D part
            bg.Size =3D UDim2.fromOffset(56, 18)
            bg.StudsOffset =3D Vector3.new(0, 3.2, 0)
            bg.AlwaysOnTop =3D true
            bg.LightInfluence =3D 0
            bg.MaxDistance =3D 0
            bg.Enabled =3D false
            bg.Parent =3D part

            local txt =3D Instance.new("TextLabel")
            txt.Size =3D UDim2.fromScale(1, 1)
            txt.Position =3D UDim2.fromOffset(0, 0)
            txt.BackgroundTransparency =3D 1
            txt.Font =3D Enum.Font.GothamBold
            txt.Text =3D ""
            txt.TextScaled =3D true
            txt.TextColor3 =3D col
            txt.TextStrokeColor3 =3D Color3.new(0, 0, 0)
            txt.TextStrokeTransparency =3D 0.2
            txt.Parent =3D bg

            local seg =3D Instance.new("Frame")
            seg.Name =3D "XaiGNpcLine"
            seg.AnchorPoint =3D Vector2.new(0.5, 0.5)
            seg.Size =3D UDim2.fromOffset(1, 1)
            seg.BackgroundColor3 =3D col
            seg.BackgroundTransparency =3D 0.3
            seg.BorderSizePixel =3D 0
            seg.Visible =3D false
            seg.ZIndex =3D 1
            seg.Parent =3D lineLayer

            return {
                hl =3D hl, bg =3D bg, txt =3D txt, line =3D seg,
                model =3D m, tag =3D tag, part =3D part, head =3D head,
                visible =3D false,
            }
        end

        local function destroyNpcESP(m)
            local rec =3D npcESPData[m]
            if not rec then return end
            pcall(function() rec.hl:Destroy() end)
            pcall(function() rec.bg:Destroy() end)
            pcall(function() rec.line:Destroy() end)
            if rec.rig then
                for _, f in ipairs(rec.rig) do pcall(function() f:Destroy()=
 end) end
                rec.rig =3D nil
            end
            npcESPData[m] =3D nil
        end



        local npcVisInterval =3D 0.2
        local npcVisNext =3D 0
        local RIG_LINKS =3D {
            { "Head", "UpperTorso" }, { "Head", "Torso" },
            { "UpperTorso", "LowerTorso" }, { "UpperTorso", "Torso" },
            { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerA=
rm" },
            { "LeftLowerArm", "LeftHand" }, { "UpperTorso", "RightUpperArm"=
 },
            { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "Right=
Hand" },
            { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerL=
eg" },
            { "LeftLowerLeg", "LeftFoot" }, { "LowerTorso", "RightUpperLeg"=
 },
            { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "Right=
Foot" },
            { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
            { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
        }

        local function rigFor(rec)
            if rec.rig then return rec.rig end
            local col =3D NPC_COLORS[rec.tag] or Color3.new(1, 1, 1)
            local rig =3D {}
            for k =3D 1, #RIG_LINKS do
                local f =3D Instance.new("Frame")
                f.Name =3D "XaiGNpcBone"
                f.AnchorPoint =3D Vector2.new(0.5, 0.5)
                f.Size =3D UDim2.fromOffset(1, 2)
                f.BackgroundColor3 =3D col
                f.BackgroundTransparency =3D 0.25
                f.BorderSizePixel =3D 0
                f.Visible =3D false
                f.ZIndex =3D 2
                f.Parent =3D lineLayer
                rig[k] =3D f
            end
            rec.rig =3D rig
            return rig
        end

        local function hideRig(rec)
            if not rec.rig then return end
            for _, f in ipairs(rec.rig) do
                if f.Visible then f.Visible =3D false end
            end
        end

        local function drawRig(rec, cam)
            local m =3D rec.model
            if not (m and m.Parent and cam) then return end
            local rig =3D rec.rig or rigFor(rec)
            for k =3D 1, #RIG_LINKS do
                local f, link =3D rig[k], RIG_LINKS[k]
                local a, b =3D m:FindFirstChild(link[1]), m:FindFirstChild(=
link[2])
                if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
                    local va =3D cam:WorldToViewportPoint(a.Position)
                    local vb =3D cam:WorldToViewportPoint(b.Position)
                    if va.Z &gt; 0 and vb.Z &gt; 0 then
                        local pa =3D Vector2.new(va.X, va.Y)
                        local pb =3D Vector2.new(vb.X, vb.Y)
                        local d =3D pb - pa
                        local len =3D d.Magnitude
                        if len &gt; 1 then
                            f.Size =3D UDim2.fromOffset(len, 2)
                            f.Position =3D UDim2.fromOffset((pa.X + pb.X) *=
 0.5, (pa.Y + pb.Y) * 0.5)
                            f.Rotation =3D math.deg(math.atan2(d.Y, d.X))
                            f.Visible =3D true
                        elseif f.Visible then
                            f.Visible =3D false
                        end
                    elseif f.Visible then
                        f.Visible =3D false
                    end
                elseif f.Visible then
                    f.Visible =3D false
                end
            end
        end

        local function applyDistanceVisibility()
            local show =3D ctx.state.showDistance ~=3D false
            for _, rec in pairs(npcESPData) do
                if rec.visible then
                    rec.txt.Visible =3D show
                end
            end
        end







        local NPC_SCAN_INTERVAL =3D 0.25
        local npcScanNext =3D 0
        local npcPool, npcOrder =3D {}, {}
        local npcCount =3D 0
        local npcSeen =3D {}
        local byDistCand =3D function(a, b) return a.dist &lt; b.dist end

        ctx:Connect(RunService.Heartbeat, function(dt)
            local enabled =3D ctx.state.enabled ~=3D false and Shared.maste=
rESP ~=3D false
            local char =3D LP.Character
            local hrp =3D char and char:FindFirstChild("HumanoidRootPart")
            local pos =3D hrp and hrp.Position or nil
            local now =3D os.clock()

            if enabled and pos then
                if now &gt;=3D npcScanNext then
                    npcScanNext =3D now + NPC_SCAN_INTERVAL
                    local r =3D ctx.state.range or 300
                    local r2 =3D r * r
                    npcCount =3D 0
                    for tag in pairs(NPC_COLORS) do
                        if tagOn(tag) then
                            local tagged =3D CollectionService:GetTagged(ta=
g)
                            for j =3D 1, #tagged do
                                local m =3D tagged[j]
                                if m:IsA("Model") and m:IsDescendantOf(work=
space)
                                    and not npcDead(m) and not npcKnocked(m=
) then
                                    local b =3D npcBody(m)
                                    if b then
                                        local d =3D b.Position - pos
                                        local d2 =3D d.X * d.X + d.Y * d.Y =
+ d.Z * d.Z
                                        if d2 &lt;=3D r2 then
                                            npcCount =3D npcCount + 1
                                            local c =3D npcPool[npcCount]
                                            if not c then
                                                c =3D {}
                                                npcPool[npcCount] =3D c
                                            end
                                            c.m, c.tag, c.part, c.dist =3D =
m, tag, b, d2
                                            npcOrder[npcCount] =3D c
                                        end
                                    end
                                end
                            end
                        end
                    end
                    for i =3D npcCount + 1, #npcOrder do npcOrder[i] =3D ni=
l end

                    if npcCount &gt; VISIBLE_BUDGET then table.sort(npcOrde=
r, byDistCand) end
                end
            else
                npcCount =3D 0
            end

            table.clear(npcSeen)
            for i =3D 1, math.min(npcCount, VISIBLE_BUDGET) do
                local c =3D npcOrder[i]
                local rec =3D npcESPData[c.m]
                if not rec then
                    rec =3D buildNpcESP(c.m, c.tag, c.part)
                    if rec then npcESPData[c.m] =3D rec end
                end
                if rec then






                    if not (rec.hl.Parent and rec.bg.Parent and rec.line.Pa=
rent) then
                        destroyNpcESP(c.m)
                    else
                        npcSeen[c.m] =3D true
                        rec.staleAt =3D nil
                        rec.visible =3D true
                        if rec.hl.Adornee ~=3D c.m then rec.hl.Adornee =3D =
c.m end


                        local wantHL =3D i &lt;=3D NPC_HL_SHARE
                        if rec.hl.Enabled ~=3D wantHL then rec.hl.Enabled =
=3D wantHL end
                        rec.showRig =3D not wantHL
                        local showDist =3D ctx.state.showDistance ~=3D fals=
e
                        if rec.txt.Visible ~=3D showDist then rec.txt.Visib=
le =3D showDist end
                        if not rec.bg.Enabled then rec.bg.Enabled =3D true =
end
                    end
                end
            end





            for m, rec in pairs(npcESPData) do
                if not npcSeen[m] then
                    if rec.visible then
                        rec.visible =3D false
                        pcall(function() rec.hl.Enabled =3D false end)
                        pcall(function() rec.bg.Enabled =3D false end)
                        pcall(function() rec.line.Visible =3D false end)
                        hideRig(rec)
                        rec.staleAt =3D now
                    elseif rec.staleAt and (now - rec.staleAt) &gt; 0.75 th=
en
                        destroyNpcESP(m)
                    end
                end
            end
        end)































        local FEET_NAMES =3D {
            "RightFoot", "LeftFoot", "Right Leg", "Left Leg",
            "RightLowerLeg", "LeftLowerLeg",
        }
        local FEET_DROP =3D Vector3.new(0, 2.6, 0)
        local function feetOf(rec)
            local f =3D rec.feet
            if f and f.Parent then return f.Position end
            rec.feet =3D nil
            local m =3D rec.model
            if not (m and m.Parent) then return nil end
            for i =3D 1, #FEET_NAMES do
                local p =3D m:FindFirstChild(FEET_NAMES[i])
                if p and p:IsA("BasePart") then
                    rec.feet =3D p
                    return p.Position
                end
            end
            local b =3D rec.part or npcBody(m)
            if not b then return nil end
            return b.Position - FEET_DROP
        end

        local NEAR_CLIP =3D 0.35
        local PIX_EPS =3D 0.5
        ctx:Connect(RunService.RenderStepped, function()
            local cam =3D workspace.CurrentCamera
            if not cam then return end

            local show =3D ctx.state.lineOfSight ~=3D false
            local vs =3D cam.ViewportSize





            local char =3D LP.Character
            local hrp =3D char and char:FindFirstChild("HumanoidRootPart")
            local fx =3D vs.X * 0.5
            local fy =3D vs.Y
            local camCF
            if show then camCF =3D cam.CFrame end

            local now =3D os.clock()
            local refreshText =3D now &gt;=3D npcVisNext
            if refreshText then npcVisNext =3D now + npcVisInterval end

            for _, rec in pairs(npcESPData) do
                local line, m =3D rec.line, rec.model
                local part =3D rec.part
                if rec.visible and m and m.Parent and not (part and part.Pa=
rent) then
                    part =3D npcBody(m)
                    rec.part =3D part
                end
                if camCF =3D=3D nil or not rec.visible or not line.Parent
                    or not (m and m.Parent) or not (part and part.Parent) t=
hen
                    if line.Visible then line.Visible =3D false end
                else
                    local pos =3D part.Position




                    local feet =3D feetOf(rec) or pos
                    local B =3D camCF:PointToObjectSpace(feet)
                    if -B.Z &lt; NEAR_CLIP then
                        if line.Visible then line.Visible =3D false end
                    else
                        local v =3D cam:WorldToViewportPoint(feet)
                        local sx, sy =3D v.X, v.Y
                        if sx &lt; 0 then sx =3D 0 elseif sx &gt; vs.X then=
 sx =3D vs.X end
                        if sy &lt; 0 then sy =3D 0 elseif sy &gt; vs.Y then=
 sy =3D vs.Y end

                        local dx, dy =3D sx - fx, sy - fy
                        local len =3D math.sqrt(dx * dx + dy * dy)
                        if len &gt; 1 then




                            local ox, oy, px, py =3D rec.fx, rec.fy, rec.sx=
, rec.sy
                            if not line.Visible or not ox or not oy or not =
px or not py
                                or math.abs(fx - ox) &gt; PIX_EPS
                                or math.abs(fy - oy) &gt; PIX_EPS
                                or math.abs(sx - px) &gt; PIX_EPS
                                or math.abs(sy - py) &gt; PIX_EPS then
                                line.Size =3D UDim2.fromOffset(len, 1)
                                line.Position =3D UDim2.fromOffset((fx + sx=
) * 0.5, (fy + sy) * 0.5)
                                line.Rotation =3D math.deg(math.atan2(dy, d=
x))
                                line.Visible =3D true
                                rec.fx, rec.fy, rec.sx, rec.sy =3D fx, fy, =
sx, sy
                            end
                        elseif line.Visible then
                            line.Visible =3D false
                        end

                        if refreshText and hrp then
                            local d =3D pos - hrp.Position
                            local dist =3D tostring(math.floor(
                                math.sqrt(d.X * d.X + d.Y * d.Y + d.Z * d.Z=
) + 0.5))
                            if rec.txt.Text ~=3D dist then rec.txt.Text =3D=
 dist end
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
            v =3D v =3D=3D true
            ctx.state.enabled =3D v
            ctx:Set("enabled", v)



            if v and Shared.masterESP =3D=3D false then
                Shared.actions.setMaster(true)
            end
        end

        Shared.actions.espNpc =3D function()
            setNpcEnabled(not ctx.state.enabled)
        end

        ctx.render =3D {
            { kind =3D "section", label =3D "NPC ESP" },
            {
                kind =3D "toggle", label =3D "Enable NPC ESP",
                key =3D "enabled", configKey =3D "enabled",
                callback =3D function(v, c) setNpcEnabled(v) end,
            },
            {
                kind =3D "slider", label =3D "NPC Range",
                key =3D "range", configKey =3D "range",
                min =3D 100, max =3D 750, step =3D 10,
                callback =3D function(v, c) c.state.range =3D v end,
            },
            {
                kind =3D "toggle", label =3D "Show Line of Sight",
                key =3D "lineOfSight", configKey =3D "lineOfSight",
                callback =3D function(v, c) c.state.lineOfSight =3D v end,
            },
            {
                kind =3D "toggle", label =3D "Show NPC Distance",
                key =3D "showDistance", configKey =3D "showDistance",
                callback =3D function(v, c)
                    c.state.showDistance =3D v
                    applyDistanceVisibility()
                end,
            },
            { kind =3D "divider" },
            { kind =3D "section", label =3D "NPC TAGS" },
            {
                kind =3D "toggle", label =3D "Npc", key =3D "tagNpc", confi=
gKey =3D "tagNpc",
                callback =3D function(v, c) c.state.tagNpc =3D v end,
            },
            {
                kind =3D "toggle", label =3D "Cop", key =3D "tagCop", confi=
gKey =3D "tagCop",
                callback =3D function(v, c) c.state.tagCop =3D v end,
            },
            {
                kind =3D "toggle", label =3D "Guard", key =3D "tagGuard", c=
onfigKey =3D "tagGuard",
                callback =3D function(v, c) c.state.tagGuard =3D v end,
            },
            {
                kind =3D "toggle", label =3D "Dog", key =3D "tagDog", confi=
gKey =3D "tagDog",
                callback =3D function(v, c) c.state.tagDog =3D v end,
            },
        }
    end,
    unload =3D function(ctx)
        for m in pairs(ctx._npcESPData or {}) do
            local rec =3D ctx._npcESPData[m]
            pcall(function() rec.hl:Destroy() end)
            pcall(function() rec.bg:Destroy() end)
            pcall(function() rec.line:Destroy() end)
            if rec.rig then
                for _, f in ipairs(rec.rig) do pcall(function() f:Destroy()=
 end) end
            end
        end
        ctx._npcESPData =3D nil
        Shared.actions.espNpc =3D nil
    end,
})


Window:CreateFeature({
    name =3D "Game05.ItemESP",
    targetApp =3D "ESP Item",
    config =3D {
        enabled =3D true,
        range =3D 300,
        itemsJson =3D "{}",
    },
    checker =3D function(ctx)
        return true
    end,
    init =3D function(ctx)
        Shared.contexts.item =3D ctx

        local items =3D {}
        pcall(function()
            local ok, decoded =3D pcall(HttpService.JSONDecode, HttpService=
, ctx.config.itemsJson or "{}")
            if ok and type(decoded) =3D=3D "table" then
                for k, v in pairs(decoded) do
                    if type(k) =3D=3D "string" and type(v) =3D=3D "boolean"=
 then items[k] =3D v end
                end
            end
        end)

        ctx.state =3D {
            enabled =3D ctx.config.enabled ~=3D false,
            range =3D tonumber(ctx.config.range) or 300,
        }

        local function persistItems()
            local ok, encoded =3D pcall(HttpService.JSONEncode, HttpService=
, items)
            if ok and type(encoded) =3D=3D "string" then
                ctx:Set("itemsJson", encoded)
            end
        end

        local manifest =3D {}
        ctx.render =3D manifest
        local kindEntries =3D {}




        local function selectEvery(v)
            v =3D v =3D=3D true
            for key, entry in pairs(kindEntries) do
                items[key] =3D v
                ctx.state[entry.key] =3D v
            end
            persistItems()
        end









        local EXPENSIVE_MIN =3D 1000

        local function expensiveSpecial(label, card)
            local nm =3D tostring(label or ""):lower():gsub("%s+", "")
            if card then



                return nm =3D=3D "blackcard" or nm =3D=3D "black"
            end
            return nm =3D=3D "desertmap" or nm =3D=3D "heistpiece"
        end

        local function selectExpensive()




            local picked =3D {}
            local loot =3D workspace:FindFirstChild("Loot")
            if loot then
                for _, m in ipairs(loot:GetChildren()) do
                    if m:IsA("Model") then
                        local key, label, card =3D itemInfo(m)
                        if not picked[key] then
                            local v =3D itemValue(m, false)
                            if (typeof(v) =3D=3D "number" and v &gt;=3D EXP=
ENSIVE_MIN)
                                or expensiveSpecial(label, card) then
                                picked[key] =3D true
                            end
                        end
                    end
                end
            end






            for key, entry in pairs(kindEntries) do
                if not picked[key] then
                    local ev =3D entry._value
                    if (typeof(ev) =3D=3D "number" and ev &gt;=3D EXPENSIVE=
_MIN)
                        or expensiveSpecial(entry._name, entry._card) then
                        picked[key] =3D true
                    end
                end
            end




            for key, entry in pairs(kindEntries) do
                items[key] =3D false
                ctx.state[entry.key] =3D false
            end
            for key in pairs(picked) do
                local entry =3D kindEntries[key]
                if entry then
                    items[key] =3D true
                    ctx.state[entry.key] =3D true
                end
            end
            persistItems()
        end


        ctx._items =3D items
        ctx._kindEntries =3D kindEntries
        ctx._kindCount =3D 0
        ctx._persistItems =3D persistItems
        ctx._selectEvery =3D selectEvery
        ctx._selectExpensive =3D selectExpensive



        local rebuildGrid
        local cellSize =3D 0

        local baseEntries =3D {
            { kind =3D "section", label =3D "ITEM ESP" },
            {
                kind =3D "toggle", label =3D "Enable Item ESP",
                key =3D "enabled", configKey =3D "enabled",
                callback =3D function(v, c) c.state.enabled =3D v end,
            },
            {
                kind =3D "slider", label =3D "Item Range",
                key =3D "range", configKey =3D "range",
                min =3D 100, max =3D 750, step =3D 10,
                callback =3D function(v, c)
                    c.state.range =3D v



                    if math.abs((tonumber(v) or 0) - cellSize) &gt;=3D 10 t=
hen
                        if rebuildGrid then rebuildGrid() end
                    end
                end,
            },
            { kind =3D "divider" },
            { kind =3D "section", label =3D "ITEM FILTERS" },
            {



                kind =3D "button", label =3D "Select All",
                callback =3D function(c) selectEvery(true) end,
            },
            {
                kind =3D "button", label =3D "Select None",
                callback =3D function(c) selectEvery(false) end,
            },
            {


                kind =3D "button", label =3D "Expensive Item",
                callback =3D function(c) selectExpensive() end,
            },
            { kind =3D "divider" },
        }



        local function kindLabel(name, stash, value)
            local s =3D (stash and "=E2=96=A3 " or "=E2=96=A2 ") .. name
            if value and value &gt; 0 then s =3D s .. "  " .. money(value) =
end
            return s
        end








        local NEW_KIND_MIN =3D 1000
        local function catalogNarrowed()
            for _, v in pairs(items) do
                if v =3D=3D false then return true end
            end
            return false
        end

        local function ensureKindEntry(key, displayName, stash, card, value=
)
            if kindEntries[key] then return end
            local stateKey =3D "item_" .. key
            local on =3D items[key] ~=3D false
            if on and catalogNarrowed() then
                on =3D (tonumber(value) or 0) &gt;=3D NEW_KIND_MIN
            end
            if items[key] =3D=3D nil then items[key] =3D on end
            if ctx.state[stateKey] =3D=3D nil then
                ctx.state[stateKey] =3D on
            end
            local name =3D tostring(displayName or key)
            if #name &gt; 24 then name =3D name:sub(1, 24) end
            ctx._kindCount =3D (ctx._kindCount or 0) + 1
            kindEntries[key] =3D {
                kind =3D "toggle",
                label =3D kindLabel(name, stash, value),
                _value =3D value or 0,
                key =3D stateKey,
                callback =3D function(v, c)
                    items[key] =3D v
                    c.state[stateKey] =3D v
                    persistItems()
                end,
                _card =3D card =3D=3D true,
                _stash =3D stash =3D=3D true,
                _name =3D name,
            }
        end

        local function rebuildManifest()
            table.clear(manifest)
            for _, e in ipairs(baseEntries) do table.insert(manifest, e) en=
d
            local sorted =3D {}
            for key in pairs(kindEntries) do table.insert(sorted, key) end
            table.sort(sorted, function(a, b)
                local x, y =3D kindEntries[a], kindEntries[b]
                if x._card ~=3D y._card then return x._card end
                if x._stash ~=3D y._stash then return x._stash end
                local nx, ny =3D x._name:lower(), y._name:lower()
                if nx ~=3D ny then return nx &lt; ny end
                return a &lt; b
            end)
            for _, key in ipairs(sorted) do table.insert(manifest, kindEntr=
ies[key]) end
        end
        rebuildManifest()

        local itemESPByModel =3D {}
        ctx._itemESPByModel =3D itemESPByModel








        local function destroyItemESP(model)
            local rec =3D itemESPByModel[model]
            if not rec then return end
            pcall(function() rec.bg:Destroy() end)
            itemESPByModel[model] =3D nil
        end



        local lootModels, lootSet =3D {}, {}
        local lootRef =3D nil

        local ITEM_SCAN_INTERVAL =3D 0.25
        local itemScanNext =3D 0








        local RERENDER_MIN =3D 2
        local rerenderAt =3D -RERENDER_MIN
        local rerenderPending =3D false

        local function rerenderItemPage()
            local clock =3D os.clock()
            if clock - rerenderAt &lt; RERENDER_MIN then
                rerenderPending =3D true
                return
            end
            rerenderAt =3D clock
            rerenderPending =3D false



            local core =3D Window.Core
            local record =3D core and core.Features and core.Features["Game=
05.ItemESP"]
            if record and record.Ctx =3D=3D ctx and core._installInjection =
then
                core:_installInjection(record)
                return
            end
            local rec =3D Window.Device.AppRecords["ESP Item"]
            if Window.Device.CurrentApp =3D=3D "ESP Item" and rec and rec.b=
uildFn then
                Window.Device:_renderAppPage(Window.Device.Apps["ESP Item"]=
, rec.buildFn)
            end
        end






        local function scanKinds(force)
            local now =3D os.clock()
            if not force and now &lt; itemScanNext then return false end
            itemScanNext =3D now + ITEM_SCAN_INTERVAL
            local list
            if lootRef then
                list =3D lootModels
            else
                local loot =3D workspace:FindFirstChild("Loot")
                if not loot then return false end
                list =3D loot:GetChildren()
            end
            local changed =3D false
            for i =3D 1, #list do
                local m =3D list[i]
                if m:IsA("Model") then
                    local key, label, card =3D itemInfo(m)
                    local value =3D card and 0 or itemValue(m, false)
                    local entry =3D kindEntries[key]
                    if not entry then
                        ensureKindEntry(key, label, stashable(m), card, val=
ue)
                        changed =3D true
                    elseif not card and value &gt; 0 and value ~=3D entry._=
value then











                        entry._value =3D value
                        entry.label =3D kindLabel(entry._name, entry._stash=
, value)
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









        local infoCache =3D setmetatable({}, { __mode =3D "k" })

        local function infoOf(m)
            local kind =3D m:GetAttribute("Kind")
            local sig =3D kind
            if not sig or sig =3D=3D "" then
                sig =3D m:GetAttribute("Template") or m.Name
            end
            local dn
            if CARDS[kind] then dn =3D m:GetAttribute("DisplayName") end
            local c =3D infoCache[m]
            if not (c and c.sig =3D=3D sig and c.dn =3D=3D dn) then
                local key, label, card =3D itemInfo(m)
                c =3D { sig =3D sig, dn =3D dn, key =3D key, label =3D labe=
l, card =3D card }
                infoCache[m] =3D c
            end
            local part =3D c.part
            if not (part and part.Parent) then
                part =3D m.PrimaryPart or m:FindFirstChildWhichIsA("BasePar=
t")
                c.part =3D part
                c.pos, c.posAt =3D nil, 0
            end
            if not part then return nil end





            local t =3D os.clock()
            if not c.pos or t - (c.posAt or 0) &gt; 1 then
                c.pos, c.posAt =3D part.Position, t
            end
            return c.key, c.label, c.card, part, c.pos
        end










        local grid, gridN =3D {}, {}
        local gridOf =3D setmetatable({}, { __mode =3D "k" })
        local lootIndex =3D {}
        local HASH_X, HASH_Y, HASH_Z =3D 73856093, 19349663, 83492791

        local function cellHashAt(p)
            return math.floor(p.X / cellSize) * HASH_X
                + math.floor(p.Y / cellSize) * HASH_Y
                + math.floor(p.Z / cellSize) * HASH_Z
        end

        local function gridInsert(m)
            if cellSize &lt;=3D 0 then cellSize =3D math.max(tonumber(ctx.s=
tate.range) or 300, 50) end
            local p
            local part =3D m.PrimaryPart or m:FindFirstChildWhichIsA("BaseP=
art")
            if part then
                p =3D part.Position
            else
                local ok, pivot =3D pcall(function() return m:GetPivot() en=
d)
                if ok and pivot then p =3D pivot.Position end
            end
            if not p then return end
            local key =3D cellHashAt(p)
            local bucket =3D grid[key]
            if not bucket then
                bucket =3D {}
                grid[key] =3D bucket
            end
            local n =3D (gridN[key] or 0) + 1
            bucket[n] =3D m
            gridN[key] =3D n
            gridOf[m] =3D key
        end

        local function gridRemove(m)
            local key =3D gridOf[m]
            if not key then return end
            gridOf[m] =3D nil
            local bucket =3D grid[key]
            local n =3D gridN[key] or 0
            if not bucket or n &lt;=3D 0 then return end
            for i =3D 1, n do
                if bucket[i] =3D=3D m then
                    bucket[i] =3D bucket[n]
                    bucket[n] =3D nil
                    gridN[key] =3D n - 1
                    return
                end
            end
        end

        function rebuildGrid()
            table.clear(grid)
            table.clear(gridN)
            table.clear(gridOf)
            cellSize =3D math.max(tonumber(ctx.state.range) or 300, 50)
            for i =3D 1, #lootModels do gridInsert(lootModels[i]) end
        end













        local GRID_REFRESH_INTERVAL =3D 5
        local gridRefreshAt =3D 0
        local gridCellX, gridCellY, gridCellZ
        local function refreshGridIfStale(pos)
            local cs =3D cellSize
            if cs &lt;=3D 0 then
                rebuildGrid()
                cs =3D cellSize
                if cs &lt;=3D 0 then return end
            end
            local px =3D math.floor(pos.X / cs)
            local py =3D math.floor(pos.Y / cs)
            local pz =3D math.floor(pos.Z / cs)
            local now =3D os.clock()
            if px =3D=3D gridCellX and py =3D=3D gridCellY and pz =3D=3D gr=
idCellZ
                and now &lt; gridRefreshAt then
                return
            end
            gridCellX, gridCellY, gridCellZ =3D px, py, pz
            gridRefreshAt =3D now + GRID_REFRESH_INTERVAL
            rebuildGrid()
        end

        local function lootAdd(m)
            if lootSet[m] or not m:IsA("Model") then return end
            lootSet[m] =3D true
            local n =3D #lootModels + 1
            lootModels[n] =3D m
            lootIndex[m] =3D n
            gridInsert(m)
        end

        local function lootRemove(m)
            if not lootSet[m] then return end
            lootSet[m] =3D nil
            gridRemove(m)

            local i =3D lootIndex[m]
            if i then
                local n =3D #lootModels
                local last =3D lootModels[n]
                lootModels[i] =3D last
                lootModels[n] =3D nil
                lootIndex[last] =3D i
                lootIndex[m] =3D nil
            end
            infoCache[m] =3D nil
            destroyItemESP(m)
        end

        local lootConns =3D {}
        local function bindLoot(loot)
            if lootRef =3D=3D loot then return end
            for i =3D 1, #lootConns do pcall(function() lootConns[i]:Discon=
nect() end) end
            table.clear(lootConns)
            table.clear(lootSet)
            table.clear(lootModels)
            table.clear(lootIndex)
            table.clear(grid)
            table.clear(gridN)
            table.clear(gridOf)
            lootRef =3D loot
            if not loot then return end
            local kids =3D loot:GetChildren()
            for i =3D 1, #kids do lootAdd(kids[i]) end
            lootConns[1] =3D loot.ChildAdded:Connect(lootAdd)
            lootConns[2] =3D loot.ChildRemoved:Connect(lootRemove)
        end
        bindLoot(workspace:FindFirstChild("Loot"))




        ctx:Connect(LP.CharacterAdded, function()
            gridCellX, gridCellY, gridCellZ =3D nil, nil, nil
            gridRefreshAt =3D 0
            buildGridNow()
        end)
        ctx:Connect(workspace.ChildAdded, function(ch)
            if ch.Name =3D=3D "Loot" then bindLoot(ch) end
        end)
        ctx:Connect(workspace.ChildRemoved, function(ch)
            if ch =3D=3D lootRef then
                bindLoot(nil)
                for m in pairs(itemESPByModel) do destroyItemESP(m) end
            end
        end)

        local candidates =3D {}
        local byDist =3D function(a, b) return a.dist &lt; b.dist end







        local function refillCandidates(pos, r2)
            local cn =3D 0
            if cellSize &lt;=3D 0 then return 0 end
            local cx =3D math.floor(pos.X / cellSize)
            local cy =3D math.floor(pos.Y / cellSize)
            local cz =3D math.floor(pos.Z / cellSize)
            for dx =3D -1, 1 do
                for dy =3D -1, 1 do
                    for dz =3D -1, 1 do
                        local key =3D (cx + dx) * HASH_X
                            + (cy + dy) * HASH_Y
                            + (cz + dz) * HASH_Z
                        local bucket, n =3D grid[key], gridN[key]
                        if bucket and n and n &gt; 0 then
                            for i =3D 1, n do
                                local m =3D bucket[i]
                                local k, label, card, part, wp =3D infoOf(m=
)
                                if k and part and wp and kindEntries[k] and=
 items[k] ~=3D false then
                                    local d =3D wp - pos
                                    local d2 =3D d.X * d.X + d.Y * d.Y + d.=
Z * d.Z
                                    if d2 &lt;=3D r2 then
                                        cn =3D cn + 1
                                        local c =3D candidates[cn]
                                        if not c then
                                            c =3D {}
                                            candidates[cn] =3D c
                                        end
                                        c.m, c.key, c.label, c.card, c.part=
, c.dist =3D
                                            m, k, label, card, part, d2
                                    end
                                end
                            end
                        end
                    end
                end
            end
            for i =3D cn + 1, #candidates do candidates[i] =3D nil end


            if cn &gt; VISIBLE_BUDGET then table.sort(candidates, byDist) e=
nd
            return cn
        end

















        local ITEM_LABELS =3D 40
        local SELECT_INTERVAL =3D 0.1
        local LABEL_OFFSET =3D Vector3.new(0, 1.6, 0)

        local itemGui =3D overlayGui("XaiGItemGui")
        ctx:Track(itemGui)














        local LABEL_EPS =3D 0.5




        local LABEL_MISS_LIMIT =3D 20



        local frameStamp =3D 0
        local staleScratch =3D {}

        local labelOf =3D setmetatable({}, { __mode =3D "k" })
        local labelState =3D setmetatable({}, { __mode =3D "k" })
        local freeLabels =3D {}
        local labelMade =3D 0

        local function newLabel()
            local l =3D Instance.new("TextLabel")
            l.AnchorPoint =3D Vector2.new(0.5, 1)
            l.Size =3D UDim2.fromOffset(160, 16)
            l.BackgroundTransparency =3D 1
            l.Font =3D Enum.Font.GothamBold
            l.TextSize =3D 13
            l.TextStrokeTransparency =3D 0.7
            l.TextStrokeColor3 =3D Color3.new(0, 0, 0)
            l.Text =3D ""
            l.Visible =3D false
            l.Parent =3D itemGui
            labelMade =3D labelMade + 1




            labelState[l] =3D { px =3D 0, py =3D 0, stamp =3D 0, miss =3D 0=
, text =3D false }
            return l
        end

        local function acquireLabel(m, v, s)
            local n =3D #freeLabels
            local l =3D freeLabels[n]
            if l then
                freeLabels[n] =3D nil
            else
                l =3D newLabel()
            end
            local st =3D labelState[l]
            st.px, st.py =3D v.X, v.Y
            st.stamp =3D frameStamp
            st.miss =3D 0
            st.text =3D s.text
            labelOf[m] =3D l


            l.Position =3D UDim2.fromOffset(v.X, v.Y)
            l.Text =3D s.text
            l.TextColor3 =3D s.color
            l.Visible =3D true
            return l
        end

        local function releaseLabel(l)
            if l.Visible then l.Visible =3D false end
            freeLabels[#freeLabels + 1] =3D l
        end




        local textCache =3D setmetatable({}, { __mode =3D "k" })

        local sel, selN =3D {}, 0
        local selNext =3D 0

        ctx:Connect(RunService.Heartbeat, function()
            local now =3D os.clock()
            if now &lt; selNext then return end
            selNext =3D now + SELECT_INTERVAL

            local enabled =3D ctx.state.enabled ~=3D false and Shared.maste=
rESP ~=3D false
            local char =3D LP.Character
            local hrp =3D char and char:FindFirstChild("HumanoidRootPart")
            local pos =3D hrp and hrp.Position or nil
            if not enabled or not pos then
                selN =3D 0
                return
            end


            scanKinds()

            if rerenderPending then rerenderItemPage() end




            refreshGridIfStale(pos)

            local r =3D ctx.state.range or 300
            local cn =3D refillCandidates(pos, r * r)


            if cn &gt; ITEM_LABELS then table.sort(candidates, byDist) end
            local lim =3D cn &lt; ITEM_LABELS and cn or ITEM_LABELS
            for i =3D 1, lim do
                local c =3D candidates[i]
                local tc =3D textCache[c.m]
                local v =3D itemValue(c.m, c.card)
                if typeof(v) ~=3D "number" or v &lt;=3D 0 or v =3D=3D math.=
huge then v =3D 0 end
                if not tc or tc.v ~=3D v or tc.label ~=3D c.label then
                    tc =3D {
                        v =3D v,
                        label =3D c.label,
                        text =3D (v &gt; 0) and (c.label .. "  " .. money(v=
)) or c.label,
                        color =3D hashColor(c.key),
                    }
                    textCache[c.m] =3D tc
                end
                local s =3D sel[i]
                if not s then
                    s =3D {}
                    sel[i] =3D s
                end
                s.m, s.part, s.text, s.color =3D c.m, c.part, tc.text, tc.c=
olor
            end
            for i =3D lim + 1, selN do
                local s =3D sel[i]
                if s then s.part =3D nil end
            end
            selN =3D lim
        end)











        ctx:Connect(RunService.RenderStepped, function()
            local cam =3D workspace.CurrentCamera
            if not cam then return end
            local vs =3D cam.ViewportSize
            frameStamp =3D frameStamp + 1
            local stamp =3D frameStamp

            for i =3D 1, selN do
                local s =3D sel[i]
                local part =3D s.part
                if part and part.Parent then
                    local v =3D cam:WorldToViewportPoint(part.Position + LA=
BEL_OFFSET)
                    if v.Z &gt; 0 and v.X &gt; -90 and v.X &lt; vs.X + 90
                        and v.Y &gt; -20 and v.Y &lt; vs.Y + 20 then
                        local l =3D labelOf[s.m]
                        if l then
                            local st =3D labelState[l]
                            st.stamp =3D stamp
                            local dx =3D v.X - st.px
                            local dy =3D v.Y - st.py
                            if dx &gt; LABEL_EPS or dx &lt; -LABEL_EPS
                                or dy &gt; LABEL_EPS or dy &lt; -LABEL_EPS =
then
                                st.px, st.py =3D v.X, v.Y
                                l.Position =3D UDim2.fromOffset(v.X, v.Y)
                            end
                            if st.text ~=3D s.text then
                                st.text =3D s.text
                                l.Text =3D s.text
                                l.TextColor3 =3D s.color
                            end
                            if not l.Visible then l.Visible =3D true end
                        else


                            acquireLabel(s.m, v, s)
                        end
                    end
                end
            end



            local sn =3D 0
            for m, l in pairs(labelOf) do
                local st =3D labelState[l]
                if st and st.stamp ~=3D stamp then





                    if l.Visible then l.Visible =3D false end
                    st.miss =3D st.miss + 1
                    if st.miss &gt;=3D LABEL_MISS_LIMIT then
                        sn =3D sn + 1
                        staleScratch[sn] =3D m
                    end
                end
            end
            for i =3D 1, sn do
                local m =3D staleScratch[i]
                local l =3D labelOf[m]
                if l then
                    labelOf[m] =3D nil




                    releaseLabel(l)
                end
                staleScratch[i] =3D nil
            end
        end)
    end,
    unload =3D function(ctx)
        for model in pairs(ctx._itemESPByModel or {}) do
            local rec =3D ctx._itemESPByModel[model]
            pcall(function() rec.bg:Destroy() end)
        end
        ctx._itemESPByModel =3D nil
    end,
})


Window:CreateFeature({
    name =3D "Game05.PowerUp",
    targetApp =3D "Power Up",
    config =3D {
        master =3D true,
        autoZip =3D true,
        flyJump =3D false,
        godCam =3D false,
        aim =3D false,
        wall =3D false,
        fall =3D false,
    },
    checker =3D function(ctx)
        local shared =3D ReplicatedStorage:FindFirstChild("Shared")
        if not shared then return false, "Shared folder missing" end
        local gunShot =3D shared:FindFirstChild("GunShot")
        if not gunShot then return false, "GunShot module missing" end
        local ok, mod =3D pcall(require, gunShot)
        if not ok or type(mod) ~=3D "table" or not mod.GUNS then
            return false, "GunShot module invalid"
        end
        Shared.gunShot =3D mod

        local remotes =3D ReplicatedStorage:FindFirstChild("Remotes")
        if not remotes then return false, "Remotes folder missing" end
        local gunFire =3D remotes:FindFirstChild("GunFire")
        if not gunFire or not gunFire:IsA("RemoteEvent") then
            return false, "GunFire remote missing"
        end
        Shared.gunFire =3D gunFire
        Shared.aimAvailable =3D true
        return true
    end,
    init =3D function(ctx)
        Shared.contexts.power =3D ctx
        Shared.masterESP =3D ctx.config.master ~=3D false

        local IS_TOUCH =3D UserInputService.TouchEnabled and not UserInputS=
ervice.MouseEnabled

        ctx.state =3D {
            power_master =3D Shared.masterESP,
            power_autoZip =3D ctx.config.autoZip ~=3D false,
            power_mouse =3D true,
            power_flyJump =3D ctx.config.flyJump =3D=3D true,
            power_godCam =3D ctx.config.godCam =3D=3D true,
            power_aim =3D ctx.config.aim =3D=3D true,
            power_wall =3D ctx.config.wall =3D=3D true,
            power_fall =3D ctx.config.fall =3D=3D true,
        }



        Shared.actions.setMaster(ctx.state.power_master)

        local powerGui =3D overlayGui("XaiGPowerGui")
        ctx:Track(powerGui)


        local ZIPTIE_DIST =3D 24
        local prompts =3D {}
        local fired =3D {}
        local function tie(p)
            if not p.Parent or not p.Enabled then return end
            if p.MaxActivationDistance ~=3D ZIPTIE_DIST then
                p.MaxActivationDistance =3D ZIPTIE_DIST
                p.RequiresLineOfSight =3D false
                p.Exclusivity =3D Enum.ProximityPromptExclusivity.AlwaysSho=
w
                p.HoldDuration =3D 0
            end
            pcall(function() p:InputHoldBegin() end)
            task.defer(function()
                if p.Parent then pcall(function() p:InputHoldEnd() end) end
            end)
        end
        local function trackPrompt(d)
            if d:IsA("ProximityPrompt") and d.Name =3D=3D "ZipTiePrompt" th=
en
                prompts[d] =3D true
            end
        end
        ctx:Connect(workspace.DescendantAdded, trackPrompt)
        for _, d in ipairs(workspace:GetDescendants()) do trackPrompt(d) en=
d

        ctx:Connect(RunService.Heartbeat, function(dt)
            if not ctx.state.power_autoZip then return end
            local now =3D os.clock()
            for p in pairs(prompts) do
                if not p.Parent then
                    prompts[p] =3D nil
                    fired[p] =3D nil
                elseif p.Enabled then
                    local lastTry =3D fired[p] or 0
                    if now - lastTry &gt;=3D 0.2 then
                        fired[p] =3D now
                        tie(p)
                    end
                end
            end
        end)


        local savedCam
        local mouseBound =3D false
        local function forceMouse()
            pcall(function()
                if LP.CameraMode ~=3D Enum.CameraMode.Classic then
                    LP.CameraMode =3D Enum.CameraMode.Classic
                end
            end)
            UserInputService.MouseBehavior =3D Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled =3D true
        end
        local function setMouse(onoff)
            if IS_TOUCH then
                ctx.state.power_mouse =3D false
                return
            end
            ctx.state.power_mouse =3D onoff
            if onoff then
                savedCam =3D LP.CameraMode
                forceMouse()
                if not mouseBound then
                    RunService:BindToRenderStep("Game05Mouse", Enum.RenderP=
riority.Last.Value, forceMouse)
                    mouseBound =3D true
                end
            else
                if mouseBound then
                    RunService:UnbindFromRenderStep("Game05Mouse")
                    mouseBound =3D false
                end
                pcall(function() LP.CameraMode =3D savedCam or Enum.CameraM=
ode.Classic end)
            end
        end
        Shared.actions.mouse =3D function() setMouse(not ctx.state.power_mo=
use) end


        local flyConn
        local function setFly(onoff)
            ctx.state.power_flyJump =3D onoff
            ctx:Set("flyJump", onoff)
            if onoff then
                if not flyConn then
                    flyConn =3D UserInputService.JumpRequest:Connect(functi=
on()
                        local c =3D LP.Character
                        local h =3D c and c:FindFirstChildWhichIsA("Humanoi=
d")
                        if h then h:ChangeState(Enum.HumanoidStateType.Jump=
ing) end
                    end)
                end
            elseif flyConn then
                flyConn:Disconnect()
                flyConn =3D nil
            end
        end
        Shared.actions.flyJump =3D function() setFly(not ctx.state.power_fl=
yJump) end


        local FCCam =3D workspace.CurrentCamera
        ctx:Connect(workspace:GetPropertyChangedSignal("CurrentCamera"), fu=
nction()
            local c =3D workspace.CurrentCamera
            if c then FCCam =3D c end
        end)

        local Spring =3D {}
        Spring.__index =3D Spring
        function Spring.new(freq, pos)
            local s =3D setmetatable({}, Spring)
            s.f, s.p, s.v =3D freq, pos, pos * 0
            return s
        end
        function Spring:Update(dt, goal)
            local f =3D self.f * 2 * math.pi
            local p0, v0 =3D self.p, self.v
            local offset =3D goal - p0
            local decay =3D math.exp(-f * dt)
            self.p =3D goal + (v0 * dt - offset * (f * dt + 1)) * decay
            self.v =3D (f * dt * (offset * f - v0) + v0) * decay
            return self.p
        end
        function Spring:Reset(pos) self.p, self.v =3D pos, pos * 0 end

        local cameraPos =3D Vector3.new()
        local cameraRot =3D Vector2.new()
        local cameraFov =3D 70
        local fcRunning =3D false
        local velSpring =3D Spring.new(5, Vector3.new())
        local panSpring =3D Spring.new(5, Vector2.new())
        local keyboard =3D { W =3D 0, A =3D 0, S =3D 0, D =3D 0, E =3D 0, Q=
 =3D 0, Up =3D 0, Down =3D 0 }
        local mouseDelta =3D Vector2.new()
        local navSpeed =3D 1
        local NAV_KEYBOARD_SPEED =3D Vector3.new(1, 1, 1)
        local PAN_MOUSE_SPEED =3D Vector2.new(1, 1) * (math.pi / 64)
        local NAV_ADJ_SPEED =3D 0.75
        local NAV_SHIFT_MUL =3D 0.25

        local fcLook =3D Instance.new("Frame")
        fcLook.Size =3D UDim2.fromScale(1, 1)
        fcLook.BackgroundTransparency =3D 1
        fcLook.BorderSizePixel =3D 0
        fcLook.Active =3D true
        fcLook.Visible =3D false
        fcLook.ZIndex =3D 1
        fcLook.Parent =3D powerGui
        ctx:Track(fcLook)

        local fcPad =3D Instance.new("Frame")
        fcPad.Size =3D UDim2.fromOffset(170, 170)
        fcPad.Position =3D UDim2.new(0, 18, 1, -194)
        fcPad.BackgroundTransparency =3D 1
        fcPad.Visible =3D false
        fcPad.ZIndex =3D 3
        fcPad.Parent =3D powerGui
        ctx:Track(fcPad)

        local fcVertical =3D Instance.new("Frame")
        fcVertical.Size =3D UDim2.fromOffset(58, 122)
        fcVertical.Position =3D UDim2.new(1, -76, 1, -146)
        fcVertical.BackgroundTransparency =3D 1
        fcVertical.Visible =3D false
        fcVertical.ZIndex =3D 3
        fcVertical.Parent =3D powerGui
        ctx:Track(fcVertical)

        local fcExit =3D Instance.new("TextButton")
        fcExit.Size =3D UDim2.fromOffset(92, 34)
        fcExit.Position =3D UDim2.new(1, -106, 0, 14)
        fcExit.BackgroundColor3 =3D Color3.fromRGB(120, 40, 40)
        fcExit.BackgroundTransparency =3D 0.1
        fcExit.BorderSizePixel =3D 0
        fcExit.Text =3D "EXIT CAM"
        fcExit.TextSize =3D 12
        fcExit.Font =3D Enum.Font.GothamBold
        fcExit.TextColor3 =3D Color3.fromRGB(255, 230, 230)
        fcExit.AutoButtonColor =3D false
        fcExit.Visible =3D false
        fcExit.ZIndex =3D 4
        fcExit.Parent =3D powerGui
        ctx:Track(fcExit)
        do
            local c =3D Instance.new("UICorner")
            c.CornerRadius =3D UDim.new(0, 6)
            c.Parent =3D fcExit
        end

        local function moveButton(parent, label, key, x, y)
            local b =3D Instance.new("TextButton")
            b.Size =3D UDim2.fromOffset(54, 54)
            b.Position =3D UDim2.fromOffset(x, y)
            b.BackgroundColor3 =3D Color3.fromRGB(25, 28, 36)
            b.BackgroundTransparency =3D 0.22
            b.BorderSizePixel =3D 0
            b.Text =3D label
            b.TextSize =3D 20
            b.Font =3D Enum.Font.GothamBold
            b.TextColor3 =3D Color3.fromRGB(235, 240, 255)
            b.AutoButtonColor =3D false
            b.ZIndex =3D 4
            b.Parent =3D parent
            do
                local c =3D Instance.new("UICorner")
                c.CornerRadius =3D UDim.new(1, 0)
                c.Parent =3D b
                local s =3D Instance.new("UIStroke")
                s.Color =3D Color3.fromRGB(100, 120, 150)
                s.Transparency =3D 0.35
                s.Parent =3D b
            end
            ctx:Track(b)
            ctx:Connect(b.InputBegan, function(input)
                if input.UserInputType =3D=3D Enum.UserInputType.Touch
                    or input.UserInputType =3D=3D Enum.UserInputType.MouseB=
utton1 then
                    keyboard[key] =3D 1
                    b.BackgroundTransparency =3D 0
                end
            end)
            ctx:Connect(b.InputEnded, function(input)
                if input.UserInputType =3D=3D Enum.UserInputType.Touch
                    or input.UserInputType =3D=3D Enum.UserInputType.MouseB=
utton1 then
                    keyboard[key] =3D 0
                    b.BackgroundTransparency =3D 0.22
                end
            end)
        end
        moveButton(fcPad, "=E2=96=B2", "W", 58, 0)
        moveButton(fcPad, "=E2=97=80", "A", 0, 58)
        moveButton(fcPad, "=E2=96=BC", "S", 58, 58)
        moveButton(fcPad, "=E2=96=B6", "D", 116, 58)
        moveButton(fcVertical, "+", "E", 2, 0)
        moveButton(fcVertical, "=E2=88=92", "Q", 2, 64)

        local lookTouch =3D nil
        ctx:Connect(fcLook.InputBegan, function(input)
            if input.UserInputType =3D=3D Enum.UserInputType.Touch and not =
lookTouch then
                lookTouch =3D input
            end
        end)
        ctx:Connect(fcLook.InputChanged, function(input)
            if input =3D=3D lookTouch and input.UserInputType =3D=3D Enum.U=
serInputType.Touch then
                local d =3D input.Delta
                mouseDelta =3D mouseDelta + Vector2.new(-d.Y, -d.X)
            end
        end)
        ctx:Connect(UserInputService.InputEnded, function(input)
            if input =3D=3D lookTouch then lookTouch =3D nil end
        end)

        local function InputVel(dt)
            navSpeed =3D math.clamp(navSpeed + dt * (keyboard.Up - keyboard=
.Down) * NAV_ADJ_SPEED, 0.01, 4)
            local kKeyboard =3D Vector3.new(
                keyboard.D - keyboard.A,
                keyboard.E - keyboard.Q,
                keyboard.S - keyboard.W
            ) * NAV_KEYBOARD_SPEED
            local shift =3D UserInputService:IsKeyDown(Enum.KeyCode.LeftShi=
ft)
            return kKeyboard * (navSpeed * (shift and NAV_SHIFT_MUL or 1))
        end
        local function InputPan()
            local kMouse =3D mouseDelta * PAN_MOUSE_SPEED
            mouseDelta =3D Vector2.new()
            return kMouse
        end

        local INPUT_PRIORITY =3D Enum.ContextActionPriority.High.Value
        local function Keypress(_, state, input)
            keyboard[input.KeyCode.Name] =3D state =3D=3D Enum.UserInputSta=
te.Begin and 1 or 0
            return Enum.ContextActionResult.Sink
        end
        local function MousePan(_, _, input)
            local d =3D input.Delta
            mouseDelta =3D Vector2.new(-d.Y, -d.X)
            return Enum.ContextActionResult.Sink
        end
        local function Zero(t) for k in pairs(t) do t[k] =3D 0 end end

        local function StartCapture()
            ContextActionService:BindActionAtPriority("Game05FreecamKeyboar=
d", Keypress, false, INPUT_PRIORITY,
                Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCod=
e.D,
                Enum.KeyCode.E, Enum.KeyCode.Q, Enum.KeyCode.Up, Enum.KeyCo=
de.Down)
            ContextActionService:BindActionAtPriority("Game05FreecamMousePa=
n", MousePan, false, INPUT_PRIORITY,
                Enum.UserInputType.MouseMovement)
            if UserInputService.TouchEnabled then
                fcLook.Visible =3D true
                fcPad.Visible =3D true
                fcVertical.Visible =3D true
                fcExit.Visible =3D true
            end
        end
        local function StopCapture()
            navSpeed =3D 1
            Zero(keyboard)
            mouseDelta =3D Vector2.new()
            lookTouch =3D nil
            ContextActionService:UnbindAction("Game05FreecamKeyboard")
            ContextActionService:UnbindAction("Game05FreecamMousePan")
            fcLook.Visible =3D false
            fcPad.Visible =3D false
            fcVertical.Visible =3D false
            fcExit.Visible =3D false
        end

        local focusParams =3D RaycastParams.new()
        focusParams.FilterType =3D Enum.RaycastFilterType.Exclude
        local function GetFocusDistance(cf)
            local znear =3D 0.1
            local vp =3D FCCam.ViewportSize
            local projy =3D 2 * math.tan(math.rad(FCCam.FieldOfView) / 2)
            local projx =3D vp.X / vp.Y * projy
            local fx, fy, fz =3D cf.RightVector, cf.UpVector, cf.LookVector
            focusParams.FilterDescendantsInstances =3D { LP.Character }
            local minVect =3D Vector3.new()
            local minDist =3D 512
            for x =3D 0, 1, 0.5 do
                for y =3D 0, 1, 0.5 do
                    local offset =3D fx * ((x - 0.5) * projx) - fy * ((y - =
0.5) * projy) + fz
                    local origin =3D cf.Position + offset * znear
                    local hit =3D workspace:Raycast(origin, offset.Unit * m=
inDist, focusParams)
                    local dist =3D hit and (hit.Position - origin).Magnitud=
e or minDist
                    if minDist &gt; dist then
                        minDist =3D dist
                        minVect =3D offset.Unit
                    end
                end
            end
            return fz:Dot(minVect) * minDist
        end

        local function StepFreecam(dt)
            if not FCCam then return end
            local vel =3D velSpring:Update(dt, InputVel(dt))
            local pan =3D panSpring:Update(dt, InputPan())
            local zoomFactor =3D math.sqrt(math.tan(math.rad(35)) / math.ta=
n(math.rad(FCCam.FieldOfView / 2)))
            cameraRot =3D cameraRot + pan * Vector2.new(0.75, 1) * 8 * (dt =
/ zoomFactor)
            cameraRot =3D Vector2.new(
                math.clamp(cameraRot.X, -math.rad(90), math.rad(90)),
                cameraRot.Y % (2 * math.pi)
            )
            local cf =3D CFrame.new(cameraPos) * CFrame.fromOrientation(cam=
eraRot.X, cameraRot.Y, 0)
                * CFrame.new(vel * Vector3.new(1, 1, 1) * 64 * dt)
            cameraPos =3D cf.Position
            FCCam.CFrame =3D cf
            FCCam.Focus =3D cf * CFrame.new(0, 0, -GetFocusDistance(cf))
            FCCam.FieldOfView =3D cameraFov
        end

        local savedFCState =3D {}
        local function PushState()
            savedFCState.fov =3D FCCam.FieldOfView
            FCCam.FieldOfView =3D 70
            savedFCState.type =3D FCCam.CameraType
            FCCam.CameraType =3D Enum.CameraType.Custom
            savedFCState.cf =3D FCCam.CFrame
            savedFCState.focus =3D FCCam.Focus
            savedFCState.icon =3D UserInputService.MouseIconEnabled
            UserInputService.MouseIconEnabled =3D true
            savedFCState.behavior =3D UserInputService.MouseBehavior
            UserInputService.MouseBehavior =3D Enum.MouseBehavior.Default
        end
        local function PopState()
            FCCam.FieldOfView =3D savedFCState.fov or 70
            FCCam.CameraType =3D savedFCState.type or Enum.CameraType.Custo=
m
            if savedFCState.cf then FCCam.CFrame =3D savedFCState.cf end
            if savedFCState.focus then FCCam.Focus =3D savedFCState.focus e=
nd
            UserInputService.MouseIconEnabled =3D savedFCState.icon =3D=3D =
true
            UserInputService.MouseBehavior =3D savedFCState.behavior or Enu=
m.MouseBehavior.LockCenter
        end

        local function StopFreecam()
            if not fcRunning then return end
            StopCapture()
            RunService:UnbindFromRenderStep("Game05Freecam")
            PopState()
            fcRunning =3D false
        end
        local function StartFreecam()
            if fcRunning then StopFreecam() end
            if not FCCam then FCCam =3D workspace.CurrentCamera end
            if not FCCam then return false end
            local cf =3D FCCam.CFrame
            cameraRot =3D Vector2.new()
            cameraPos =3D cf.Position
            cameraFov =3D FCCam.FieldOfView
            velSpring:Reset(Vector3.new())
            panSpring:Reset(Vector2.new())
            PushState()
            RunService:BindToRenderStep("Game05Freecam", Enum.RenderPriorit=
y.Camera.Value, StepFreecam)
            StartCapture()
            fcRunning =3D true
            return true
        end

        local function setFC(onoff)
            ctx.state.power_godCam =3D onoff
            ctx:Set("godCam", onoff)
            if onoff then
                if not fcRunning and not StartFreecam() then
                    ctx.state.power_godCam =3D false
                    ctx:Set("godCam", false)
                end
            else
                StopFreecam()
            end
        end
        Shared.actions.godCam =3D function() setFC(not ctx.state.power_godC=
am) end

        ctx:Connect(fcExit.MouseButton1Click, function() setFC(false) end)


        local AIM_RANGE =3D 250
        local AIM_TAGS =3D { "Npc", "Cop", "Guard", "Dog" }
        local AIM_FOV =3D 70
        local AIM_COS =3D math.cos(math.rad(AIM_FOV / 2))
        local AIM_PARTS =3D { "Head", "UpperTorso", "Torso", "HumanoidRootP=
art" }

        local function rigOf(m)
            if m:FindFirstChildOfClass("Humanoid") then return m end
            for _, d in ipairs(m:GetChildren()) do
                if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") t=
hen return d end
            end
            return m
        end
        local function humanoidOf(m) return rigOf(m):FindFirstChildOfClass(=
"Humanoid") end
        local function partOf(m)
            local rig =3D rigOf(m)
            for i =3D 1, #AIM_PARTS do
                local p =3D rig:FindFirstChild(AIM_PARTS[i])
                if p and p:IsA("BasePart") then return p end
            end
            local primary =3D rig.PrimaryPart
            if primary and primary:IsA("BasePart") then return primary end
            return nil
        end
        local function aimKnocked(m)
            local untilAt =3D m:GetAttribute("KnockedOutUntil")
            if untilAt =3D=3D nil then return false end
            if typeof(untilAt) ~=3D "number" then return true end
            return untilAt &gt; workspace:GetServerTimeNow()
        end

        local aimParams =3D RaycastParams.new()
        aimParams.FilterType =3D Enum.RaycastFilterType.Exclude
        local function corpseOf(inst)
            local md =3D inst
            while md and md ~=3D workspace do
                if md:IsA("Model") then
                    local h =3D md:FindFirstChildOfClass("Humanoid")
                    if h and h.Health &lt;=3D 0 then return md end
                end
                md =3D md.Parent
            end
            return nil
        end
        local function clearLine(origin, d, target)
            local work =3D {}
            local base =3D aimParams.FilterDescendantsInstances
            for i =3D 1, #base do work[i] =3D base[i] end
            local n =3D #work
            for _ =3D 1, 6 do
                aimParams.FilterDescendantsInstances =3D work
                local hit =3D workspace:Raycast(origin, d, aimParams)
                if not hit then return false end
                if hit.Instance:IsDescendantOf(target) then return true end
                local corpse =3D corpseOf(hit.Instance)
                if not corpse then return false end
                n =3D n + 1
                work[n] =3D corpse
            end
            return false
        end
        local function aimPick(origin, look)
            local skip =3D {}
            local ch =3D LP.Character
            if ch then skip[1] =3D ch end
            for _, v in ipairs(CollectionService:GetTagged("RustyHitBox")) =
do skip[#skip + 1] =3D v end
            aimParams.FilterDescendantsInstances =3D skip

            local best, bestDot =3D nil, AIM_COS
            for i =3D 1, #AIM_TAGS do
                local tagged =3D CollectionService:GetTagged(AIM_TAGS[i])
                for j =3D 1, #tagged do
                    local m =3D tagged[j]
                    if m:IsA("Model") and m:IsDescendantOf(workspace)
                        and m:GetAttribute("Pose") ~=3D "Out" and not aimKn=
ocked(m) then
                        local hum =3D humanoidOf(m)
                        local head =3D partOf(m)
                        if hum and head and hum.Health &gt; 0 then
                            local d =3D head.Position - origin
                            local dist =3D d.Magnitude
                            if dist &lt;=3D AIM_RANGE and dist &gt; 0.1 the=
n
                                local u =3D d / dist
                                local dot =3D u.X * look.X + u.Y * look.Y +=
 u.Z * look.Z
                                if dot &gt; bestDot and clearLine(origin, d=
, m) then
                                    best, bestDot =3D head, dot
                                end
                            end
                        end
                    end
                end
            end
            return best
        end

        local aimHooked =3D false
        local aimOld =3D nil
        local function ensureAimHook()
            if aimHooked then return true end
            if type(hookmetamethod) ~=3D "function" or type(newcclosure) ~=
=3D "function" then return false end
            if not Shared.gunFire then return false end
            local ok =3D pcall(function()
                aimOld =3D hookmetamethod(game, "__namecall", newcclosure(f=
unction(self, ...)
                    if self ~=3D Shared.gunFire or not Shared.aimActive the=
n
                        return aimOld(self, ...)
                    end
                    local n =3D select("#", ...)
                    local a1, org, a3, pos =3D ...
                    if n &gt;=3D 4 and org ~=3D nil and Shared.aimTarget ~=
=3D nil and Shared.aimPos ~=3D nil then
                        return aimOld(self, (Shared.aimPos - org).Unit, org=
, Shared.aimTarget, Shared.aimPos)
                    end
                    return aimOld(self, ...)
                end))
            end)
            aimHooked =3D ok and aimOld ~=3D nil
            return aimHooked
        end

        local spreadSaved =3D nil
        local function applySpread(onoff)
            local G =3D Shared.gunShot and Shared.gunShot.GUNS
            if not G then return end
            if onoff then
                spreadSaved =3D {}
                if G.Pistol then spreadSaved.Pistol =3D G.Pistol.spread; G.=
Pistol.spread =3D 0 end
                if G.AK47 then spreadSaved.AK47 =3D G.AK47.spread; G.AK47.s=
pread =3D 0 end
            elseif spreadSaved then
                if G.Pistol and spreadSaved.Pistol ~=3D nil then G.Pistol.s=
pread =3D spreadSaved.Pistol end
                if G.AK47 and spreadSaved.AK47 ~=3D nil then G.AK47.spread =
=3D spreadSaved.AK47 end
                spreadSaved =3D nil
            end
        end

        local aimNext =3D 0
        local function solveAim()
            local now =3D os.clock()
            if now &lt; aimNext then return end
            aimNext =3D now + 0.05
            Shared.aimTarget, Shared.aimPos =3D nil, nil
            local cam =3D workspace.CurrentCamera
            if not (Shared.aimActive and Shared.gunShot and cam) then retur=
n end
            local ch =3D LP.Character
            local tool =3D ch and ch:FindFirstChildOfClass("Tool")
            local cfg =3D tool and Shared.gunShot.GUNS[tool.Name]
            if not cfg then return end
            local cf =3D cam.CFrame
            local ok, head =3D pcall(aimPick, cf.Position, cf.LookVector)
            if ok and head then
                Shared.aimTarget, Shared.aimPos =3D head, head.Position
            end
        end

        local function setAim(onoff)
            if onoff and not Shared.aimAvailable then
                warn("[Game05] Aim unavailable")
                ctx.state.power_aim =3D false
                ctx:Set("aim", false)
                return
            end
            if onoff and not ensureAimHook() then
                warn("[Game05] Aim hook install failed")
                ctx.state.power_aim =3D false
                ctx:Set("aim", false)
                return
            end
            ctx.state.power_aim =3D onoff
            ctx:Set("aim", onoff)
            Shared.aimActive =3D onoff
            if not onoff then
                Shared.aimTarget, Shared.aimPos =3D nil, nil
            end
            applySpread(onoff)
        end
        Shared.actions.aim =3D function() setAim(not ctx.state.power_aim) e=
nd

        ctx:Connect(RunService.RenderStepped, function(dt)
            if Shared.aimActive then solveAim() end
        end)


        local WALL =3D { busy =3D false }
        local function flatCF(pos, normal)
            return CFrame.lookAt(pos, pos - normal) * CFrame.Angles(-math.r=
ad(90), 0, 0)
        end
        local function wallGlitch()
            if WALL.busy or not ctx.state.power_wall then return end
            local char =3D LP.Character
            local hum =3D char and char:FindFirstChildOfClass("Humanoid")
            local hrp =3D char and char:FindFirstChild("HumanoidRootPart")
            if not (hrp and hum) or hum.Health &lt;=3D 0 or hrp.Anchored th=
en return end
            local cam =3D workspace.CurrentCamera
            local dir =3D cam and cam.CFrame.LookVector or hrp.CFrame.LookV=
ector
            dir =3D Vector3.new(dir.X, 0, dir.Z)
            if dir.Magnitude &lt; 1e-3 then
                dir =3D hrp.CFrame.LookVector
                dir =3D Vector3.new(dir.X, 0, dir.Z)
            end
            dir =3D dir.Unit
            local params =3D RaycastParams.new()
            params.FilterType =3D Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances =3D { char }
            params.IgnoreWater =3D true
            params.RespectCanCollide =3D true
            local res =3D workspace:Raycast(hrp.Position, dir * 256, params=
)
            if not res or not res.Instance.CanCollide then return end
            local normal =3D res.Normal
            if math.abs(normal.Y) &gt; 0.55 then return end
            normal =3D Vector3.new(normal.X, 0, normal.Z).Unit
            if normal:Dot(dir) &gt; -0.3 then return end
            WALL.busy =3D true
            local wasAutoRotate =3D hum.AutoRotate
            hum.AutoRotate =3D false
            local hit =3D res.Position
            local target =3D hit - normal * 1.5
            hrp.AssemblyLinearVelocity =3D Vector3.zero
            hrp.CFrame =3D flatCF(target, normal)
            task.wait(0.04)
            hrp.AssemblyLinearVelocity =3D -normal * 49
            task.wait(0.12)
            if (hrp.Position - hit):Dot(normal) &lt; -0.25 then
                hrp.CFrame =3D CFrame.new(hrp.Position)
            end
            hum.AutoRotate =3D wasAutoRotate
            WALL.busy =3D false
        end
        local function setWall(onoff)
            ctx.state.power_wall =3D onoff
            ctx:Set("wall", onoff)
        end
        Shared.actions.wallTrigger =3D wallGlitch


        local FALL_PROBE, FALL_GRACE =3D 13.5, 1.0
        local Fall =3D {
            conn =3D nil, added =3D nil,
            char =3D nil, hum =3D nil, hrp =3D nil, params =3D nil,
            peakY =3D -math.huge, armed =3D false, graceEnd =3D 0,
        }
        local function fallReset()
            Fall.peakY, Fall.armed, Fall.graceEnd =3D -math.huge, false, 0
        end
        local function fallProbe()
            if not (Fall.hrp and Fall.hrp.Parent and Fall.params) then retu=
rn false end
            return workspace:Raycast(Fall.hrp.Position, Vector3.new(0, -FAL=
L_PROBE, 0), Fall.params) ~=3D nil
        end
        local function fallBind(c)
            Fall.char, Fall.hum, Fall.hrp =3D c, nil, nil
            Fall.params =3D RaycastParams.new()
            Fall.params.FilterType =3D Enum.RaycastFilterType.Exclude
            Fall.params.FilterDescendantsInstances =3D { c }
            fallReset()
            pcall(function() Fall.hum =3D c:WaitForChild("Humanoid", 10) en=
d)
            pcall(function() Fall.hrp =3D c:WaitForChild("HumanoidRootPart"=
, 10) end)
            if Fall.hum then
                pcall(function() Fall.hum:SetStateEnabled(Enum.HumanoidStat=
eType.Swimming, true) end)
            end
        end
        local function fallStep()
            if not ctx.state.power_fall or not Fall.hum or not Fall.hrp the=
n return end
            local hum, hrp =3D Fall.hum, Fall.hrp
            if not hum.Parent or not hrp.Parent or hum.Health &lt;=3D 0 the=
n return end
            local y =3D hrp.Position.Y
            local state =3D hum:GetState()
            local onFloor =3D fallProbe()
            local now =3D os.clock()
            if not onFloor then
                if y &gt; Fall.peakY then Fall.peakY =3D y end
                if not Fall.armed then Fall.armed =3D true end
            end
            if Fall.armed then
                if onFloor and Fall.graceEnd =3D=3D 0 then
                    Fall.graceEnd =3D now + FALL_GRACE
                end
                if Fall.graceEnd ~=3D 0 and now &gt;=3D Fall.graceEnd then
                    Fall.armed =3D false
                    Fall.graceEnd =3D 0
                    Fall.peakY =3D -math.huge
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType=
.Running) end)
                    return
                end
                if state ~=3D Enum.HumanoidStateType.Swimming then
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType=
.Swimming) end)
                end
                if onFloor then
                    local v =3D hrp.AssemblyLinearVelocity
                    hrp.AssemblyLinearVelocity =3D Vector3.new(v.X, math.mi=
n(v.Y, 0), v.Z)
                end
            elseif onFloor then
                Fall.peakY =3D y
            end
        end
        local function fallStop()
            if Fall.conn then Fall.conn:Disconnect(); Fall.conn =3D nil end
            if Fall.added then Fall.added:Disconnect(); Fall.added =3D nil =
end
            if Fall.hum and Fall.armed then
                pcall(function() Fall.hum:ChangeState(Enum.HumanoidStateTyp=
e.Running) end)
            end
            Fall.char, Fall.hum, Fall.hrp, Fall.params =3D nil, nil, nil, n=
il
            fallReset()
        end
        local function setFall(onoff)
            ctx.state.power_fall =3D onoff
            ctx:Set("fall", onoff)
            if onoff then
                fallStop()
                Fall.conn =3D RunService.PreSimulation:Connect(fallStep)
                Fall.added =3D LP.CharacterAdded:Connect(fallBind)
                if LP.Character then fallBind(LP.Character) end
            else
                fallStop()
            end
        end
        Shared.actions.autoZip =3D function()
            ctx.state.power_autoZip =3D not ctx.state.power_autoZip
            ctx:Set("autoZip", ctx.state.power_autoZip)
        end


        Shared.actions.espItem =3D function()
            Shared.actions.setMaster(not Shared.masterESP)
        end

        ctx._cleanup =3D function()
            if fcRunning then StopFreecam() end
            if mouseBound then
                RunService:UnbindFromRenderStep("Game05Mouse")
                mouseBound =3D false
                pcall(function() LP.CameraMode =3D savedCam or Enum.CameraM=
ode.Classic end)
            end
            if flyConn then flyConn:Disconnect(); flyConn =3D nil end
            Shared.aimActive =3D false
            Shared.aimTarget, Shared.aimPos =3D nil, nil
            applySpread(false)
            fallStop()
        end




        Shared.setters.power =3D {
            mouse =3D setMouse, fly =3D setFly, godCam =3D setFC,
            aim =3D setAim, wall =3D setWall, fall =3D setFall,
        }

        if not IS_TOUCH then pcall(function() setMouse(true) end) end
        if ctx.state.power_flyJump then setFly(true) end
        if ctx.state.power_godCam then setFC(true) end
        if ctx.state.power_fall then setFall(true) end
        if ctx.state.power_aim then pcall(function() setAim(true) end) end

        ctx.render =3D {
            { kind =3D "section", label =3D "MASTER" },
            {
                kind =3D "toggle", label =3D "Master ESP (all items + NPCs)=
",
                key =3D "power_master", configKey =3D "master",
                callback =3D function(v, c)
                    Shared.actions.setMaster(v)
                end,
            },
            { kind =3D "divider" },
            { kind =3D "section", label =3D "POWER UPS" },
            {
                kind =3D "toggle", label =3D "Auto Zip", key =3D "power_aut=
oZip", configKey =3D "autoZip",
                callback =3D function(v, c) c.state.power_autoZip =3D v end=
,
            },
            {
                kind =3D "toggle", label =3D "Free Mouse", key =3D "power_m=
ouse",
                callback =3D function(v, c) setMouse(v) end,
            },
            {
                kind =3D "toggle", label =3D "Fly Jump", key =3D "power_fly=
Jump", configKey =3D "flyJump",
                callback =3D function(v, c) setFly(v) end,
            },
            {
                kind =3D "toggle", label =3D "God Cam (Freecam)", key =3D "=
power_godCam", configKey =3D "godCam",
                callback =3D function(v, c) setFC(v) end,
            },
            {
                kind =3D "toggle", label =3D "Aim (silent head)", key =3D "=
power_aim", configKey =3D "aim",
                callback =3D function(v, c) setAim(v) end,
            },
            {
                kind =3D "toggle", label =3D "Teleport Wall (arm)", key =3D=
 "power_wall", configKey =3D "wall",
                callback =3D function(v, c) setWall(v) end,
            },
            {


                kind =3D "button", label =3D "Trigger Teleport Wall",
                callback =3D function(c) wallGlitch() end,
            },
            {
                kind =3D "toggle", label =3D "Fall Protect", key =3D "power=
_fall", configKey =3D "fall",
                callback =3D function(v, c) setFall(v) end,
            },
        }
        if IS_TOUCH then
            for i =3D #ctx.render, 1, -1 do
                if ctx.render[i].key =3D=3D "power_mouse" then table.remove=
(ctx.render, i) end
            end
        end
    end,
    unload =3D function(ctx)
        if ctx._cleanup then
            pcall(ctx._cleanup)
            ctx._cleanup =3D nil
        end
        Shared.setters.power =3D nil
        Shared.actions.espItem =3D function()
            Shared.actions.setMaster(not Shared.masterESP)
        end
        Shared.actions.mouse =3D nil
        Shared.actions.flyJump =3D nil
        Shared.actions.godCam =3D nil
        Shared.actions.aim =3D nil
        Shared.actions.autoZip =3D nil
        Shared.actions.wallTrigger =3D nil
    end,
})


local HOTKEY_DEFS =3D {
    { key =3D "espItem", display =3D "Global ESP Toggle", default =3D "P" }=
,
    { key =3D "espNpc", display =3D "ESP NPC Toggle", default =3D "N" },
    { key =3D "autoZip", display =3D "Auto Zip", default =3D "U" },
    { key =3D "mouse", display =3D "Free Mouse", default =3D "M" },
    { key =3D "flyJump", display =3D "Fly Jump", default =3D "K" },
    { key =3D "godCam", display =3D "God Cam", default =3D "L" },
    { key =3D "aim", display =3D "Aim", default =3D "J" },
    { key =3D "wallTrigger", display =3D "Wall Trigger", default =3D "T" },
    { key =3D "minimize", display =3D "Minimize Window", default =3D "H" },
}
local HOTKEY_DEFAULTS =3D {}
for _, hk in ipairs(HOTKEY_DEFS) do
    HOTKEY_DEFAULTS["hk_" .. hk.key] =3D hk.default
end

local NAME_TO_DIGIT =3D {
    Zero =3D "0", One =3D "1", Two =3D "2", Three =3D "3", Four =3D "4",
    Five =3D "5", Six =3D "6", Seven =3D "7", Eight =3D "8", Nine =3D "9",
}
local DIGIT_TO_NAME =3D {
    ["0"] =3D "Zero", ["1"] =3D "One", ["2"] =3D "Two", ["3"] =3D "Three", =
["4"] =3D "Four",
    ["5"] =3D "Five", ["6"] =3D "Six", ["7"] =3D "Seven", ["8"] =3D "Eight"=
, ["9"] =3D "Nine",
}
local function hotkeyMatches(bound, keyName)
    if not bound or bound =3D=3D "" then return false end
    if bound:match("^%d$") then
        return DIGIT_TO_NAME[bound] =3D=3D keyName
    end
    return bound =3D=3D keyName
end

Window:CreateFeature({
    name =3D "Game05.Hotkey",
    targetApp =3D "Hotkey",
    config =3D HOTKEY_DEFAULTS,
    checker =3D function(ctx) return true end,
    init =3D function(ctx)
        local armedKey =3D nil
        ctx.state =3D { _note =3D "This app for PC only" }

        local function refreshDisplays()
            for _, hk in ipairs(HOTKEY_DEFS) do
                if hk.key =3D=3D armedKey then
                    ctx.state["disp_" .. hk.key] =3D hk.display .. ": Press=
 a key=E2=80=A6"
                else
                    ctx.state["disp_" .. hk.key] =3D hk.display .. ": " .. =
tostring(ctx.state["hk_" .. hk.key] or hk.default)
                end
            end
        end

        for _, hk in ipairs(HOTKEY_DEFS) do
            local cfgKey =3D "hk_" .. hk.key
            local raw =3D tostring(ctx.config[cfgKey] or hk.default or "")
            local clean =3D raw:upper():gsub("[^A-Z0-9]", ""):sub(1, 1)
            if clean =3D=3D "" then clean =3D hk.default end
            ctx.state[cfgKey] =3D clean
            ctx:Set(cfgKey, clean)
        end
        refreshDisplays()

        local function setArmed(key)
            armedKey =3D key
            refreshDisplays()
        end

        local manifest =3D {
            { kind =3D "section", label =3D "HOTKEYS (PC)" },
            { kind =3D "label", label =3D "Note", key =3D "_note" },
            { kind =3D "divider" },
        }
        for _, hk in ipairs(HOTKEY_DEFS) do
            local key =3D hk.key
            table.insert(manifest, {
                kind =3D "button",
                key =3D "disp_" .. key,
                callback =3D function(c)
                    if armedKey =3D=3D key then
                        setArmed(nil)
                    else
                        setArmed(key)
                    end
                end,
            })
        end
        ctx.render =3D manifest

        ctx:Connect(UserInputService.InputBegan, function(input, processed)
            if armedKey then
                if input.UserInputType ~=3D Enum.UserInputType.Keyboard the=
n return end
                if UserInputService:GetFocusedTextBox() then return end
                local name =3D input.KeyCode.Name
                if name =3D=3D "Unknown" then return end
                local normalized
                if name:match("^[A-Z]$") then
                    normalized =3D name
                else
                    normalized =3D NAME_TO_DIGIT[name]
                end
                if normalized then
                    ctx.state["hk_" .. armedKey] =3D normalized
                    ctx:Set("hk_" .. armedKey, normalized)
                end
                setArmed(nil)
                return
            end

            if processed then return end
            if UserInputService:GetFocusedTextBox() then return end
            local kc =3D input.KeyCode
            if kc =3D=3D Enum.KeyCode.Unknown then return end
            local name =3D kc.Name
            for _, hk in ipairs(HOTKEY_DEFS) do
                local bound =3D ctx.state["hk_" .. hk.key]
                if hotkeyMatches(bound, name) then
                    local action =3D Shared.actions[hk.key]
                    if action then
                        local ok, err =3D pcall(action)
                        if not ok then warn("[Game05] hotkey error:", err) =
end
                    end
                    break
                end
            end
        end)
    end,
    unload =3D function(ctx)
    end,
})




Window:OpenApp("How to use")</pre></body></html>
