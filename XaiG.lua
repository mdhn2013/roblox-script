--[[
XaiG v0.5.3
]]
do
    local function resolveGlobal(name)
        local ok, value = pcall(function()
            return getfenv(1)[name]
        end)
        if ok and type(value) == "function" then
            return value
        end
        local env
        pcall(function()
            env = getfenv(0)
        end)
        if type(env) == "table" then
            local v = env[name]
            if type(v) == "function" then return v end
        end
        if type(_ENV) == "table" and type(_ENV[name]) == "function" then
            return _ENV[name]
        end
        if type(_G) == "table" and type(_G[name]) == "function" then
            return _G[name]
        end
        local rawOk, raw = pcall(function()
            return _G[name]
        end)
        if rawOk and type(raw) == "function" then
            return raw
        end
        return nil
    end
    local missing = {}
    local required = {
        "identifyexecutor", "writefile", "readfile", "isfile",
        "isfolder", "makefolder", "cloneref", "getgenv",
    }
    local resolved = {}
    for _, name in ipairs(required) do
        local fn = resolveGlobal(name)
        if type(fn) == "function" then
            resolved[name] = fn
        else
            table.insert(missing, name)
        end
    end
    local getExecutorName = function()
        local fn = resolved.identifyexecutor
        if type(fn) ~= "function" then
            fn = resolveGlobal("identifyexecutor")
        end
        if type(fn) == "function" then
            local ok, n = pcall(fn)
            if ok and type(n) == "string" and n ~= "" then
                return n
            end
        end
        local fn2 = resolveGlobal("getexecutorname")
        if type(fn2) == "function" then
            local ok, n = pcall(fn2)
            if ok and type(n) == "string" and n ~= "" then
                return n
            end
        end
        return "Unknown"
    end
    local gameLoaded = false
    pcall(function()
        gameLoaded = game:IsLoaded() == true
    end)
    local failReasons = {}
    if not gameLoaded then
        table.insert(failReasons, "Game not loaded (game:IsLoaded() == false)")
    end
    if #missing > 0 then
        table.insert(failReasons, "Missing: " .. table.concat(missing, ", "))
    end
    if #failReasons > 0 then
        local executorName = getExecutorName()
        local pg = nil
        pcall(function()
            local Players = game:GetService("Players")
            pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
        end)
        if not pg then
            pcall(function()
                local Players = game:GetService("Players")
                local lp = Players.LocalPlayer
                if lp then pg = lp:WaitForChild("PlayerGui", 5) end
            end)
        end
        if pg then
            local old = pg:FindFirstChild("XaiG_Blocker")
            if old then old:Destroy() end
            local sg = Instance.new("ScreenGui")
            sg.Name = "XaiG_Blocker"
            sg.ResetOnSpawn = false
            sg.IgnoreGuiInset = true
            sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            sg.DisplayOrder = 2147483647
            sg.Parent = pg
            local frame = Instance.new("Frame")
            frame.Name = "Block"
            frame.AnchorPoint = Vector2.new(0.5, 0.5)
            frame.Position = UDim2.fromScale(0.5, 0.5)
            frame.Size = UDim2.fromOffset(440, 260)
            frame.BackgroundColor3 = Color3.fromRGB(17, 12, 23)
            frame.BorderSizePixel = 0
            frame.Active = true
            frame.Parent = sg
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 14)
            corner.Parent = frame
            local stroke = Instance.new("UIStroke")
            stroke.Color = Color3.fromRGB(255, 61, 148)
            stroke.Thickness = 1.5
            stroke.Transparency = 0.2
            stroke.Parent = frame
            local title = Instance.new("TextLabel")
            title.BackgroundTransparency = 1
            title.Position = UDim2.fromOffset(20, 16)
            title.Size = UDim2.new(1, -60, 0, 30)
            title.Font = Enum.Font.GothamBlack
            title.Text = "XaiG Blocked"
            title.TextColor3 = Color3.fromRGB(255, 135, 180)
            title.TextSize = 22
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.Parent = frame
            local close = Instance.new("TextButton")
            close.AnchorPoint = Vector2.new(1, 0)
            close.Position = UDim2.new(1, -14, 0, 14)
            close.Size = UDim2.fromOffset(34, 34)
            close.BackgroundColor3 = Color3.fromRGB(110, 36, 58)
            close.BorderSizePixel = 0
            close.Text = "x"
            close.TextColor3 = Color3.fromRGB(250, 240, 247)
            close.TextSize = 20
            close.Font = Enum.Font.GothamBold
            close.AutoButtonColor = false
            close.Parent = frame
            local cc = Instance.new("UICorner")
            cc.CornerRadius = UDim.new(0, 8)
            cc.Parent = close
            close.MouseButton1Click:Connect(function()
                sg:Destroy()
            end)
            local execLbl = Instance.new("TextLabel")
            execLbl.BackgroundTransparency = 1
            execLbl.Position = UDim2.fromOffset(20, 54)
            execLbl.Size = UDim2.new(1, -40, 0, 20)
            execLbl.Font = Enum.Font.GothamMedium
            execLbl.Text = "Executor: " .. executorName
            execLbl.TextColor3 = Color3.fromRGB(250, 240, 247)
            execLbl.TextSize = 14
            execLbl.TextXAlignment = Enum.TextXAlignment.Left
            execLbl.Parent = frame
            local reasonLbl = Instance.new("TextLabel")
            reasonLbl.BackgroundTransparency = 1
            reasonLbl.Position = UDim2.fromOffset(20, 82)
            reasonLbl.Size = UDim2.new(1, -40, 0, 18)
            reasonLbl.Font = Enum.Font.GothamBold
            reasonLbl.Text = "Cannot initialize:"
            reasonLbl.TextColor3 = Color3.fromRGB(255, 90, 105)
            reasonLbl.TextSize = 13
            reasonLbl.TextXAlignment = Enum.TextXAlignment.Left
            reasonLbl.Parent = frame
            local list = Instance.new("TextLabel")
            list.BackgroundTransparency = 1
            list.Position = UDim2.fromOffset(20, 104)
            list.Size = UDim2.new(1, -40, 1, -124)
            list.Font = Enum.Font.Code
            list.Text = "  • " .. table.concat(failReasons, "\n  • ")
            list.TextColor3 = Color3.fromRGB(255, 168, 92)
            list.TextSize = 13
            list.TextYAlignment = Enum.TextYAlignment.Top
            list.TextXAlignment = Enum.TextXAlignment.Left
            list.TextWrapped = true
            list.Parent = frame
        end
        return
    end
end
local XaiGDevice = {}
XaiGDevice.__index = XaiGDevice
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Player = Players.LocalPlayer
XaiGDevice.Sizes = {
    Folded = Vector2.new(330, 540),
    Unfolded = Vector2.new(760, 540),
}
XaiGDevice.SizeLimits = {
    Height = { 300, 700 },
    FoldWidth = { 183, 594 },
    UnfoldWidth = { 422, 1368 },
}
local C = {
    Background = Color3.fromRGB(17, 12, 23),
    Panel = Color3.fromRGB(29, 20, 37),
    Card = Color3.fromRGB(39, 27, 47),
    CardHover = Color3.fromRGB(54, 34, 57),
    Pink = Color3.fromRGB(255, 78, 151),
    PinkLight = Color3.fromRGB(255, 135, 180),
    Orange = Color3.fromRGB(255, 151, 79),
    Purple = Color3.fromRGB(132, 83, 166),
    White = Color3.fromRGB(250, 240, 247),
    Muted = Color3.fromRGB(166, 146, 165),
    Green = Color3.fromRGB(105, 220, 160),
    Red = Color3.fromRGB(255, 90, 105),
    Neon = Color3.fromRGB(255, 61, 148),
    Sunset = Color3.fromRGB(255, 168, 92),
    Midnight = Color3.fromRGB(11, 7, 18),
    Glass = Color3.fromRGB(38, 24, 48),
    GlassCard = Color3.fromRGB(48, 32, 62),
}
local STATUS_COLORS = {
    loading = C.Orange,
    running = C.Green,
    locked = C.Red,
    failed = C.Red,
    unbound = C.Orange,
    unloaded = C.Muted,
}
local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end
local function corner(obj, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius or 12) }, obj)
end
local function stroke(obj, color, transparency)
    return create("UIStroke", {
        Color = color or C.Pink,
        Thickness = 1,
        Transparency = transparency or 0.65,
    }, obj)
end
local function gradient(obj, c1, c2, rotation)
    return create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, c1),
            ColorSequenceKeypoint.new(1, c2),
        }),
        Rotation = rotation or 0,
    }, obj)
end
local function tween(obj, duration, props)
    local t = TweenService:Create(
        obj,
        TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        props
    )
    t:Play()
    return t
end
local function loopTween(obj, duration, props, style, direction)
    local t = TweenService:Create(
        obj,
        TweenInfo.new(duration, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.InOut, -1, true),
        props
    )
    t:Play()
    return t
end
local function label(parent, value, size, color, font)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = value or "",
        TextColor3 = color or C.White,
        TextSize = size or 14,
        Font = font or Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true,
    }, parent)
end
local function makeButton(parent, value, size, color)
    local b = create("TextButton", {
        BackgroundColor3 = color or C.Card,
        BorderSizePixel = 0,
        Text = value or "",
        TextColor3 = C.White,
        TextSize = 14,
        Font = Enum.Font.GothamSemibold,
        AutoButtonColor = false,
        Size = size,
    }, parent)
    corner(b, 10)
    return b
end
local function protect(fn, ...)
    if type(fn) ~= "function" then return end
    local args = table.pack(...)
    local ok, err = pcall(function()
        fn(table.unpack(args, 1, args.n))
    end)
    if not ok then
        warn("[XaiG] callback error:", err)
    end
end
local function short(value, n)
    value = tostring(value)
    if #value <= (n or 24) then return value end
    return value:sub(1, n or 24) .. "..."
end
local function formatNumber(v)
    return string.format("%g", v)
end
local function formatTime(seconds)
    seconds = math.floor(math.max(0, seconds))
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
    return string.format("%02d:%02d", m, s)
end
local function executorName()
    if type(identifyexecutor) == "function" then
        local ok, name = pcall(identifyexecutor)
        if ok and type(name) == "string" then return name end
    end
    return nil
end
local function canPersist()
    return type(writefile) == "function"
        and type(readfile) == "function"
        and type(isfile) == "function"
end
local INFO_TICK = 0.35
local Render = {}
Render.__index = Render
local CONTROL_HEIGHTS = {
    section = 20, divider = 1, toggle = 48, slider = 58, input = 70,
    button = 44, dropdown = 70, label = 34,
}
local CONTROL_BUILDERS = {}
CONTROL_BUILDERS.section = function(body, entry)
    local lbl = label(body, entry.label or "SECTION", 12, C.PinkLight, Enum.Font.GothamBold)
    lbl.Size = UDim2.new(1, 0, 0, CONTROL_HEIGHTS.section)
    return { widget = lbl, entry = entry }
end
CONTROL_BUILDERS.divider = function(body, entry)
    local line = create("Frame", {
        BackgroundColor3 = C.Purple, BackgroundTransparency = 0.7,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1),
    }, body)
    return { widget = line, entry = entry }
end
CONTROL_BUILDERS.label = function(body, entry)
    local lbl = label(body, entry.label or "", 14, C.White, Enum.Font.GothamMedium)
    lbl.Size = UDim2.new(1, 0, 0, CONTROL_HEIGHTS.label)
    return { widget = lbl, entry = entry }
end
CONTROL_BUILDERS.button = function(body, entry)
    local b = makeButton(body, entry.label or "Button", UDim2.new(1, 0, 0, CONTROL_HEIGHTS.button), C.Card)
    b.TextXAlignment = Enum.TextXAlignment.Left
    create("UIPadding", { PaddingLeft = UDim.new(0, 15) }, b)
    stroke(b, C.Pink, 0.8)
    b.MouseEnter:Connect(function() tween(b, 0.15, { BackgroundColor3 = C.CardHover }) end)
    b.MouseLeave:Connect(function() tween(b, 0.15, { BackgroundColor3 = C.Card }) end)
    return { widget = b, entry = entry }
end
CONTROL_BUILDERS.toggle = function(body, entry)
    local row = makeButton(body, "", UDim2.new(1, 0, 0, CONTROL_HEIGHTS.toggle), C.Card)
    row.Text = ""
    row.AutoButtonColor = false
    local lbl = label(row, entry.label or "Toggle", 14, C.White)
    lbl.Position = UDim2.fromOffset(14, 0)
    lbl.Size = UDim2.new(1, -75, 1, 0)
    local sw = create("Frame", {
        Position = UDim2.new(1, -55, 0.5, -11),
        Size = UDim2.fromOffset(42, 23),
        BackgroundColor3 = C.Background,
        BorderSizePixel = 0,
    }, row)
    corner(sw, 999)
    local dot = create("Frame", {
        Size = UDim2.fromOffset(17, 17),
        Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = C.White, BorderSizePixel = 0,
    }, sw)
    corner(dot, 20)
    local function apply(v)
        tween(sw, 0.16, { BackgroundColor3 = v and C.Pink or C.Background })
        tween(dot, 0.16, {
            Position = v and UDim2.new(1, -20, 0.5, -8) or UDim2.fromOffset(3, 3),
        })
    end
    return { widget = row, apply = apply, setter = function(v) apply(v == true) end, entry = entry }
end
CONTROL_BUILDERS.slider = function(body, entry)
    local min = tonumber(entry.min) or 0
    local max = tonumber(entry.max) or 100
    if max < min then min, max = max, min end
    local step = tonumber(entry.step) or ((max - min) / 100)
    if step <= 0 then step = (max - min) / 100 end
    local row = create("Frame", { BackgroundColor3 = C.Card, BorderSizePixel = 0 }, body)
    row.Size = UDim2.new(1, 0, 0, CONTROL_HEIGHTS.slider)
    corner(row, 10)
    local lbl = label(row, entry.label or "Slider", 14, C.White)
    lbl.Position = UDim2.fromOffset(14, 6)
    lbl.Size = UDim2.new(1, -80, 0, 20)
    local val = label(row, "0", 12, C.PinkLight, Enum.Font.GothamBold)
    val.AnchorPoint = Vector2.new(1, 0)
    val.Position = UDim2.new(1, -14, 0, 6)
    val.Size = UDim2.fromOffset(64, 20)
    val.TextXAlignment = Enum.TextXAlignment.Right
    local rail = create("Frame", {
        Position = UDim2.fromOffset(14, 34),
        Size = UDim2.new(1, -28, 0, 8),
        BackgroundColor3 = C.Background, BorderSizePixel = 0,
    }, row)
    rail.Name = "Rail"
    corner(rail, 999)
    local fill = create("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.Pink, BorderSizePixel = 0 }, rail)
    corner(fill, 999)
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 2,
    }, rail)
    corner(knob, 999)
    local function apply(v)
        v = math.clamp(tonumber(v) or min, min, max)
        local f = (v - min) / math.max(max - min, 1e-9)
        fill.Size = UDim2.new(f, 0, 1, 0)
        knob.Position = UDim2.new(f, 0, 0.5, 0)
        val.Text = formatNumber(v)
    end
    return { widget = row, apply = apply, rail = rail, min = min, max = max, step = step, entry = entry }
end
CONTROL_BUILDERS.input = function(body, entry)
    local holder = create("Frame", { BackgroundTransparency = 1 }, body)
    holder.Size = UDim2.new(1, 0, 0, CONTROL_HEIGHTS.input)
    local lbl = label(holder, entry.label or "Input", 12, C.Muted)
    lbl.Size = UDim2.new(1, 0, 0, 22)
    local box = create("TextBox", {
        Position = UDim2.fromOffset(0, 27),
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = C.Card, BorderSizePixel = 0,
        Text = "", PlaceholderText = entry.placeholder or "Enter value...",
        PlaceholderColor3 = C.Muted, TextColor3 = C.White,
        TextSize = 13, Font = Enum.Font.Gotham,
        ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
    }, holder)
    corner(box, 10)
    create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, box)
    stroke(box, C.Purple, 0.7)
    local function apply(v) box.Text = tostring(v or "") end
    return { widget = holder, apply = apply, input = box, entry = entry }
end
CONTROL_BUILDERS.dropdown = function(body, entry)
    local values = entry.values or {}
    local holder = create("Frame", { BackgroundTransparency = 1 }, body)
    holder.Size = UDim2.new(1, 0, 0, CONTROL_HEIGHTS.dropdown)
    local lbl = label(holder, entry.label or "Dropdown", 12, C.Muted)
    lbl.Size = UDim2.new(1, 0, 0, 22)
    local current = values[1]
    local main = makeButton(holder, tostring(current or "Select..."), UDim2.new(1, 0, 0, 40), C.Card)
    main.Position = UDim2.fromOffset(0, 27)
    main.TextXAlignment = Enum.TextXAlignment.Left
    main.TextSize = 13
    create("UIPadding", { PaddingLeft = UDim.new(0, 12) }, main)
    stroke(main, C.Purple, 0.7)
    local listHeight = #values * 34 + 8
    local list = create("Frame", {
        Position = UDim2.fromOffset(0, 70),
        Size = UDim2.new(1, 0, 0, listHeight),
        BackgroundColor3 = C.GlassCard, BackgroundTransparency = 0.05,
        BorderSizePixel = 0, Visible = false,
    }, holder)
    corner(list, 10)
    create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
    create("UIPadding", {
        PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
        PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    }, list)
    local onchange
    local open = false
    for i, v in ipairs(values) do
        local opt = makeButton(list, tostring(v), UDim2.new(1, 0, 0, 30), C.Card)
        opt.LayoutOrder = i
        opt.BackgroundTransparency = 0.35
        opt.TextSize = 13
        opt.MouseButton1Click:Connect(function()
            current = v
            main.Text = tostring(v)
            open = false
            list.Visible = false
            holder.Size = UDim2.new(1, 0, 0, CONTROL_HEIGHTS.dropdown)
            if onchange then onchange(v) end
        end)
    end
    main.MouseButton1Click:Connect(function()
        open = not open
        list.Visible = open
        holder.Size = UDim2.new(1, 0, 0, open and (CONTROL_HEIGHTS.dropdown + listHeight) or CONTROL_HEIGHTS.dropdown)
    end)
    local function apply(v)
        current = v
        main.Text = tostring(v or "Select...")
    end
    return { widget = holder, apply = apply, setOnChange = function(fn) onchange = fn end, entry = entry }
end
function Render.buildOne(body, entry)
    local builder = CONTROL_BUILDERS[entry.kind]
    if not builder then
        local lbl = label(body, "[unknown control: " .. tostring(entry.kind) .. "]", 12, C.Red)
        lbl.Size = UDim2.new(1, 0, 0, 24)
        return { widget = lbl, entry = entry }
    end
    return builder(body, entry)
end
function Render.build(body, manifest)
    local controls = {}
    for i, entry in ipairs(manifest) do
        local c = Render.buildOne(body, entry)
        if c and c.widget then c.widget.LayoutOrder = i end
        table.insert(controls, c)
    end
    return controls
end
function Render.syncOne(entry, control, ctx)
    local key = entry.key
    if not key then return end
    local value = ctx.state and ctx.state[key]
    if entry.kind == "toggle" and control.setter then
        control.setter(value)
    elseif entry.kind == "slider" or entry.kind == "input" or entry.kind == "dropdown" then
        if control.apply then control.apply(value) end
    elseif entry.kind == "label" or entry.kind == "button" then
        if control.widget then
            local fmt = entry.format
            local shown = (type(fmt) == "function" and fmt(value)) or tostring(value or "")
            if entry.label then
                control.widget.Text = entry.label .. ": " .. shown
            else
                control.widget.Text = shown
            end
        end
    end
end
local CONFIG_DIR = "XaiG"
local ConfigStore = {}
ConfigStore.__index = ConfigStore
ConfigStore.VERSION = 1
local function isJsonObject(t)
    for k in pairs(t) do
        if type(k) ~= "string" then return false end
    end
    return true
end
function ConfigStore.new(name)
    local self = setmetatable({}, ConfigStore)
    self.Name = tostring(name or "config")
    self.UniverseId = tostring(game.GameId or "0")
    if self.UniverseId == "0" then
        self.UniverseId = tostring(game.PlaceId or "0")
    end
    self.Path = CONFIG_DIR .. "/" .. self.UniverseId .. "/" .. self.Name .. ".json"
    self.BakPath = CONFIG_DIR .. "/" .. self.UniverseId .. "/" .. self.Name .. ".bak.json"
    self.Data = {}
    self._dirty = false
    if canPersist() then
        pcall(function()
            if not isfile(self.Path) then return end
            local okRead, text = pcall(function()
                return readfile(self.Path)
            end)
            if not okRead then
                warn("[XaiG] could not read config file: " .. tostring(text))
                return
            end
            local ok, decoded = pcall(function()
                return HttpService:JSONDecode(text)
            end)
            if ok and type(decoded) == "table" and isJsonObject(decoded) then
                self.Data = decoded
            else
                pcall(function()
                    writefile(self.BakPath, text)
                end)
                warn("[XaiG] config file invalid; backed up to " .. self.BakPath)
                self.Data = {}
            end
        end)
    end
    if type(self.Data.version) ~= "number" then
        self.Data.version = ConfigStore.VERSION
        self._dirty = true
    elseif self.Data.version < ConfigStore.VERSION then
        self.Data.version = ConfigStore.VERSION
        self._dirty = true
    end
    return self
end
function ConfigStore:EnsureDirs()
    if type(makefolder) ~= "function" or type(isfolder) ~= "function" then
        return true
    end
    return pcall(function()
        if not isfolder(CONFIG_DIR) then makefolder(CONFIG_DIR) end
        local dir = CONFIG_DIR .. "/" .. self.UniverseId
        if not isfolder(dir) then makefolder(dir) end
    end)
end
function ConfigStore:Get(section)
    local data = self.Data[section]
    if type(data) ~= "table" then
        if data ~= nil then
            warn("[XaiG] config section '" .. tostring(section) .. "' is not a table; resetting")
            self._dirty = true
        end
        data = {}
        self.Data[section] = data
    end
    return data
end
function ConfigStore:Save()
    if not canPersist() then return false end
    if not self:EnsureDirs() then return false end
    self.Data.version = ConfigStore.VERSION
    local ok, err = pcall(function()
        writefile(self.Path, HttpService:JSONEncode(self.Data))
    end)
    if not ok then
        warn("[XaiG] config save failed:", err)
        self._dirty = true
        return false
    end
    self._dirty = false
    return true
end
function ConfigStore:Wipe()
    local dir = CONFIG_DIR .. "/" .. self.UniverseId
    if type(delfolder) == "function" then
        local ok = pcall(function()
            delfolder(dir)
        end)
        if ok then
            self.Data = {}
            self._dirty = false
            return true
        end
    end
    if type(delfile) == "function" then
        if isfile(self.Path) then
            pcall(function() delfile(self.Path) end)
        end
        if isfile(self.BakPath) then
            pcall(function() delfile(self.BakPath) end)
        end
    end
    self.Data = {}
    self._dirty = false
    return true
end
local App = {}
App.__index = App
local function newApp(name, icon)
    local a = setmetatable({}, App)
    a.Name = tostring(name)
    a.Icon = tostring(icon or string.upper(tostring(name):sub(1, 1)))
    a._card = nil
    a._bindingSlot = nil
    a._page = nil
    return a
end
function XaiGDevice.new(options)
    options = options or {}
    local self = setmetatable({}, XaiGDevice)
    self.Apps = {}
    self.AppOrder = {}
    self.AppRecords = {}
    self.CurrentApp = nil
    self.Visible = false
    self.Minimized = false
    self.Destroyed = false
    self._inputCapture = false
    self._conns = {}
    self.onClose = nil
    self.Title = options.Title or "XaiG"
    self.Subtitle = options.Subtitle or "XaiG v0.5.3"
    self.Folded = options.Folded == true
    self.GestureFoldEnabled = options.GestureFoldEnabled ~= false
    self.PlayerGui = Player:WaitForChild("PlayerGui")
    self.Gui = create("ScreenGui", {
        Name = "XaiG",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = options.DisplayOrder or 50,
    }, self.PlayerGui)
    self.Scale = create("UIScale", { Scale = 1 }, self.Gui)
    self:_updateScale()
    self.Root = create("Frame", {
        Name = "Root",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, self.Gui)
    self.Root.DescendantAdded:Connect(function(child)
        if self.Destroyed then return end
        self:_applyOpacityInstance(child)
    end)
    self.Glow = create("Frame", {
        Name = "Glow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(820, 560),
        BackgroundColor3 = C.Neon, BackgroundTransparency = 0.88,
        BorderSizePixel = 0, ZIndex = 0, Visible = false,
    }, self.Root)
    corner(self.Glow, 34)
    gradient(self.Glow, C.Neon, C.Sunset, 30)
    self.Main = create("Frame", {
        Name = "Device",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(760, 540),
        BackgroundColor3 = C.Midnight, BorderSizePixel = 0,
        ClipsDescendants = true, ZIndex = 1, Active = true, Visible = false,
    }, self.Root)
    corner(self.Main, 22)
    local ms = stroke(self.Main, C.Neon, 0.5)
    ms.Thickness = 1.5
    gradient(self.Main, C.Midnight, Color3.fromRGB(46, 22, 52), 60)
    self.FoldScale = create("UIScale", { Scale = 1 }, self.Main)
    self.Orbs = {}
    local orbData = {
        { C.Neon,   UDim2.fromOffset(-70, -50),    UDim2.fromOffset(250, 250), 0.86 },
        { C.Sunset, UDim2.new(0.72, -60, 0.58, 0), UDim2.fromOffset(230, 230), 0.88 },
        { C.Purple, UDim2.new(0.33, 0, 0.1, -20),  UDim2.fromOffset(210, 210), 0.90 },
    }
    for i, data in ipairs(orbData) do
        local orb = create("Frame", {
            Position = data[2], Size = data[3], BackgroundColor3 = data[1],
            BackgroundTransparency = data[4], BorderSizePixel = 0, ZIndex = 1,
        }, self.Main)
        corner(orb, 999)
        gradient(orb, data[1], C.Midnight, 90)
        table.insert(self.Orbs, orb)
        loopTween(orb, 6 + i, {
            Position = data[2] + UDim2.fromOffset(i % 2 == 0 and 46 or -46, i % 2 == 0 and -34 or 32),
            Size = data[3] + UDim2.fromOffset(38, 38),
        })
    end
    self.Header = create("Frame", {
        Size = UDim2.new(1, 0, 0, 66),
        BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08,
        BorderSizePixel = 0, Active = true,
    }, self.Main)
    corner(self.Header, 20)
    create("Frame", {
        Position = UDim2.new(0, 0, 1, -15),
        Size = UDim2.new(1, 0, 0, 15),
        BackgroundColor3 = C.Panel, BorderSizePixel = 0,
    }, self.Header)
    local brand = label(self.Header, self.Title, 20, C.PinkLight, Enum.Font.GothamBlack)
    brand.Position = UDim2.fromOffset(24, 8)
    brand.Size = UDim2.new(0, 250, 0, 27)
    local subtitle = label(self.Header, self.Subtitle, 9, C.Muted, Enum.Font.GothamBold)
    subtitle.Position = UDim2.fromOffset(25, 36)
    subtitle.Size = UDim2.new(0, 250, 0, 15)
    self.MinimizeButton = makeButton(self.Header, "-", UDim2.fromOffset(35, 35), C.Card)
    self.MinimizeButton.Position = UDim2.new(1, -88, 0, 15)
    self.MinimizeButton.TextSize = 23
    self.CloseButton = makeButton(self.Header, "x", UDim2.fromOffset(35, 35), Color3.fromRGB(110, 36, 58))
    self.CloseButton.Position = UDim2.new(1, -44, 0, 15)
    self.CloseButton.TextSize = 22
    self.FoldButton = makeButton(self.Header, "[ ]", UDim2.fromOffset(35, 35), C.Card)
    self.FoldButton.Position = UDim2.new(1, -132, 0, 15)
    self.FoldButton.TextSize = 16
    self.FoldButton.TextColor3 = C.PinkLight
    stroke(self.FoldButton, C.Neon, 0.5)
    self.Content = create("Frame", {
        Name = "Content",
        Position = UDim2.fromOffset(18, 82),
        Size = UDim2.new(1, -36, 1, -98),
        BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
    }, self.Main)
    self.Home = create("Frame", {
        Name = "Home", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    }, self.Content)
    self.AppGrid = create("ScrollingFrame", {
        Name = "Apps", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.Pink,
        ScrollingEnabled = true, Active = true,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        CanvasSize = UDim2.new(),
    }, self.Home)
    create("UIGridLayout", {
        CellSize = UDim2.fromOffset(132, 102),
        CellPadding = UDim2.fromOffset(10, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, self.AppGrid)
    self.AppGrid.UIGridLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    if self.Destroyed then return end
    local scale = (self.Scale and self.Scale.Scale) or 1
    if scale <= 0 then scale = 1 end
    self.AppGrid.CanvasSize = UDim2.fromOffset(0, (self.AppGrid.UIGridLayout.AbsoluteContentSize.Y / scale) + 20)
end)
    self.AppPage = create("Frame", {
        Name = "AppPage", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Visible = false,
    }, self.Content)
    self.AppBack = makeButton(self.AppPage, "<  BACK", UDim2.fromOffset(95, 34), C.Card)
    self.AppBack.TextSize = 12
    self.AppTitle = label(self.AppPage, "", 20, C.PinkLight, Enum.Font.GothamBold)
    self.AppTitle.Position = UDim2.fromOffset(110, 0)
    self.AppTitle.Size = UDim2.new(1, -110, 0, 34)
    self.AppBody = create("ScrollingFrame", {
        Name = "AppContent",
        Position = UDim2.fromOffset(0, 48),
        Size = UDim2.new(1, 0, 1, -48),
        BackgroundColor3 = C.Panel, BackgroundTransparency = 0.2,
        BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.Pink, ScrollingEnabled = true,
        Active = true,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        CanvasSize = UDim2.new(),
    }, self.AppPage)
    corner(self.AppBody, 12)
    self.AppLayout = create("UIListLayout", {
        Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
    }, self.AppBody)
    create("UIPadding", {
        PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14),
        PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
    }, self.AppBody)
    self.AppLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if self.Destroyed then return end
        self:_updateAppCanvas()
    end)
    self:_updateScrollbars()
    UserInputService.LastInputTypeChanged:Connect(function()
        if not self.Destroyed then self:_updateScrollbars() end
    end)
    self.Mini = makeButton(self.Root, "XaiG  *", UDim2.fromOffset(175, 48), C.Panel)
    self.Mini.AnchorPoint = Vector2.new(1, 0)
    self.Mini.Position = UDim2.new(1, -25, 0, 25)
    self.Mini.Visible = false
    self.Mini.TextColor3 = C.PinkLight
    self.Mini.TextSize = 12
    stroke(self.Mini, C.Pink, 0.25)
    local footer = create("Frame", {
        Position = UDim2.new(0, 18, 1, -16),
        Size = UDim2.new(1, -36, 0, 14),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, self.Main)
    local ft = label(footer, "XaiG v0.5.3", 9, C.Muted, Enum.Font.GothamBold)
    ft.Size = UDim2.fromScale(1, 1)
    ft.TextTransparency = 0.35
    self.MinimizeButton.MouseButton1Click:Connect(function()
        if self.Destroyed then return end
        self:Minimize()
    end)
    self.CloseButton.MouseButton1Click:Connect(function()
        if self.Destroyed then return end
        if self.onClose then pcall(self.onClose) else self:Destroy() end
    end)
    self.Mini.MouseButton1Click:Connect(function()
        if self.Destroyed then return end
        self:Restore()
    end)
    self.AppBack.MouseButton1Click:Connect(function()
        if self.Destroyed then return end
        self:GoHome()
    end)
    self.FoldButton.MouseButton1Click:Connect(function()
        if self.Destroyed then return end
        self:ToggleFold()
    end)
    self:_makeDraggable()
    self:_makeGestureFold()
    self:_makeRearrange()
    self:_applyFoldState(true)
    return self
end
function XaiGDevice:_updateScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local v = cam.ViewportSize
    self.Scale.Scale = math.clamp(math.min(v.X / 820, v.Y / 560), 0.2, 1)
    if self._updateAppCanvas then
        self:_updateAppCanvas()
    end
end
function XaiGDevice:_viewportSize()
    local cam = workspace.CurrentCamera
    if cam then return cam.ViewportSize end
    return Vector2.new(1920, 1080)
end
function XaiGDevice:_applyPositionClamped(position)
    position = position or self.Main.Position
    self.Main.Position = position
    local vp = self:_viewportSize()
    local ab = self.Main.AbsolutePosition
    local sz = self.Main.AbsoluteSize
    local px, py = 0, 0
    if ab.X < 0 then px = -ab.X
    elseif ab.X + sz.X > vp.X then px = vp.X - ab.X - sz.X end
    if ab.Y < 0 then py = -ab.Y
    elseif ab.Y + sz.Y > vp.Y then py = vp.Y - ab.Y - sz.Y end
    if px == 0 and py == 0 then return position end
    self.Main.Position = UDim2.new(position.X.Scale, position.X.Offset + 1, position.Y.Scale, position.Y.Offset + 1)
    local probe = self.Main.AbsolutePosition
    local ux = probe.X - ab.X
    local uy = probe.Y - ab.Y
    if ux == 0 then ux = 1 end
    if uy == 0 then uy = 1 end
    position = UDim2.new(position.X.Scale, position.X.Offset + px / ux, position.Y.Scale, position.Y.Offset + py / uy)
    self.Main.Position = position
    return position
end
function XaiGDevice:_makeDraggable()
    local dragPointer, dragType, dragStart, startPos
    local function isControl(obj)
        if obj:IsA("TextButton") or obj:IsA("ImageButton") or obj:IsA("TextBox") then return true end
        return obj:FindFirstAncestorWhichIsA("TextButton") ~= nil
    end
    local function hitsDevice(p)
        local abs, sz = self.Main.AbsolutePosition, self.Main.AbsoluteSize
        if p.X < abs.X or p.X > abs.X + sz.X or p.Y < abs.Y or p.Y > abs.Y + sz.Y then
            return false
        end
        local pg = Player:FindFirstChildOfClass("PlayerGui")
        if not pg then return false end
        for _, obj in ipairs(pg:GetGuiObjectsAtPosition(p.X, p.Y)) do
            if obj == self.Main or obj:IsDescendantOf(self.Main) then
                return not isControl(obj)
            end
        end
        return true
    end
    local function begin(input)
        if self.Destroyed or dragType or self._arranging or self._holdActive or self._inputCapture then return end
        if typeof(input) ~= "Instance" or not input:IsA("InputObject") then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not self.Main.Visible then return end
        local p = input.Position
        local a, s = self.Header.AbsolutePosition, self.Header.AbsoluteSize
        if p.X < a.X or p.X > a.X + s.X or p.Y < a.Y or p.Y > a.Y + s.Y then return end
        if not hitsDevice(p) then return end
        dragPointer, dragType = input, input.UserInputType
        dragStart, startPos = input.Position, self.Main.Position
    end
    for _, area in ipairs({ self.Main, self.Header, self.Content, self.Home, self.AppGrid, self.AppPage, self.AppBody }) do
        area.InputBegan:Connect(begin)
    end
    UserInputService.InputBegan:Connect(begin)
    UserInputService.InputChanged:Connect(function(input)
        if self.Destroyed or not dragType or self._arranging or self._holdActive then return end
        if dragType == Enum.UserInputType.MouseButton1 then
            if input.UserInputType ~= Enum.UserInputType.MouseMovement
                and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        elseif input ~= dragPointer then return end
        local sc = (self.Scale and self.Scale.Scale) or 1
        local delta = (input.Position - dragStart) / math.max(sc, 0.01)
        self:_applyPositionClamped(UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        ))
        self:_syncGlow()
    end)
    UserInputService.InputEnded:Connect(function(input)
        if not dragType then return end
        if dragType == Enum.UserInputType.MouseButton1 then
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        elseif input ~= dragPointer then return end
        dragPointer, dragType = nil, nil
    end)
end
function XaiGDevice:_makeRearrange()
    local holdInput, holdCard, holdStart, holdTask, dragCard
    local function cardList()
        local list = {}
        for _, ch in ipairs(self.AppGrid:GetChildren()) do
            if ch:IsA("TextButton") then table.insert(list, ch) end
        end
        table.sort(list, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
        return list
    end
    local function cardAt(p)
        for _, c in ipairs(cardList()) do
            local a, s = c.AbsolutePosition, c.AbsoluteSize
            if p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y then return c end
        end
    end
    local function cancel()
        if holdTask then task.cancel(holdTask) holdTask = nil end
        holdInput, holdCard, holdStart = nil, nil, nil
        self._holdActive = false
    end
    local function stop()
        local c = dragCard
        dragCard = nil
        self._arranging = false
        self._holdActive = false
        if not c then return end
        c.ZIndex = 1
        local sc = c:FindFirstChildOfClass("UIScale")
        if sc then tween(sc, 0.15, { Scale = 1 }) end
        local st = c:FindFirstChildOfClass("UIStroke")
        if st then tween(st, 0.15, { Transparency = 0.75 }) end
        c.BackgroundColor3 = C.GlassCard
        c.BackgroundTransparency = 1
    end
    local function reorder(from, to)
        local list = cardList()
        local fi, ti
        for i, c in ipairs(list) do
            if c == from then fi = i
            elseif c == to then ti = i end
        end
        if not fi or not ti or fi == ti then return end
        table.remove(list, fi)
        table.insert(list, ti, from)
        for i, c in ipairs(list) do c.LayoutOrder = i end
    end
    self._beginAppHold = function(card, input)
        if self.Destroyed or dragCard or not input:IsA("InputObject") then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not self.Home.Visible or not self.Main.Visible then return end
        if holdCard == card and holdInput == input then return end
        cancel()
        holdInput, holdCard, holdStart = input, card, input.Position
        self._holdActive = true
        holdTask = task.delay(0.35, function()
            holdTask = nil
            if self.Destroyed or holdCard ~= card then return end
            dragCard = card
            holdInput, holdCard, holdStart = nil, nil, nil
            self._suppressOpen = true
            self._arranging = true
            self._holdActive = false
            card.ZIndex = 5
            local sc = card:FindFirstChildOfClass("UIScale")
            if sc then tween(sc, 0.16, { Scale = 1.12 }) end
            local st = card:FindFirstChildOfClass("UIStroke")
            if st then tween(st, 0.16, { Transparency = 0 }) end
            card.BackgroundColor3 = C.CardHover
            card.BackgroundTransparency = 0.82
        end)
    end
    UserInputService.InputBegan:Connect(function(input)
        if self.Destroyed or dragCard or holdCard then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not self.Home.Visible or not self.Main.Visible then return end
        local c = cardAt(input.Position)
        if c then self:_beginAppHold(c, input) end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if self.Destroyed then return end
        if holdCard and holdInput then
            if input == holdInput or input.UserInputType == Enum.UserInputType.MouseMovement then
                local threshold = holdInput.UserInputType == Enum.UserInputType.Touch and 10 or 30
                if (input.Position - holdStart).Magnitude > threshold then cancel() end
            end
            return
        end
        if not dragCard then return end
        local target = cardAt(input.Position)
        if target and target ~= dragCard then reorder(dragCard, target) end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if self.Destroyed then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if holdInput and (input == holdInput or holdInput.UserInputType == input.UserInputType) then cancel() end
        if not dragCard then return end
        stop()
        task.delay(0.15, function()
            if not self.Destroyed then self._suppressOpen = false end
        end)
    end)
    UserInputService.TouchTap:Connect(function(positions, processed)
        if self.Destroyed or processed then return end
        if self._arranging or self._holdActive then return end
        if not self.Home.Visible or not self.Main.Visible then return end
        local p = positions and positions[1]
        if not p then return end
        local c = cardAt(p)
        if not c then return end
        for name, app in pairs(self.Apps) do
            if app._card == c then
                self:OpenApp(name)
                return
            end
        end
    end)
end
function XaiGDevice:_makeGestureFold()
    if not self.GestureFoldEnabled then return end
    local active, startDist, cooldown = {}, nil, false
    local function dist(a, b)
        local d = a - b
        return math.sqrt(d.X * d.X + d.Y * d.Y)
    end
    UserInputService.TouchStarted:Connect(function(input)
        if self.Destroyed then return end
        active[input] = input.Position
        if self:_count(active) == 2 then
            local pts = {}
            for _, p in pairs(active) do table.insert(pts, p) end
            startDist = dist(pts[1], pts[2])
        end
    end)
    UserInputService.TouchMoved:Connect(function(input)
        if self.Destroyed or active[input] == nil then return end
        active[input] = input.Position
        if not startDist or cooldown then return end
        local pts = {}
        for _, p in pairs(active) do table.insert(pts, p) end
        if #pts < 2 then return end
        local ratio = dist(pts[1], pts[2]) / math.max(1, startDist)
        if ratio < 0.62 and not self.Folded then
            cooldown = true
            self:Fold()
            task.delay(0.6, function() cooldown = false end)
        elseif ratio > 1.55 and self.Folded then
            cooldown = true
            self:Unfold()
            task.delay(0.6, function() cooldown = false end)
        end
    end)
    UserInputService.TouchEnded:Connect(function(input)
        if self.Destroyed then return end
        active[input] = nil
        local n = 0
        for _ in pairs(active) do n = n + 1 end
        if n < 2 then startDist = nil end
    end)
end
function XaiGDevice:_count(tbl)
    local n = 0
    for _ in pairs(tbl) do n = n + 1 end
    return n
end
function XaiGDevice:AddApp(name, icon)
    local existing = self.Apps[name]
    if existing then return existing end
    if self.Destroyed then return nil end
    local app = newApp(name, icon)
    self.Apps[name] = app
    table.insert(self.AppOrder, name)
    local card = makeButton(self.AppGrid, "", UDim2.fromOffset(132, 102), C.GlassCard)
    card.LayoutOrder = #self.AppGrid:GetChildren()
    card.Text = ""
    card.ClipsDescendants = true
    card.BackgroundTransparency = 1
    corner(card, 16)
    local sc = create("UIScale", { Scale = 1 }, card)
    local iconLabel = label(card, app.Icon, 26, C.White, Enum.Font.GothamBold)
    iconLabel.Position = UDim2.fromOffset(0, 22)
    iconLabel.Size = UDim2.new(1, 0, 0, 32)
    iconLabel.TextXAlignment = Enum.TextXAlignment.Center
    local nameLabel = label(card, name, 12, C.Muted, Enum.Font.GothamBold)
    nameLabel.Position = UDim2.fromOffset(0, 60)
    nameLabel.Size = UDim2.new(1, 0, 0, 16)
    nameLabel.TextXAlignment = Enum.TextXAlignment.Center
    app._card, app._nameLabel, app._badge = card, nameLabel, nil
    local idx = #self.AppGrid:GetChildren()
    sc.Scale = 0.85
    task.delay(idx * 0.045, function()
        if self.Destroyed or not card.Parent then return end
        tween(sc, 0.32, { Scale = 1 })
    end)
    local function busy() return self._holdActive or self._arranging end
    card.MouseEnter:Connect(function()
        if self.Destroyed or busy() then return end
        tween(sc, 0.18, { Scale = 1.08 })
        tween(iconLabel, 0.18, { TextColor3 = C.PinkLight })
        tween(nameLabel, 0.18, { TextColor3 = C.White })
    end)
    card.MouseLeave:Connect(function()
        if self.Destroyed or busy() then return end
        tween(sc, 0.18, { Scale = 1 })
        tween(iconLabel, 0.18, { TextColor3 = C.White })
        tween(nameLabel, 0.18, { TextColor3 = C.Muted })
    end)
    card.MouseButton1Down:Connect(function()
        if self.Destroyed or busy() then return end
        tween(sc, 0.1, { Scale = 0.94 })
    end)
    card.MouseButton1Up:Connect(function()
        if self.Destroyed or busy() then return end
        tween(sc, 0.14, { Scale = 1 })
    end)
    card.InputBegan:Connect(function(input)
        if self.Destroyed then return end
        self:_beginAppHold(card, input)
    end)
    card.MouseButton1Click:Connect(function()
        if self.Destroyed then return end
        self:OpenApp(name)
    end)
    return app
end
function XaiGDevice:SetAppStatus(name, status)
    local app = self.Apps[name]
    if not app then return end
    if app._nameLabel then
        if status == "locked" or status == "failed" then
            app._nameLabel.TextColor3 = C.Red
        elseif status == "running" then
            app._nameLabel.TextColor3 = C.White
        else
            app._nameLabel.TextColor3 = C.Muted
        end
    end
end
function XaiGDevice:_updateAppCanvas()
    if self.Destroyed or not self.AppLayout or not self.AppBody then return end
    local scale = (self.Scale and self.Scale.Scale) or 1
    if scale <= 0 then scale = 1 end
    local contentHeight = (self.AppLayout.AbsoluteContentSize.Y / scale) + 40
    local windowHeight = (self.AppBody.AbsoluteWindowSize.Y / scale)
    self.AppBody.CanvasSize = UDim2.fromOffset(0, math.max(contentHeight, windowHeight))
end
function XaiGDevice:_updateScrollbars()
    local touchOnly = UserInputService.TouchEnabled
        and not UserInputService.MouseEnabled
        and not UserInputService.KeyboardEnabled
    local thickness = touchOnly and 4 or 3
    if self.AppGrid then self.AppGrid.ScrollBarThickness = thickness end
    if self.AppBody then self.AppBody.ScrollBarThickness = thickness end
end
function XaiGDevice:_stopFling()
    if self._flingConn then
        pcall(function() self._flingConn:Disconnect() end)
        self._flingConn = nil
    end
end
function XaiGDevice:_startFling(area, vx, vy)
    self:_stopFling()
    if not area then return end
    local decay, eps = 0.90, 20
    local conn
    conn = RunService.Heartbeat:Connect(function(dt)
        if self.Destroyed or not area.Visible then
            self:_stopFling()
            return
        end
        vx = vx * (decay ^ (dt * 60))
        vy = vy * (decay ^ (dt * 60))
        if math.abs(vx) < eps and math.abs(vy) < eps then
            self:_stopFling()
            return
        end
        local canvas, viewport = area.AbsoluteCanvasSize, area.AbsoluteWindowSize
        local pos = area.CanvasPosition
        local nx = math.clamp(pos.X + vx * dt, 0, math.max(0, canvas.X - viewport.X))
        local ny = math.clamp(pos.Y + vy * dt, 0, math.max(0, canvas.Y - viewport.Y))
        area.CanvasPosition = Vector2.new(nx, ny)
    end)
    self._flingConn = conn
end
function XaiGDevice:_renderAppPage(app, buildFn)
    if self.Destroyed or not self.AppBody then return end
    for _, ch in ipairs(self.AppBody:GetChildren()) do
        if ch ~= self.AppLayout and not ch:IsA("UIPadding") then ch:Destroy() end
    end
    self.AppBody.CanvasPosition = Vector2.zero
    if type(buildFn) == "function" then
        local ok, err = pcall(buildFn, self.AppBody)
        if not ok then
            warn("[XaiG] app build error:", err)
        end
    end
    self:_updateAppCanvas()
end
function XaiGDevice:OpenApp(name)
    if self.Destroyed or self._suppressOpen then return end
    local app = self.Apps[name]
    if not app then return end
    local now = os.clock()
    if self._lastOpenName == name and self._lastOpenTime and (now - self._lastOpenTime) < 0.25 then
        return
    end
    self._lastOpenName, self._lastOpenTime = name, now
    self.CurrentApp = name
    self.Home.Visible = false
    self.AppPage.Visible = true
    self.AppTitle.Text = app.Icon .. "   " .. app.Name
    self.AppPage.Position = UDim2.fromOffset(22, 0)
    local rec = self.AppRecords[name]
    self:_renderAppPage(app, rec and rec.buildFn or nil)
    tween(self.AppPage, 0.26, { Position = UDim2.fromOffset(0, 0) })
end
function XaiGDevice:GoHome(animate)
    if self.Destroyed then return end
    if animate == nil then animate = true end
    self.CurrentApp = nil
    self.Home.Visible = true
    if animate then
        self.Home.Position = UDim2.fromOffset(-22, 0)
        tween(self.Home, 0.24, { Position = UDim2.fromOffset(0, 0) })
        tween(self.AppPage, 0.2, { Position = UDim2.fromOffset(22, 0) })
        task.delay(0.2, function()
            if not self.Destroyed and self.CurrentApp == nil then
                self.AppPage.Visible = false
            end
        end)
    else
        self.Home.Position = UDim2.fromOffset(0, 0)
        self.AppPage.Visible = false
    end
end
function XaiGDevice:_syncGlow()
    if self.Destroyed or not self.Glow or not self.Main then return end
    if not self._glowBound then
        self._glowBound = true
        self.Main:GetPropertyChangedSignal("Position"):Connect(function()
            if not self.Destroyed then self:_syncGlow() end
        end)
        self.Main:GetPropertyChangedSignal("Size"):Connect(function()
            if not self.Destroyed then
                self:_applyPositionClamped(self.Main.Position)
                self:_syncGlow()
            end
        end)
    end
    self.Glow.AnchorPoint = self.Main.AnchorPoint
    self.Glow.Position = self.Main.Position
    self.Glow.Size = self.Main.Size + UDim2.fromOffset(60, 60)
    self.Glow.Visible = self.Main.Visible
end
function XaiGDevice:_currentSize()
    if self.Folded then
        local w = self.FoldWidth or XaiGDevice.Sizes.Folded.X
        local h = self.Height or XaiGDevice.Sizes.Folded.Y
        return Vector2.new(w, h)
    end
    local w = self.UnfoldWidth or XaiGDevice.Sizes.Unfolded.X
    local h = self.Height or XaiGDevice.Sizes.Unfolded.Y
    return Vector2.new(w, h)
end
local function opacityPropsOf(obj)
    local list = {}
    if obj:IsA("GuiObject") then table.insert(list, "BackgroundTransparency") end
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        table.insert(list, "TextTransparency")
        table.insert(list, "TextStrokeTransparency")
    end
    if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
        table.insert(list, "ImageTransparency")
    end
    if obj:IsA("UIStroke") then table.insert(list, "Transparency") end
    return list
end
function XaiGDevice:_applyOpacityInstance(obj)
    if not obj then return end
    local extra = 1 - (math.clamp(self.Opacity or 100, 45, 100) / 100)
    self._transBase = self._transBase or {}
    self._transApplied = self._transApplied or {}
    self._transExtra = self._transExtra or {}
    local base = self._transBase[obj] or {}
    local applied = self._transApplied[obj] or {}
    self._transBase[obj] = base
    self._transApplied[obj] = applied
    for _, prop in ipairs(opacityPropsOf(obj)) do
        local cur = obj[prop]
        local b = base[prop]
        if b == nil then
            b = cur
        elseif applied[prop] ~= nil and math.abs(cur - applied[prop]) > 1e-4 then
            b = cur
        end
        base[prop] = b
        local v = math.clamp(b + extra * (1 - b), 0, 1)
        if math.abs(cur - v) > 1e-6 then
            obj[prop] = v
        end
        applied[prop] = v
    end
end
function XaiGDevice:_applyOpacity()
    if not self.Root then return end
    self:_applyOpacityInstance(self.Root)
    for _, obj in ipairs(self.Root:GetDescendants()) do
        self:_applyOpacityInstance(obj)
    end
    for obj in pairs(self._transBase or {}) do
        if not obj:IsDescendantOf(self.Root) then
            self._transBase[obj] = nil
            self._transApplied[obj] = nil
            if self._transExtra then self._transExtra[obj] = nil end
        end
    end
end
function XaiGDevice:SetOpacity(percent)
    local v = tonumber(percent) or 100
    self.Opacity = math.clamp(v, 45, 100)
    if self.Root then self:_applyOpacity() end
    return self.Opacity
end
function XaiGDevice:SetSizes(sizes)
    sizes = sizes or {}
    local limits = XaiGDevice.SizeLimits
    local h = tonumber(sizes.height)
    if h then
        self.Height = math.clamp(h, limits.Height[1], limits.Height[2])
    end
    local fw = tonumber(sizes.foldWidth)
    if fw then
        self.FoldWidth = math.clamp(fw, limits.FoldWidth[1], limits.FoldWidth[2])
    end
    local uw = tonumber(sizes.unfoldWidth)
    if uw then
        self.UnfoldWidth = math.clamp(uw, limits.UnfoldWidth[1], limits.UnfoldWidth[2])
    end
    if not self.Destroyed then
        self:_applyFoldState(true)
    end
end
function XaiGDevice:_applyFoldState(instant)
    local sz = self:_currentSize()
    self.FoldButton.Text = self.Folded and "[ ]" or "[x]"
    if instant then
        self.Main.Size = UDim2.fromOffset(sz.X, sz.Y)
        self:_applyPositionClamped(self.Main.Position)
        self:_syncGlow()
        return
    end
    tween(self.Main, 0.25, { Size = UDim2.fromOffset(sz.X, sz.Y) })
    task.delay(0.05, function()
        if not self.Destroyed then self:_syncGlow() end
    end)
end
function XaiGDevice:Fold()
    if self.Destroyed or self.Folded then return end
    self.Folded = true
    self:_applyFoldState(false)
end
function XaiGDevice:Unfold()
    if self.Destroyed or not self.Folded then return end
    self.Folded = false
    self:_applyFoldState(false)
end
function XaiGDevice:ToggleFold()
    if self.Folded then self:Unfold() else self:Fold() end
end
function XaiGDevice:Show()
    if self.Destroyed then return end
    self.Visible = true
    self.Minimized = false
    self.Mini.Visible = false
    self.Main.Visible = true
    self.Glow.Visible = true
    local sz = self:_currentSize()
    self.Main.Size = UDim2.fromOffset(sz.X * 0.92, sz.Y * 0.92)
    self.Main.Position = UDim2.fromScale(0.5, 0.5)
    self.Glow.BackgroundTransparency = 1
    self:_syncGlow()
    tween(self.Main, 0.34, { Size = UDim2.fromOffset(sz.X, sz.Y) })
    tween(self.Glow, 0.34, { BackgroundTransparency = 0.88 })
end
function XaiGDevice:Minimize()
    if self.Destroyed or not self.Visible then return end
    self.Minimized = true
    local sz = self:_currentSize()
    tween(self.Main, 0.18, { Size = UDim2.fromOffset(sz.X * 0.92, sz.Y * 0.92) })
    tween(self.Glow, 0.18, { BackgroundTransparency = 1 })
    task.delay(0.18, function()
        if self.Destroyed or not self.Minimized then return end
        self.Main.Visible = false
        self.Glow.Visible = false
        self.Mini.Visible = true
        self.Mini.Size = UDim2.fromOffset(150, 44)
        tween(self.Mini, 0.22, { Size = UDim2.fromOffset(175, 48) })
    end)
end
function XaiGDevice:Restore()
    if self.Destroyed then return end
    self.Minimized = false
    self.Visible = true
    self.Mini.Visible = false
    self.Main.Visible = true
    self.Glow.Visible = true
    local sz = self:_currentSize()
    self.Main.Size = UDim2.fromOffset(sz.X * 0.92, sz.Y * 0.92)
    self.Glow.BackgroundTransparency = 1
    self:_syncGlow()
    tween(self.Main, 0.32, { Size = UDim2.fromOffset(sz.X, sz.Y) })
    tween(self.Glow, 0.32, { BackgroundTransparency = 0.88 })
end
function XaiGDevice:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true
    self.onClose = nil
    self:_stopFling()
    for _, c in ipairs(self._conns) do
        pcall(function() c:Disconnect() end)
    end
    self._conns = {}
    if self.Gui then self.Gui:Destroy() end
end
local function destroyCtx(ctx)
    if not ctx then return end
    for _, c in ipairs(ctx._conns or {}) do pcall(function() c:Disconnect() end) end
    for _, i in ipairs(ctx._insts or {}) do pcall(function() i:Destroy() end) end
    for _, t in ipairs(ctx._tasks or {}) do pcall(task.cancel, t) end
    ctx._conns, ctx._insts, ctx._tasks = {}, {}, {}
end
local function waitFor(pred, timeout)
    local t0 = os.clock()
    while true do
        local ok, r = pcall(pred)
        if ok and r then return true end
        if timeout and (os.clock() - t0) >= timeout then return false end
        task.wait(0.1)
    end
end
local XaiGCore = {}
XaiGCore.__index = XaiGCore
function XaiGCore.new(options)
    options = options or {}
    local self = setmetatable({}, XaiGCore)
    self.Device = options.device
    self.Store = ConfigStore.new(options.configName or "config")
    self.ErrorLimit = tonumber(options.errorLimit) or 5
    self.Features = {}
    self.Order = {}
    self.Dispatch = { heartbeat = {}, stepped = {}, renderstepped = {}, interval = {} }
    self.LoopConns = {}
    self.Booted = false
    self.Destroyed = false
    self.FeaturesChanged = nil
    self._saveScheduled = false
    self._saveTask = nil
    self._skipSave = false
    self.SaveDebounce = tonumber(options.saveDebounce) or 0.75
    self._closeConn = nil
    self._playerLeaveConn = nil
    if canPersist() then
        pcall(function()
            self._closeConn = game:BindToClose(function()
                if not self.Destroyed then self:_forceSave() end
            end)
        end)
        pcall(function()
            if Player then
                self._playerLeaveConn = Player.AncestryChanged:Connect(function(child, parent)
                    if child == Player and parent == nil then
                        self:_forceSave()
                    end
                end)
            end
        end)
    end
    if self.Store._dirty then
        self:_queueSave()
    end
    return self
end
function XaiGCore:ValidateRecord(module)
    local required = { "checker", "init", "unload" }
    local missing = {}
    for _, name in ipairs(required) do
        if type(module[name]) ~= "function" then
            table.insert(missing, name)
        end
    end
    return #missing == 0, missing
end
function XaiGCore:_selfDestruct(reason)
    warn("\n\n=======================================================\n[XaiG FATAL ERROR]\nReason: " .. reason .. "\nDestroying window now to prevent a broken state.\n=======================================================\n")
    task.defer(function()
        if self.Device and not self.Device.Destroyed then
            if self.Device.onClose then
                pcall(self.Device.onClose)
            else
                self.Device:Destroy()
            end
        end
    end)
end
function XaiGCore:Register(config)
    if self.Destroyed then return nil end
    local name = config and (config.name or config.Name)
    if type(name) ~= "string" then
        self:_selfDestruct("feature registration refused: missing name")
        return nil
    end
    if self.Features[name] then
        warn("[XaiG] feature already registered:", name)
        return self.Features[name]
    end
    local internal = config.internal == true or config.app == false
    local targetApp = config.targetApp or config.TargetApp
    if not internal then
        if type(targetApp) ~= "string" or targetApp == "" then
            self:_selfDestruct(string.format("feature '%s' refused: missing targetApp field", name))
            return nil
        end
        local dev = self.Device
        if not dev or dev.Destroyed or not dev.Apps[targetApp] then
            self:_selfDestruct(string.format("feature '%s' refused: targetApp '%s' does not exist", name, tostring(targetApp)))
            return nil
        end
    end
    local ok, missing = self:ValidateRecord(config)
    if not ok then
        self:_selfDestruct(string.format("feature '%s' missing required field(s): %s", name, table.concat(missing, ", ")))
        return nil
    end
    local record = {
        Name = name, Icon = config.icon, Module = config,
        UseApp = not internal,
        Internal = internal,
        TargetApp = targetApp,
        State = "registered", Reason = nil, Ctx = nil,
        InjectedControls = nil, InjectedBuildFn = nil,
    }
    self.Features[name] = record
    table.insert(self.Order, name)
    if self.Booted and not record.Internal then
        task.defer(function()
            if not self.Destroyed then self:Load(name) end
        end)
    end
    return record
end
function XaiGCore:FeatureConfig(name, defaults, migrateFn)
    defaults = defaults or {}
    local cfg = {}
    for k, v in pairs(defaults) do
        cfg[k] = v
    end
    local raw = self.Store:Get(name)
    local migrated = raw
    local migrationRan = false
    if type(migrateFn) == "function" then
        local ok, result = pcall(migrateFn, raw, {
            placeId = self.Store.PlaceId,
            universeId = self.Store.UniverseId,
            storeVersion = self.Store.Data.version,
            defaults = defaults,
        })
        if ok and type(result) == "table" then
            migrated = result
            if migrated ~= raw then
                self.Store.Data[name] = migrated
            end
            migrationRan = true
        else
            warn("[XaiG] config migration failed for '" .. name .. "': " .. tostring(result))
        end
    end
    local typeMap = {}
    for k, v in pairs(defaults) do
        typeMap[k] = type(v)
    end
    local changed = migrationRan
    for k, v in pairs(migrated) do
        local expected = typeMap[k]
        if expected ~= nil and type(v) ~= expected then
            warn(string.format("[XaiG] config '%s.%s' has wrong type (%s); using default",
                name, tostring(k), type(v)))
            migrated[k] = nil
            changed = true
        end
    end
    for k, v in pairs(migrated) do
        local expected = typeMap[k]
        if expected ~= nil and type(v) == expected then
            cfg[k] = v
        end
    end
    for k, expected in pairs(typeMap) do
        if type(migrated[k]) ~= expected then
            migrated[k] = defaults[k]
            changed = true
        end
    end
    if changed then
        self.Store.Data[name] = migrated
        self.Store._dirty = true
        self:_queueSave()
    end
    return cfg
end
function XaiGCore:_setStored(name, key, value)
    local t = typeof(value)
    if t ~= "string" and t ~= "number" and t ~= "boolean" then return end
    self.Store:Get(name)[key] = value
    self.Store._dirty = true
    self:_queueSave()
end
function XaiGCore:_queueSave()
    if self._saveScheduled then return end
    self._saveScheduled = true
    self._saveTask = task.delay(self.SaveDebounce or 0.75, function()
        self._saveScheduled = false
        self._saveTask = nil
        if not self.Destroyed and self.Store then
            self.Store:Save()
        end
    end)
end
function XaiGCore:_forceSave()
    if self._saveTask then
        task.cancel(self._saveTask)
        self._saveTask = nil
    end
    self._saveScheduled = false
    if self.Store then
        self.Store:Save()
    end
end
function XaiGCore:_createCtx(record)
    local core = self
    local ctx = {}
    ctx.name = record.Name
    ctx.player = Player
    ctx.device = nil
    ctx.core = nil
    ctx._conns, ctx._insts, ctx._tasks = {}, {}, {}
    local migrateFn = record.Module.migrate or record.Module.migration
    ctx.config = self:FeatureConfig(record.Name, record.Module.config, migrateFn)
    ctx.state = nil
    ctx.render = nil
    function ctx:Log(...) warn("[XaiG:" .. ctx.name .. "]", ...) end
    function ctx:Get(key, default)
        local v = ctx.config[key]
        if v == nil then return default end
        return v
    end
    function ctx:Set(key, value)
        ctx.config[key] = value
        core:_setStored(record.Name, key, value)
        return value
    end
    function ctx:Connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(ctx._conns, c)
        return c
    end
    function ctx:Track(inst)
        table.insert(ctx._insts, inst)
        return inst
    end
    function ctx:Spawn(fn)
        task.spawn(function()
            local ok, err = pcall(fn)
            if not ok then warn("[XaiG:" .. ctx.name .. "]", err) end
        end)
    end
    function ctx:Delay(sec, fn)
        local t = task.delay(sec, function()
            local ok, err = pcall(fn)
            if not ok then warn("[XaiG:" .. ctx.name .. "]", err) end
        end)
        table.insert(ctx._tasks, t)
        return t
    end
    function ctx:Unload()
        task.defer(function()
            if not core.Destroyed then core:Unload(record.Name) end
        end)
    end
    return ctx
end
function XaiGCore:_badge(record)
    local device = self.Device
    if device and not device.Destroyed and record.UseApp and record.TargetApp then
        device:SetAppStatus(record.TargetApp, record.State)
    end
    if self.FeaturesChanged then pcall(self.FeaturesChanged) end
end
function XaiGCore:_buildInjection(record)
    local device = self.Device
    if not device or device.Destroyed then return nil end
    local ctx = record.Ctx
    if not ctx or type(ctx.render) ~= "table" then return nil end
    local manifest = ctx.render
    return function(body)
        local controls = Render.build(body, manifest)
        record.InjectedControls = controls
        for i, entry in ipairs(manifest) do
            local c = controls[i]
            if c then
                if entry.kind == "toggle" and c.widget then
                    c.widget.MouseButton1Click:Connect(function()
                        if record.Ctx ~= ctx then return end
                        local key = entry.key
                        if not key then return end
                        ctx.state[key] = not ctx.state[key]
                        if entry.configKey then ctx:Set(entry.configKey, ctx.state[key]) end
                        Render.syncOne(entry, c, ctx)
                        if type(entry.callback) == "function" then
                            protect(entry.callback, ctx.state[key], ctx)
                        end
                    end)
                elseif entry.kind == "slider" and c.rail then
                    local rail = c.rail
                    local dragging = false
                    local function setFromX(x)
                        if record.Ctx ~= ctx then return end
                        local p, s = rail.AbsolutePosition, rail.AbsoluteSize
                        local f = math.clamp((x - p.X) / math.max(s.X, 1), 0, 1)
                        local raw = c.min + (c.max - c.min) * f
                        local v = math.floor(raw / c.step + 0.5) * c.step
                        ctx.state[entry.key] = v
                        if entry.configKey then ctx:Set(entry.configKey, v) end
                        Render.syncOne(entry, c, ctx)
                        if type(entry.callback) == "function" then
                            protect(entry.callback, v, ctx)
                        end
                    end
                    rail.InputBegan:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseButton1
                            or input.UserInputType == Enum.UserInputType.Touch then
                            dragging = true
                            device._inputCapture = true
                            setFromX(input.Position.X)
                        end
                    end)
                    UserInputService.InputChanged:Connect(function(input)
                        if record.Ctx ~= ctx then return end
                        if not dragging then return end
                        if input.UserInputType == Enum.UserInputType.MouseMovement
                            or input.UserInputType == Enum.UserInputType.Touch then
                            setFromX(input.Position.X)
                        end
                    end)
                    UserInputService.InputEnded:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseButton1
                            or input.UserInputType == Enum.UserInputType.Touch then
                            if dragging then
                                dragging = false
                                device._inputCapture = false
                            end
                        end
                    end)
                elseif entry.kind == "input" and c.input then
                    c.input.FocusLost:Connect(function(enterPressed)
                        if record.Ctx ~= ctx then return end
                        local v = c.input.Text
                        ctx.state[entry.key] = v
                        if entry.configKey then ctx:Set(entry.configKey, v) end
                        if type(entry.callback) == "function" then
                            protect(entry.callback, v, enterPressed, ctx)
                        end
                    end)
                elseif entry.kind == "dropdown" and c.setOnChange then
                    c.setOnChange(function(v)
                        if record.Ctx ~= ctx then return end
                        ctx.state[entry.key] = v
                        if entry.configKey then ctx:Set(entry.configKey, v) end
                        if type(entry.callback) == "function" then
                            protect(entry.callback, v, ctx)
                        end
                    end)
                elseif entry.kind == "button" and c.widget then
                    c.widget.MouseButton1Click:Connect(function()
                        if record.Ctx ~= ctx then return end
                        if type(entry.callback) == "function" then
                            protect(entry.callback, ctx)
                        end
                    end)
                end
            end
        end
        for i, entry in ipairs(manifest) do
            if controls[i] then Render.syncOne(entry, controls[i], ctx) end
        end
        local hb = RunService.Heartbeat:Connect(function()
            if device.Destroyed or record.Ctx ~= ctx or record.State ~= "running" then
                if hb then hb:Disconnect() end
                return
            end
            if device.CurrentApp ~= record.TargetApp then return end
            for i, entry in ipairs(manifest) do
                if controls[i] then Render.syncOne(entry, controls[i], ctx) end
            end
        end)
        task.delay(0.5, function()
            if device.AppRecords[record.TargetApp] then
                device.AppRecords[record.TargetApp].buildFn = record.InjectedBuildFn
            end
        end)
    end
end
function XaiGCore:_installInjection(record)
    local device = self.Device
    if not device or device.Destroyed then return nil end
    if not record.TargetApp then return nil end
    local buildFn = self:_buildInjection(record)
    record.InjectedBuildFn = buildFn
    local rec = device.AppRecords[record.TargetApp]
    if not rec then
        rec = { name = record.TargetApp, buildFn = nil, feature = nil }
        device.AppRecords[record.TargetApp] = rec
    end
    rec.feature = record.Name
    rec.buildFn = buildFn
    if device.CurrentApp == record.TargetApp then
        device:_renderAppPage(device.Apps[record.TargetApp], buildFn)
    end
    return buildFn
end
function XaiGCore:_removeInjection(record)
    local device = self.Device
    if not device or device.Destroyed then return end
    local rec = device.AppRecords[record.TargetApp]
    if rec and rec.feature == record.Name then
        rec.feature = nil
        rec.buildFn = nil
    end
    record.InjectedControls = nil
    record.InjectedBuildFn = nil
    if device.CurrentApp == record.TargetApp then
        device:_renderAppPage(device.Apps[record.TargetApp], nil)
    end
end
function XaiGCore:Load(name)
    if self.Destroyed then return false, "core destroyed" end
    local record = self.Features[name]
    if not record then return false, "no such feature" end
    if record.State == "running" then return false, "already running" end
    if not record.Internal then
        local dev = self.Device
        if not dev or dev.Destroyed then return false, "device destroyed" end
        if type(record.TargetApp) ~= "string" or not dev.Apps[record.TargetApp] then
            record.State = "unbound"
            record.Reason = "targetApp missing: " .. tostring(record.TargetApp)
            self:_badge(record)
            return false, record.Reason
        end
        local existing = dev.AppRecords[record.TargetApp]
        if existing and existing.feature and existing.feature ~= name then
            record.State = "unbound"
            record.Reason = "targetApp occupied by feature: " .. existing.feature
            self:_badge(record)
            return false, record.Reason
        end
    end
    destroyCtx(record.Ctx)
    record.Ctx, record.Reason = nil, nil
    local ctx = self:_createCtx(record)
    record.Ctx = ctx
    local ok, passed, reason = pcall(record.Module.checker, ctx)
    if not ok then
        record.State = "locked"
        record.Reason = "checker error: " .. short(passed, 80)
        destroyCtx(ctx); record.Ctx = nil
        self:_badge(record)
        return false, record.Reason
    end
    if passed == nil or passed == false then
        record.State = "locked"
        record.Reason = short(reason or "unsupported", 80)
        destroyCtx(ctx); record.Ctx = nil
        self:_badge(record)
        return false, record.Reason
    end
    record.State = "loading"
    self:_badge(record)
    local initOk, initErr = pcall(record.Module.init, ctx)
    if not initOk then
        record.State = "failed"
        record.Reason = "init error: " .. short(initErr, 80)
        destroyCtx(ctx); record.Ctx = nil
        self:_badge(record)
        return false, record.Reason
    end
    if type(ctx.state) ~= "table" then ctx.state = {} end
    if type(ctx.render) ~= "table" then ctx.render = {} end
    record.State = "running"
    if not record.Internal then
        self:_installInjection(record)
    end
    self:_registerHooks(record)
    self:_badge(record)
    return true
end
function XaiGCore:_registerHooks(record)
    local module, ctx = record.Module, record.Ctx
    local plain = {
        { hook = "heartbeat", list = "heartbeat" },
        { hook = "stepped", list = "stepped" },
        { hook = "renderstepped", list = "renderstepped" },
    }
    for _, h in ipairs(plain) do
        local fn = module[h.hook]
        if type(fn) == "function" then
            table.insert(self.Dispatch[h.list], {
                name = record.Name, fn = fn, ctx = ctx,
                errors = 0, active = true, dead = false,
            })
            self:_ensureLoop(h.list)
        end
    end
    local fn = module.intervalFn
    if type(fn) == "function" and type(module.interval) == "number" and module.interval > 0 then
        table.insert(self.Dispatch.interval, {
            name = record.Name, fn = fn, ctx = ctx,
            errors = 0, active = true, dead = false,
            interval = math.max(module.interval, 16), acc = 0,
        })
        self:_ensureLoop("interval")
    end
end
function XaiGCore:_ensureLoop(kind)
    if self.LoopConns[kind] then return end
    local core = self
    if kind == "heartbeat" or kind == "interval" then
        self.LoopConns[kind] = RunService.Heartbeat:Connect(function(dt) core:_dispatch(kind, dt) end)
    elseif kind == "stepped" then
        self.LoopConns[kind] = RunService.Stepped:Connect(function(_, dt) core:_dispatch("stepped", dt) end)
    else
        self.LoopConns[kind] = RunService.RenderStepped:Connect(function(dt) core:_dispatch("renderstepped", dt) end)
    end
end
function XaiGCore:_dispatch(kind, dt)
    if self.Destroyed then return end
    local list = self.Dispatch[kind]
    local anyDead = false
    for i = 1, #list do
        local e = list[i]
        if e.dead then anyDead = true
        elseif e.active then
            local ok, err
            if kind == "interval" then
                e.acc = e.acc + dt * 1000
                if e.acc >= e.interval then
                    e.acc = e.acc % e.interval
                    ok, err = pcall(e.fn, e.ctx)
                    if ok then e.errors = 0 else self:_hookError(e, kind, err) end
                end
            else
                ok, err = pcall(e.fn, e.ctx, dt)
                if ok then e.errors = 0 else self:_hookError(e, kind, err) end
            end
        end
    end
    if anyDead then
        for i = #list, 1, -1 do
            if list[i].dead then table.remove(list, i) end
        end
    end
end
function XaiGCore:_hookError(entry, kind, err)
    entry.errors = entry.errors + 1
    if entry.errors >= self.ErrorLimit then
        entry.active = false
        warn(string.format("[XaiG] feature '%s' %s hook disabled after %d errors: %s",
            entry.name, kind, self.ErrorLimit, tostring(err)))
        local record = self.Features[entry.name]
        if record then
            self:Unload(entry.name, "error limit")
            record.State = "failed"
            record.Reason = kind .. " loop error: " .. short(err, 80)
            self:_badge(record)
        end
    else
        warn("[XaiG] " .. entry.name .. " " .. kind .. " error (" .. entry.errors .. "):", err)
    end
end
function XaiGCore:Unload(name, reason)
    local record = self.Features[name]
    if not record then return false end
    for _, ln in ipairs({ "heartbeat", "stepped", "renderstepped", "interval" }) do
        for _, e in ipairs(self.Dispatch[ln]) do
            if e.name == name then e.dead = true end
        end
    end
    if not record.Internal then
        self:_removeInjection(record)
    end
    local ctx = record.Ctx
    record.Ctx = nil
    if ctx and type(record.Module.unload) == "function" then
        local ok, err = pcall(record.Module.unload, ctx)
        if not ok then warn("[XaiG] unload error:", name, err) end
    end
    destroyCtx(ctx)
    record.State = "unloaded"
    record.Reason = reason
    self:_badge(record)
    self:_forceSave()
    return true
end
function XaiGCore:Reload(name)
    self:Unload(name)
    return self:Load(name)
end
function XaiGCore:LoadAll()
    for _, name in ipairs(self.Order) do
        local r = self.Features[name]
        if not r.Internal and r.State ~= "running" and r.State ~= "locked" and r.State ~= "unbound" then
            self:Load(name)
        end
    end
end
function XaiGCore:UnloadAll()
    for _, name in ipairs(self.Order) do
        if self.Features[name].State == "running" then
            self:Unload(name)
        end
    end
end
function XaiGCore:ReloadAll()
    for _, name in ipairs(self.Order) do
        if not self.Features[name].Internal then
            self:Reload(name)
        end
    end
end
function XaiGCore:RunGate()
    local checks = (self.GateConfig and self.GateConfig.checks) or {}
    local failed = {}
    local ctx = { player = Player }
    for i, check in ipairs(checks) do
        local name = check.name or ("check #" .. i)
        local ok, passed, reason = true, true, nil
        if type(check.test) == "function" then
            ok, passed, reason = pcall(check.test, ctx)
        end
        if not ok then
            table.insert(failed, { name = name, reason = "error: " .. short(passed, 60) })
        elseif not passed then
            table.insert(failed, { name = name, reason = short(reason or "failed", 60) })
        end
    end
    self.Gate = { passed = (#failed == 0), failed = failed }
    return self.Gate.passed
end
function XaiGCore:WaitReady(onStatus)
    local cfg = self.WaitConfig or {}
    local timeout = tonumber(cfg.timeout) or 20
    local notify = onStatus or function() end
    notify("waiting for game...")
    if cfg.gameLoaded ~= false and not game:IsLoaded() then
        if not waitFor(function() return game:IsLoaded() end, timeout) then
            return false, "game load timeout"
        end
    end
    if cfg.character then
        notify("waiting for character...")
        if not Player.Character then
            local arrived = false
            local conn = Player.CharacterAdded:Connect(function() arrived = true end)
            local ok = waitFor(function() return arrived end, timeout)
            conn:Disconnect()
            if not ok then return false, "character timeout" end
        end
    end
    if type(cfg.waitFor) == "function" then
        notify("waiting for dependencies...")
        local ok, err = pcall(cfg.waitFor)
        if not ok then return false, "waitFor error: " .. short(err, 60) end
    end
    notify("ready")
    return true
end
function XaiGCore:Shutdown()
    if self.Destroyed then return end
    self:UnloadAll()
    self.Destroyed = true
    for _, c in pairs(self.LoopConns) do
        pcall(function()
            if c then c:Disconnect() end
        end)
    end
    self.LoopConns = {}
    if self._playerLeaveConn then
        pcall(function() self._playerLeaveConn:Disconnect() end)
        self._playerLeaveConn = nil
    end
    self._closeConn = nil
    if not self._skipSave then
        self:_forceSave()
    end
end
local XaiG = {}
XaiG.__index = XaiG
XaiG.Version = "0.5.3"
XaiG.Device = XaiGDevice
XaiG.Window = function(options) return XaiG:CreateWindow(options) end
XaiG.new = XaiG.Window
XaiG.Gates = {}
function XaiG.Gates.custom(name, fn) return { name = name, test = fn } end
function XaiG.Gates.universe(id)
    return { name = "universe " .. tostring(id), test = function() return game.GameId == id end }
end
function XaiG.Gates.place(id)
    return { name = "place " .. tostring(id), test = function() return game.PlaceId == id end }
end
function XaiG.Gates.user(allow)
    return {
        name = "user allowlist",
        test = function()
            local list = type(allow) == "table" and allow or { allow }
            for _, e in ipairs(list) do
                if e == Player.UserId or e == Player.Name then return true end
            end
            return false, "user not whitelisted"
        end,
    }
end
function XaiG.Gates.executor(names)
    return {
        name = "executor",
        test = function()
            local n = executorName()
            if not n then return false, "no executor name" end
            n = n:lower()
            local list = type(names) == "table" and names or { names }
            for _, e in ipairs(list) do
                if n:find(tostring(e):lower(), 1, true) then return true end
            end
            return false, "executor not supported"
        end,
    }
end
function XaiG:CreateWindow(options)
    options = options or {}
    local device = XaiGDevice.new({
        Title = options.name or options.Title or "XaiG",
        Subtitle = options.subtitle or options.Subtitle or "XaiG v0.5.3",
        Folded = options.folded == true,
        GestureFoldEnabled = options.gestureFold ~= false,
        DisplayOrder = options.displayOrder or options.DisplayOrder,
    })
    local core = XaiGCore.new({
        device = device,
        configName = options.configName or options.ConfigName or "config",
        errorLimit = options.errorLimit,
        saveDebounce = options.saveDebounce,
    })
    core.GateConfig = options.gate or {}
    core.WaitConfig = options.waitLoad or {}
    local savedWindow = core.Store:Get("XaiG.Settings")
    device:SetOpacity(tonumber(savedWindow.opacity) or 100)
    device:SetSizes(savedWindow)
    local window = {
        Device = device, Core = core,
        Apps = {}, Features = {},
        Destroyed = false,
        _bootStatus = "booting...",
        _gateStatus = "pending...",
        _featureCounts = { running = 0, total = 0 },
    }
    local function recomputeFeatureCounts()
        local total, running = 0, 0
        for _, name in ipairs(core.Order) do
            local r = core.Features[name]
            if not r.Internal then
                total = total + 1
                if r.State == "running" then running = running + 1 end
            end
        end
        window._featureCounts.running = running
        window._featureCounts.total = total
    end
    core.FeaturesChanged = recomputeFeatureCounts
    recomputeFeatureCounts()
    function window:CreateApp(config)
        if type(config) == "string" then config = { name = config } end
        config = config or {}
        if config.build ~= nil then
            warn("\n\n=======================================================\n[XaiG FATAL ERROR] CreateApp refused!\nReason: 'config.build' is strictly not allowed.\nYou MUST define GUI inside CreateFeature's init using ctx.render.\nDestroying window now to prevent a broken state.\n=======================================================\n")
            task.defer(function()
                if not window.Destroyed then window:Destroy() end
            end)
            return nil
        end
        local name = config.name or config.text
        if type(name) ~= "string" or name == "" then
            warn("\n\n=======================================================\n[XaiG FATAL ERROR] CreateApp refused!\nReason: Missing 'name' field in configuration table.\nDestroying window now to prevent a broken state.\n=======================================================\n")
            task.defer(function()
                if not window.Destroyed then window:Destroy() end
            end)
            return nil
        end
        if self.Destroyed then return nil end
        if self.Apps[name] then return self.Apps[name] end
        local icon = config.icon
        if type(icon) ~= "string" or icon == "" then
            icon = string.upper(name:sub(1, 1))
        end
        local app = device:AddApp(name, tostring(icon):upper())
        if not app then return nil end
        self.Apps[name] = app
        return app
    end
    function window:CreateTab(config) return self:CreateApp(config) end
    function window:CreateFeature(config)
        if type(config) == "string" then config = { name = config } end
        config = config or {}
        if self.Destroyed then return nil end
        local record = core:Register(config)
        if not record then return nil end
        local handle = { Name = record.Name, Record = record }
        function handle:Load() return core:Load(record.Name) end
        function handle:Unload() return core:Unload(record.Name) end
        function handle:Reload() return core:Reload(record.Name) end
        function handle:State() return record.State end
        function handle:Reason() return record.Reason end
        self.Features[record.Name] = handle
        return handle
    end
    function window:GetApp(name) return self.Apps[name] end
    function window:GetFeature(name) return self.Features[name] end
    function window:LoadFeature(name) return core:Load(name) end
    function window:UnloadFeature(name) return core:Unload(name) end
    function window:ReloadFeature(name) return core:Reload(name) end
    function window:UnloadAll() core:UnloadAll() end
    function window:ReloadAll() core:ReloadAll() end
    function window:ListFeatures()
        local list = {}
        for _, name in ipairs(core.Order) do
            local r = core.Features[name]
            table.insert(list, {
                name = name,
                state = r.State,
                reason = r.Reason,
                internal = r.Internal,
                targetApp = r.TargetApp,
            })
        end
        return list
    end
    function window:RunGate() return core:RunGate() end
    function window:GetGateStatus() return core.Gate end
    function window:OpenApp(name) device:OpenApp(name) end
    function window:GoHome() device:GoHome() end
    function window:ToggleFold() device:ToggleFold() end
    function window:Show() device:Show() end
    function window:Minimize() device:Minimize() end
    function window:Restore() device:Restore() end
    function window:Destroy()
        if self.Destroyed then return end
        self.Destroyed = true
        core:Shutdown()
        device:Destroy()
    end
    if options.infoApp ~= false then
        local bootTime = os.clock()
        local gameNameCache = nil
        local infoRender = {
            { kind = "section", label = "SESSION" },
            { kind = "label", label = "User",      key = "user" },
            { kind = "label", label = "Display",   key = "display" },
            { kind = "label", label = "User ID",   key = "userid" },
            { kind = "divider" },
            { kind = "section", label = "GAME" },
            { kind = "label", label = "Game",      key = "game" },
            { kind = "label", label = "Universe",  key = "universe" },
            { kind = "label", label = "Place ID",  key = "place" },
            { kind = "label", label = "Job ID",    key = "job" },
            { kind = "label", label = "Version",   key = "version" },
            { kind = "label", label = "Players",   key = "players" },
            { kind = "divider" },
            { kind = "section", label = "RUNTIME" },
            { kind = "label", label = "Executor",  key = "executor" },
            { kind = "label", label = "FPS",       key = "fps" },
            { kind = "label", label = "Uptime",    key = "uptime" },
            { kind = "label", label = "Status",    key = "status" },
            { kind = "label", label = "Gate",      key = "gate" },
            { kind = "label", label = "Features",  key = "features" },
        }
        task.spawn(function()
            local ok, info = pcall(function()
                return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
            end)
            if ok and type(info) == "table" and type(info.Name) == "string" then
                gameNameCache = info.Name
            end
        end)
        local infoCtx = { state = {} }
        local fpsFrames, fpsElapsed = 0, 0
        local lastFpsSample = 0
        local fpsConn = RunService.Heartbeat:Connect(function(dt)
            if device.Destroyed then
                if fpsConn then fpsConn:Disconnect() end
                return
            end
            fpsFrames = fpsFrames + 1
            fpsElapsed = fpsElapsed + dt
            if fpsElapsed >= 0.5 then
                lastFpsSample = math.floor(fpsFrames / fpsElapsed + 0.5)
                fpsFrames, fpsElapsed = 0, 0
            end
        end)
        table.insert(device._conns, fpsConn)
        window:CreateApp({ name = "Info", icon = "ℹ️" })
        device.AppRecords["Info"] = {
            name = "Info",
            feature = "XaiG.InfoInternal",
            buildFn = function(body)
                local controls = Render.build(body, infoRender)
                local function refresh()
                    infoCtx.state.user     = Player.Name
                    infoCtx.state.display  = tostring(Player.DisplayName or Player.Name)
                    infoCtx.state.userid   = tostring(Player.UserId)
                    infoCtx.state.game     = tostring(gameNameCache or game.Name)
                    infoCtx.state.universe = tostring(game.GameId)
                    infoCtx.state.place    = tostring(game.PlaceId)
                    infoCtx.state.job      = short(tostring(game.JobId), 22)
                    infoCtx.state.version  = tostring(game.PlaceVersion)
                    infoCtx.state.players  = tostring(#Players:GetPlayers())
                    infoCtx.state.executor = tostring(executorName() or "unknown")
                    infoCtx.state.fps      = tostring(lastFpsSample)
                    infoCtx.state.uptime   = formatTime(os.clock() - bootTime)
                    infoCtx.state.status   = tostring(window._bootStatus or "booting...")
                    infoCtx.state.gate     = tostring(window._gateStatus or "pending...")
                    infoCtx.state.features = string.format("%d/%d running",
                        window._featureCounts.running or 0, window._featureCounts.total or 0)
                    for i, entry in ipairs(infoRender) do
                        if controls[i] then Render.syncOne(entry, controls[i], infoCtx) end
                    end
                end
                refresh()
                local hb = RunService.Heartbeat:Connect(function()
                    if device.Destroyed then
                        if hb then hb:Disconnect() end
                        return
                    end
                    refresh()
                end)
                device._infoHeartbeat = hb
            end,
        }
    end
    if type(options.features) == "table" then
        for _, fc in ipairs(options.features) do
            window:CreateFeature(fc)
        end
    end
    device:Show()
    if options.infoApp ~= false then
        device:OpenApp("Info")
    end
    if options.settingsApp ~= false then
        task.defer(function()
            if device.Destroyed then return end
            window:CreateApp({ name = "Settings", icon = "⚙️" })
            device.AppRecords["Settings"] = {
                name = "Settings",
                feature = "XaiG.SettingsInternal",
                buildFn = function(body)
                    local manifest = {
                        { kind = "section", label = "DEVICE" },
                        { kind = "slider",  label = "GUI Opacity",   key = "opacity",      min = 45,  max = 100,  step = 1 },
                        { kind = "slider",  label = "Height",        key = "height",       min = 300, max = 700,  step = 1 },
                        { kind = "slider",  label = "Fold width",    key = "foldWidth",    min = 183, max = 594,  step = 1 },
                        { kind = "slider",  label = "Unfold width",  key = "unfoldWidth",  min = 422, max = 1368, step = 1 },
                        { kind = "divider" },
                        { kind = "section", label = "RUNTIME" },
                        { kind = "label",   label = "Version",       key = "version" },
                        { kind = "divider" },
                        { kind = "section", label = "DANGER ZONE" },
                        { kind = "button",  label = "⚠️  Factory Reset", key = "factoryReset" },
                    }
                    local controls = Render.build(body, manifest)
                    local saved = core.Store:Get("XaiG.Settings")
                    local ctx = { state = {
                        version = "0.5.3",
                        opacity = math.clamp(tonumber(saved.opacity) or device.Opacity or 100, 45, 100),
                        height = math.clamp(tonumber(saved.height) or device.Height or XaiGDevice.Sizes.Folded.Y, 300, 700),
                        foldWidth = math.clamp(tonumber(saved.foldWidth) or device.FoldWidth or XaiGDevice.Sizes.Folded.X, 183, 594),
                        unfoldWidth = math.clamp(tonumber(saved.unfoldWidth) or device.UnfoldWidth or XaiGDevice.Sizes.Unfolded.X, 422, 1368),
                    } }
                    local function setStore(key, v)
                        core:_setStored("XaiG.Settings", key, v)
                    end
                    local handlers = {
                        opacity = function(v)
                            device:SetOpacity(v)
                            setStore("opacity", v)
                        end,
                        height = function(v)
                            device:SetSizes({ height = v })
                            setStore("height", v)
                        end,
                        foldWidth = function(v)
                            device:SetSizes({ foldWidth = v })
                            setStore("foldWidth", v)
                        end,
                        unfoldWidth = function(v)
                            device:SetSizes({ unfoldWidth = v })
                            setStore("unfoldWidth", v)
                        end,
                    }
                    local function bindSlider(control, onValue)
                        local rail = control.rail
                        if not rail then return end
                        local dragging = false
                        local function setFromX(x)
                            if device.Destroyed then return end
                            local p, s = rail.AbsolutePosition, rail.AbsoluteSize
                            local f = math.clamp((x - p.X) / math.max(s.X, 1), 0, 1)
                            local raw = control.min + (control.max - control.min) * f
                            local v = math.floor(raw / control.step + 0.5) * control.step
                            onValue(v)
                        end
                        rail.InputBegan:Connect(function(input)
                            if input.UserInputType == Enum.UserInputType.MouseButton1
                                or input.UserInputType == Enum.UserInputType.Touch then
                                dragging = true
                                device._inputCapture = true
                                setFromX(input.Position.X)
                            end
                        end)
                        UserInputService.InputChanged:Connect(function(input)
                            if not dragging or device.Destroyed then return end
                            if input.UserInputType == Enum.UserInputType.MouseMovement
                                or input.UserInputType == Enum.UserInputType.Touch then
                                setFromX(input.Position.X)
                            end
                        end)
                        UserInputService.InputEnded:Connect(function(input)
                            if input.UserInputType == Enum.UserInputType.MouseButton1
                                or input.UserInputType == Enum.UserInputType.Touch then
                                if dragging then
                                    dragging = false
                                    device._inputCapture = false
                                end
                            end
                        end)
                    end
                    for _, c in ipairs(controls) do
                        local entry = c.entry
                        if entry and entry.kind == "slider" and handlers[entry.key] then
                            bindSlider(c, function(v)
                                if device.Destroyed then return end
                                ctx.state[entry.key] = v
                                handlers[entry.key](v)
                                Render.syncOne(entry, c, ctx)
                            end)
                        elseif entry and entry.kind == "button" and entry.key == "factoryReset" then
                            c.widget.MouseButton1Click:Connect(function()
                                if core._saveTask then
                                    task.cancel(core._saveTask)
                                    core._saveTask = nil
                                end
                                core._saveScheduled = false
                                if core.Store then
                                    core.Store:Wipe()
                                end
                                core._skipSave = true
                                window:Destroy()
                            end)
                        end
                        if entry then Render.syncOne(entry, c, ctx) end
                    end
                end,
            }
        end)
    end
    device.onClose = function() window:Destroy() end
    if device.PlayerGui then
        local conn
        conn = device.PlayerGui.ChildRemoved:Connect(function(child)
            if child == device.Gui and not window.Destroyed then
                if conn then conn:Disconnect() end
                window:Destroy()
            end
        end)
    end
    task.defer(function()
        local okBoot, bootErr = pcall(function()
            if window.Destroyed or device.Destroyed or core.Destroyed then return end
            local function setBootStatus(s) window._bootStatus = s end
            setBootStatus("waiting for game...")
            local ok, err = core:WaitReady(setBootStatus)
            if not ok then
                setBootStatus("boot failed - " .. short(err, 60))
                window._gateStatus = "SKIP (boot failed)"
                return
            end
            if window.Destroyed then return end
            core:Register({
                name = "XaiG.Runtime",
                internal = true,
                app = false,
                checker = function() return true end,
                init = function(ctx) ctx.state = {}; ctx.render = {} end,
                unload = function() end,
            })
            local rt = core.Features["XaiG.Runtime"]
            if rt then core:Load("XaiG.Runtime") end
            setBootStatus("checking gate...")
            local passed = core:RunGate()
            if window.Destroyed then return end
            if passed then
                window._gateStatus = "PASS"
                core:LoadAll()
                core.Booted = true
                setBootStatus("ready")
            else
                local parts = {}
                for _, f in ipairs(core.Gate.failed) do
                    table.insert(parts, f.name .. ": " .. f.reason)
                end
                window._gateStatus = "FAIL - " .. table.concat(parts, "; ")
                setBootStatus("unsupported")
                if core.GateConfig.mode == "close" then
                    task.delay(3, function()
                        if not window.Destroyed and not device.Destroyed then
                            window:Destroy()
                        end
                    end)
                end
            end
        end)
        if not okBoot then
            warn("[XaiG] boot error:", bootErr)
            window._bootStatus = "boot error - " .. short(bootErr, 60)
        end
    end)
    return window
end
return XaiG