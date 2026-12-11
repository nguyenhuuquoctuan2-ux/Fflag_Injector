-- ============================================
-- FFlag Injector v11 — by @realz29001
-- Complete rewrite
-- ============================================

local S = {
    Players = game:GetService("Players"),
    Run = game:GetService("RunService"),
    UIS = game:GetService("UserInputService"),
    Tween = game:GetService("TweenService"),
    Stats = game:GetService("Stats"),
    CoreGui = game:GetService("CoreGui"),
    Http = game:GetService("HttpService"),
    Lighting = game:GetService("Lighting"),
}

local LP = S.Players.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")

local UI_ROOT = PG
pcall(function()
    if gethui then UI_ROOT = gethui()
    elseif cloneref then UI_ROOT = cloneref(S.CoreGui) end
end)

local HAS_SET = pcall(function() return setfflag ~= nil end) and setfflag ~= nil
local HAS_GET = pcall(function() return getfflag ~= nil end) and getfflag ~= nil
local HAS_WRITE = pcall(function() return writefile ~= nil end) and writefile ~= nil
local HAS_READ = pcall(function() return readfile ~= nil end) and readfile ~= nil
local HAS_ISFILE = pcall(function() return isfile ~= nil end) and isfile ~= nil

local VW = workspace.CurrentCamera.ViewportSize
local SC = math.clamp(VW.Y / 900, 0.7, 1.1)

print("╔════════════════════════════════════╗")
print("║  FFlag Injector v11 by @realz29001 ║")
print("╚════════════════════════════════════╝")
print("setfflag:", HAS_SET, "| getfflag:", HAS_GET, "| writefile:", HAS_WRITE)

-- ============================================
-- CLASS SYSTEM
-- ============================================
local function new(class, props)
    local obj = setmetatable({}, { __index = class })
    for k, v in pairs(props or {}) do obj[k] = v end
    if obj.init then obj:init() end
    return obj
end

-- ============================================
-- FFLAG DATABASE (whitelist known-working)
-- ============================================
local KNOWN_FLAGS = {
    { key = "FFlagDebugSkyGray", desc = "Bầu trời xám", cat = "Visual" },
    { key = "FIntFRMMaxGrassDistance", desc = "Tắt cỏ (max)", cat = "Visual" },
    { key = "FIntFRMMinGrassDistance", desc = "Tắt cỏ (min)", cat = "Visual" },
    { key = "DFIntCSGLevelOfDetailSwitchingDistance", desc = "LOD CSG", cat = "LOD" },
    { key = "DFIntCSGLevelOfDetailSwitchingDistanceL12", desc = "LOD CSG L12", cat = "LOD" },
    { key = "DFIntCSGLevelOfDetailSwitchingDistanceL23", desc = "LOD CSG L23", cat = "LOD" },
    { key = "DFIntCSGLevelOfDetailSwitchingDistanceL34", desc = "LOD CSG L34", cat = "LOD" },
    { key = "FIntDebugForceMSAASamples", desc = "MSAA samples", cat = "Visual" },
    { key = "DFIntDebugFRMQualityLevelOverride", desc = "Ghi đè quality", cat = "Quality" },
    { key = "DFIntTaskSchedulerTargetFps", desc = "Target FPS", cat = "Performance" },
    { key = "FIntRenderShadowIntensity", desc = "Shadow intensity", cat = "Visual" },
    { key = "DFIntTextureQualityOverride", desc = "Texture quality", cat = "Visual" },
    { key = "DisablePostFx", desc = "Tắt PostFX", cat = "Visual" },
    { key = "FFlagDisablePostFx", desc = "Tắt PostFX (flag)", cat = "Visual" },
    { key = "DFFlagDebugPauseVoxelizer", desc = "Tắt voxel light", cat = "Performance" },
}

local PRESETS = {
    Performance = {
        "FFlagDebugSkyGray=True",
        "FIntFRMMaxGrassDistance=0",
        "FIntFRMMinGrassDistance=0",
        "DFIntCSGLevelOfDetailSwitchingDistance=0",
        "DFIntCSGLevelOfDetailSwitchingDistanceL12=0",
        "DFIntCSGLevelOfDetailSwitchingDistanceL23=0",
        "DFIntCSGLevelOfDetailSwitchingDistanceL34=0",
        "DFFlagDebugPauseVoxelizer=True",
        "FIntDebugForceMSAASamples=1",
        "DFIntDebugFRMQualityLevelOverride=1",
    },
    Visual = {
        "FFlagDebugSkyGray=True",
        "FIntRenderShadowIntensity=0",
        "DFIntTextureQualityOverride=1",
    },
    Revert = {
        "FFlagDebugSkyGray=False",
        "FIntFRMMaxGrassDistance=500",
        "FIntFRMMinGrassDistance=100",
        "DFIntCSGLevelOfDetailSwitchingDistance=100",
        "DFIntCSGLevelOfDetailSwitchingDistanceL12=100",
        "DFIntCSGLevelOfDetailSwitchingDistanceL23=200",
        "DFIntCSGLevelOfDetailSwitchingDistanceL34=300",
        "DFFlagDebugPauseVoxelizer=False",
        "FIntDebugForceMSAASamples=4",
    },
}

-- ============================================
-- PARSER
-- ============================================
local PREFIXES = {"FFlag", "FInt", "DFFlag", "DFInt", "FString", "DFString", "FLog"}

local function validKey(k)
    if type(k) ~= "string" or #k < 5 then return false end
    for _, p in ipairs(PREFIXES) do
        if k:sub(1, #p) == p and #k > #p then return true end
    end
    return false
end

local function normVal(v)
    if type(v) == "boolean" then return v and "True" or "False" end
    if type(v) == "number" then
        return v == math.floor(v) and tostring(math.floor(v)) or tostring(v)
    end
    return tostring(v)
end

local function parse(text)
    if not text or text == "" then return nil, "Trống" end
    local t = text:gsub("^%s+", ""):gsub("%s+$", "")

    if t:sub(1, 1) == "{" then
        local ok, d = pcall(S.Http.JSONDecode, S.Http, t)
        if not ok or type(d) ~= "table" then return nil, "JSON lỗi" end
        local out = {}
        for k, v in pairs(d) do
            if validKey(tostring(k)) then out[tostring(k)] = normVal(v) end
        end
        return next(out) and out or nil, next(out) and nil or "Không có flag hợp lệ"
    end

    local out = {}
    local bad = {}
    local n = 0
    for line in text:gmatch("[^\r\n]+") do
        n = n + 1
        local s = line:gsub("^%s+", ""):gsub("%s+$", ""):gsub(",%s*$", "")
        if s ~= "" and not s:match("^%-%-") and not s:match("^//") and not s:match("^#") then
            local k, v = s:match('^"?([^":=]+)"?%s*[:=]%s*"?(.-)"?$')
            if k and v and k ~= "" and v ~= "" then
                k = k:gsub("^%s+", ""):gsub("%s+$", ""):gsub('"', "")
                v = v:gsub("^%s+", ""):gsub("%s+$", ""):gsub('"', "")
                if validKey(k) then out[k] = v else bad[#bad + 1] = n end
            elseif s ~= "" then
                bad[#bad + 1] = n
            end
        end
    end
    if #bad > 0 then return nil, "Dòng lỗi: " .. table.concat(bad, ", ", 1, math.min(#bad, 5)) end
    return next(out) and out or nil, next(out) and nil or "Không có flag hợp lệ"
end

-- ============================================
-- FLAG ENGINE
-- ============================================
local Engine = {
    history = {},
}

function Engine:apply(flags)
    if not HAS_SET then return { ok = 0, inactive = 0, unknown = 0, error = "no setfflag" } end

    local keys = {}
    for k, v in pairs(flags) do
        keys[#keys + 1] = k
        local ok = pcall(setfflag, k, tostring(v))
        if not ok then print("[v11] setfflag FAIL:", k) end
    end
    task.wait(0.3)

    local result = { ok = 0, inactive = 0, unknown = 0, failed = {} }

    if not HAS_GET then
        result.ok = #keys
        result.unknown = #keys
        self:logHistory(flags, "applied-unverified")
        return result
    end

    for _, k in ipairs(keys) do
        local expected = tostring(flags[k]):lower()
        local r, actual = pcall(getfflag, k)
        if not r or actual == nil then
            result.unknown = result.unknown + 1
        else
            local a = tostring(actual):lower()
            local na, ne = tonumber(a), tonumber(expected)
            local match = (na and ne and math.abs(na - ne) < 0.0001) or (a == expected)
            if match then
                result.ok = result.ok + 1
            else
                result.inactive = result.inactive + 1
                result.failed[#result.failed + 1] = { k = k, expected = expected, actual = a }
                print("[v11] INACTIVE:", k, "set=", expected, "got=", a)
            end
        end
    end
    self:logHistory(flags, string.format("ok=%d/inactive=%d/unknown=%d", result.ok, result.inactive, result.unknown))
    return result
end

function Engine:logHistory(flags, status)
    local count = 0
    for _ in pairs(flags) do count = count + 1 end
    table.insert(self.history, 1, {
        time = os.date("%H:%M:%S"),
        count = count,
        status = status,
    })
    while #self.history > 20 do table.remove(self.history) end
end

function Engine:getHistory() return self.history end

-- ============================================
-- UI BUILDER
-- ============================================
local function mkCorner(p, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = p
    return c
end

local function mkStroke(p, c, t)
    local s = Instance.new("UIStroke")
    s.Thickness = 1
    s.Color = c or Color3.fromRGB(255, 255, 255)
    s.Transparency = t or 0.75
    s.Parent = p
    return s
end

local function mkDraggable(frame, handle)
    local drag, sPos, sFrame
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true
            sPos = S.UIS:GetMouseLocation()
            sFrame = frame.Position
        end
    end)
    S.UIS.InputChanged:Connect(function(i)
        if not drag then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local cur = S.UIS:GetMouseLocation()
        local d = cur - sPos
        frame.Position = UDim2.new(sFrame.X.Scale, sFrame.X.Offset + d.X, sFrame.Y.Scale, sFrame.Y.Offset + d.Y)
    end)
    S.UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)
end

-- ============================================
-- TOAST SYSTEM
-- ============================================
local Toast = { count = 0, stack = {} }

function Toast:show(parent, text, color, duration)
    duration = duration or 3
    self.count = self.count + 1
    local id = self.count

    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(0, 300, 0, 44)
    wrap.Position = UDim2.new(0.5, -150, 1, 20 + (id % 3) * 50)
    wrap.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    wrap.BorderSizePixel = 0
    wrap.ZIndex = 300 + id
    wrap.Parent = parent
    mkCorner(wrap, 8)

    local acc = Instance.new("Frame")
    acc.Size = UDim2.new(0, 3, 1, -12)
    acc.Position = UDim2.new(0, 6, 0, 6)
    acc.BackgroundColor3 = color
    acc.BorderSizePixel = 0
    acc.ZIndex = 301 + id
    acc.Parent = wrap
    mkCorner(acc, 2)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -24, 1, 0)
    lbl.Position = UDim2.new(0, 16, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 11
    lbl.TextColor3 = color
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.Active = false
    lbl.ZIndex = 301 + id
    lbl.Parent = wrap

    S.Tween:Create(wrap, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0.5, -150, 1, -60 - #self.stack * 52)
    }):Play()
    table.insert(self.stack, wrap)

    task.delay(duration, function()
        local idx = table.find(self.stack, wrap)
        if idx then table.remove(self.stack, idx) end
        local tw = S.Tween:Create(wrap, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.new(0.5, -150, 1, 20)
        })
        tw:Play()
        tw.Completed:Connect(function() wrap:Destroy() end)
    end)
end

-- ============================================
-- BUILD MAIN GUI
-- ============================================
local function build()
    local sg = Instance.new("ScreenGui")
    sg.Name = "FFlagV11_" .. tostring(math.random(100000, 999999))
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 999999
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = UI_ROOT

    -- Window
    local win = Instance.new("Frame")
    win.Size = UDim2.new(0, 520, 0, 560)
    win.Position = UDim2.new(0.5, -260, 0.5, -280)
    win.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
    win.BackgroundTransparency = 0.03
    win.BorderSizePixel = 0
    win.Active = true
    win.Parent = sg
    mkCorner(win, 12)
    mkStroke(win, Color3.fromRGB(255, 255, 255), 0.85)

    local winScale = Instance.new("UIScale")
    winScale.Scale = 0.85 * SC
    winScale.Parent = win
    S.Tween:Create(winScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = SC }):Play()

    -- Title bar
    local titlebar = Instance.new("Frame")
    titlebar.Size = UDim2.new(1, 0, 0, 44)
    titlebar.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    titlebar.BorderSizePixel = 0
    titlebar.Active = true
    titlebar.ZIndex = 10
    titlebar.Parent = win
    mkCorner(titlebar, 12)

    local titleFix = Instance.new("Frame")
    titleFix.Size = UDim2.new(1, 0, 0, 12)
    titleFix.Position = UDim2.new(0, 0, 1, -12)
    titleFix.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    titleFix.BorderSizePixel = 0
    titleFix.ZIndex = 10
    titleFix.Parent = titlebar

    -- Logo circle
    local logo = Instance.new("Frame")
    logo.Size = UDim2.new(0, 28, 0, 28)
    logo.Position = UDim2.new(0, 12, 0.5, -14)
    logo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    logo.BorderSizePixel = 0
    logo.Active = false
    logo.ZIndex = 11
    logo.Parent = titlebar
    mkCorner(logo, 999)
    local logoTxt = Instance.new("TextLabel")
    logoTxt.Size = UDim2.new(1, 0, 1, 0)
    logoTxt.BackgroundTransparency = 1
    logoTxt.Text = "⚡"
    logoTxt.Font = Enum.Font.GothamBold
    logoTxt.TextSize = 14
    logoTxt.TextColor3 = Color3.fromRGB(0, 0, 0)
    logoTxt.Active = false
    logoTxt.ZIndex = 12
    logoTxt.Parent = logo

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(0, 200, 0, 20)
    titleLbl.Position = UDim2.new(0, 48, 0, 6)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = "FFlag Injector"
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 14
    titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Active = false
    titleLbl.ZIndex = 11
    titleLbl.Parent = titlebar

    -- Beta badge
    local beta = Instance.new("Frame")
    beta.Size = UDim2.new(0, 40, 0, 16)
    beta.Position = UDim2.new(0, 165, 0.5, -12)
    beta.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    beta.BorderSizePixel = 0
    beta.Active = false
    beta.ZIndex = 11
    beta.Parent = titlebar
    mkCorner(beta, 999)
    local betaTxt = Instance.new("TextLabel")
    betaTxt.Size = UDim2.new(1, 0, 1, 0)
    betaTxt.BackgroundTransparency = 1
    betaTxt.Text = "v11"
    betaTxt.Font = Enum.Font.GothamBold
    betaTxt.TextSize = 9
    betaTxt.TextColor3 = Color3.fromRGB(0, 0, 0)
    betaTxt.Active = false
    betaTxt.ZIndex = 12
    betaTxt.Parent = beta

    local creditLbl = Instance.new("TextLabel")
    creditLbl.Size = UDim2.new(0, 200, 0, 12)
    creditLbl.Position = UDim2.new(0, 48, 0, 24)
    creditLbl.BackgroundTransparency = 1
    creditLbl.Text = "by @realz29001"
    creditLbl.Font = Enum.Font.Gotham
    creditLbl.TextSize = 10
    creditLbl.TextColor3 = Color3.fromRGB(140, 140, 150)
    creditLbl.TextXAlignment = Enum.TextXAlignment.Left
    creditLbl.Active = false
    creditLbl.ZIndex = 11
    creditLbl.Parent = titlebar

    -- Window buttons
    local function winBtn(glyph, x, color, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 28, 0, 28)
        b.Position = UDim2.new(1, x, 0.5, -14)
        b.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
        b.BorderSizePixel = 0
        b.Text = ""
        b.AutoButtonColor = false
        b.ZIndex = 100
        b.Parent = titlebar
        mkCorner(b, 7)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 1, 0)
        l.BackgroundTransparency = 1
        l.Text = glyph
        l.Font = Enum.Font.GothamBold
        l.TextSize = 14
        l.TextColor3 = color
        l.Active = false
        l.ZIndex = 101
        l.Parent = b
        b.MouseButton1Click:Connect(cb)
        return b
    end

    local minBtn = winBtn("–", -70, Color3.fromRGB(220, 220, 220), function() end)
    local closeBtn = winBtn("✕", -36, Color3.fromRGB(255, 255, 255), function() sg:Destroy() end)

    mkDraggable(win, titlebar)

    -- Tabs
    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, -24, 0, 36)
    tabBar.Position = UDim2.new(0, 12, 0, 56)
    tabBar.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    tabBar.BorderSizePixel = 0
    tabBar.ZIndex = 20
    tabBar.Parent = win
    mkCorner(tabBar, 8)

    local tabs = {
        { name = "INJECTOR", id = "inject" },
        { name = "PRESETS", id = "presets" },
        { name = "LIBRARY", id = "library" },
        { name = "HISTORY", id = "history" },
    }

    local tabButtons = {}
    local tabPages = {}
    local currentTab = "inject"

    for i, t in ipairs(tabs) do
        local w = 1 / #tabs
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(w, -4, 1, -6)
        b.Position = UDim2.new((i - 1) * w, 2, 0, 3)
        b.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
        b.BackgroundTransparency = 1
        b.BorderSizePixel = 0
        b.Text = ""
        b.AutoButtonColor = false
        b.ZIndex = 21
        b.Parent = tabBar
        mkCorner(b, 6)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 1, 0)
        l.BackgroundTransparency = 1
        l.Text = t.name
        l.Font = Enum.Font.GothamBold
        l.TextSize = 10
        l.TextColor3 = Color3.fromRGB(140, 140, 150)
        l.Active = false
        l.ZIndex = 22
        l.Parent = b
        tabButtons[t.id] = { btn = b, lbl = l }
    end

    -- Content area
    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -24, 1, -160)
    content.Position = UDim2.new(0, 12, 0, 100)
    content.BackgroundTransparency = 1
    content.ZIndex = 5
    content.Parent = win

    -- Page: INJECTOR
    local injectPage = Instance.new("Frame")
    injectPage.Size = UDim2.new(1, 0, 1, 0)
    injectPage.BackgroundTransparency = 1
    injectPage.Visible = false
    injectPage.ZIndex = 6
    injectPage.Parent = content
    tabPages.inject = injectPage

    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, 0, 0, 18)
    header.BackgroundTransparency = 1
    header.Text = "FFLAGS INPUT"
    header.Font = Enum.Font.GothamBold
    header.TextSize = 10
    header.TextColor3 = Color3.fromRGB(255, 255, 255)
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.Active = false
    header.ZIndex = 7
    header.Parent = injectPage

    local counter = Instance.new("TextLabel")
    counter.Size = UDim2.new(0, 100, 0, 14)
    counter.Position = UDim2.new(1, -100, 0, 2)
    counter.BackgroundTransparency = 1
    counter.Text = "0 lines"
    counter.Font = Enum.Font.Gotham
    counter.TextSize = 9
    counter.TextColor3 = Color3.fromRGB(140, 140, 150)
    counter.TextXAlignment = Enum.TextXAlignment.Right
    counter.Active = false
    counter.ZIndex = 7
    counter.Parent = injectPage

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -70)
    scroll.Position = UDim2.new(0, 0, 0, 22)
    scroll.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.ZIndex = 7
    scroll.Parent = injectPage
    mkCorner(scroll, 6)
    mkStroke(scroll, Color3.fromRGB(255, 255, 255), 0.9)

    local input = Instance.new("TextBox")
    input.Size = UDim2.new(1, -16, 1, -12)
    input.Position = UDim2.new(0, 8, 0, 6)
    input.BackgroundTransparency = 1
    input.Text = ""
    input.PlaceholderText = "FFlagDebugSkyGray = True\nFIntFRMMaxGrassDistance = 0\n..."
    input.PlaceholderColor3 = Color3.fromRGB(60, 60, 70)
    input.Font = Enum.Font.Code
    input.TextSize = 12
    input.TextColor3 = Color3.fromRGB(220, 220, 230)
    input.TextXAlignment = Enum.TextXAlignment.Left
    input.TextYAlignment = Enum.TextYAlignment.Top
    input.TextWrapped = true
    input.MultiLine = true
    input.ClearTextOnFocus = false
    input.ZIndex = 8
    input.Parent = scroll

    input:GetPropertyChangedSignal("Text"):Connect(function()
        local lines = 1
        for _ in input.Text:gmatch("\n") do lines = lines + 1 end
        counter.Text = lines .. " line" .. (lines ~= 1 and "s" or "")
        scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(scroll.AbsoluteSize.Y, lines * 16 + 20))
    end)

    local actionRow = Instance.new("Frame")
    actionRow.Size = UDim2.new(1, 0, 0, 36)
    actionRow.Position = UDim2.new(0, 0, 1, -42)
    actionRow.BackgroundTransparency = 1
    actionRow.ZIndex = 7
    actionRow.Parent = injectPage

    local function btn(text, x, w, bg, fg)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(w, -4, 1, 0)
        b.Position = UDim2.new(x, 2, 0, 0)
        b.BackgroundColor3 = bg
        b.BorderSizePixel = 0
        b.Text = ""
        b.AutoButtonColor = false
        b.ZIndex = 8
        b.Parent = actionRow
        mkCorner(b, 6)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 1, 0)
        l.BackgroundTransparency = 1
        l.Text = text
        l.Font = Enum.Font.GothamBold
        l.TextSize = 11
        l.TextColor3 = fg
        l.Active = false
        l.ZIndex = 9
        l.Parent = b
        return b
    end

    local clearBtn = btn("CLEAR", 0, 0.25, Color3.fromRGB(28, 28, 32), Color3.fromRGB(200, 200, 210))
    local saveBtn = btn("SAVE PROFILE", 0.25, 0.4, Color3.fromRGB(40, 40, 48), Color3.fromRGB(200, 200, 210))
    local applyBtn = btn("APPLY", 0.65, 0.35, Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 0, 0))

    -- Page: PRESETS
    local presetsPage = Instance.new("Frame")
    presetsPage.Size = UDim2.new(1, 0, 1, 0)
    presetsPage.BackgroundTransparency = 1
    presetsPage.Visible = false
    presetsPage.ZIndex = 6
    presetsPage.Parent = content
    tabPages.presets = presetsPage

    local presetsScroll = Instance.new("ScrollingFrame")
    presetsScroll.Size = UDim2.new(1, 0, 1, 0)
    presetsScroll.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
    presetsScroll.BorderSizePixel = 0
    presetsScroll.ScrollBarThickness = 4
    presetsScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
    presetsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    presetsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    presetsScroll.ZIndex = 7
    presetsScroll.Parent = presetsPage
    mkCorner(presetsScroll, 6)

    local presetsList = Instance.new("UIListLayout")
    presetsList.Padding = UDim.new(0, 6)
    presetsList.SortOrder = Enum.SortOrder.LayoutOrder
    presetsList.Parent = presetsScroll

    local presetsPad = Instance.new("UIPadding")
    presetsPad.PaddingTop = UDim.new(0, 8)
    presetsPad.PaddingBottom = UDim.new(0, 8)
    presetsPad.PaddingLeft = UDim.new(0, 8)
    presetsPad.PaddingRight = UDim.new(0, 8)
    presetsPad.Parent = presetsScroll

    for name, flags in pairs(PRESETS) do
        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, -4, 0, 52)
        card.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
        card.BorderSizePixel = 0
        card.ZIndex = 8
        card.Parent = presetsScroll
        mkCorner(card, 6)

        local cardTitle = Instance.new("TextLabel")
        cardTitle.Size = UDim2.new(1, -100, 0, 20)
        cardTitle.Position = UDim2.new(0, 12, 0, 6)
        cardTitle.BackgroundTransparency = 1
        cardTitle.Text = name
        cardTitle.Font = Enum.Font.GothamBold
        cardTitle.TextSize = 12
        cardTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
        cardTitle.TextXAlignment = Enum.TextXAlignment.Left
        cardTitle.Active = false
        cardTitle.ZIndex = 9
        cardTitle.Parent = card

        local cardDesc = Instance.new("TextLabel")
        cardDesc.Size = UDim2.new(1, -100, 0, 14)
        cardDesc.Position = UDim2.new(0, 12, 0, 26)
        cardDesc.BackgroundTransparency = 1
        cardDesc.Text = #flags .. " flags"
        cardDesc.Font = Enum.Font.Gotham
        cardDesc.TextSize = 10
        cardDesc.TextColor3 = Color3.fromRGB(140, 140, 150)
        cardDesc.TextXAlignment = Enum.TextXAlignment.Left
        cardDesc.Active = false
        cardDesc.ZIndex = 9
        cardDesc.Parent = card

        local loadBtn = Instance.new("TextButton")
        loadBtn.Size = UDim2.new(0, 76, 0, 28)
        loadBtn.Position = UDim2.new(1, -88, 0.5, -14)
        loadBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        loadBtn.BorderSizePixel = 0
        loadBtn.Text = ""
        loadBtn.AutoButtonColor = false
        loadBtn.ZIndex = 9
        loadBtn.Parent = card
        mkCorner(loadBtn, 5)
        local loadLbl = Instance.new("TextLabel")
        loadLbl.Size = UDim2.new(1, 0, 1, 0)
        loadLbl.BackgroundTransparency = 1
        loadLbl.Text = "APPLY"
        loadLbl.Font = Enum.Font.GothamBold
        loadLbl.TextSize = 10
        loadLbl.TextColor3 = Color3.fromRGB(0, 0, 0)
        loadLbl.Active = false
        loadLbl.ZIndex = 10
        loadLbl.Parent = loadBtn

        loadBtn.MouseButton1Click:Connect(function()
            input.Text = table.concat(flags, "\n")
            currentTab = "inject"
            for id, data in pairs(tabButtons) do
                data.btn.BackgroundTransparency = (id == "inject") and 0 or 1
                data.lbl.TextColor3 = (id == "inject") and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(140, 140, 150)
            end
            for id, page in pairs(tabPages) do page.Visible = (id == "inject") end
            Toast:show(win, "Preset '" .. name .. "' loaded", Color3.fromRGB(120, 220, 140))
        end)
    end

    -- Page: LIBRARY (known flags)
    local libraryPage = Instance.new("Frame")
    libraryPage.Size = UDim2.new(1, 0, 1, 0)
    libraryPage.BackgroundTransparency = 1
    libraryPage.Visible = false
    libraryPage.ZIndex = 6
    libraryPage.Parent = content
    tabPages.library = libraryPage

    local searchBox = Instance.new("TextBox")
    searchBox.Size = UDim2.new(1, 0, 0, 28)
    searchBox.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
    searchBox.BorderSizePixel = 0
    searchBox.PlaceholderText = "Search flags..."
    searchBox.PlaceholderColor3 = Color3.fromRGB(80, 80, 90)
    searchBox.Font = Enum.Font.Gotham
    searchBox.TextSize = 11
    searchBox.TextColor3 = Color3.fromRGB(220, 220, 230)
    searchBox.Text = ""
    searchBox.ClearTextOnFocus = false
    searchBox.ZIndex = 7
    searchBox.Parent = libraryPage
    mkCorner(searchBox, 6)

    local libScroll = Instance.new("ScrollingFrame")
    libScroll.Size = UDim2.new(1, 0, 1, -36)
    libScroll.Position = UDim2.new(0, 0, 0, 34)
    libScroll.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
    libScroll.BorderSizePixel = 0
    libScroll.ScrollBarThickness = 4
    libScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
    libScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    libScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    libScroll.ZIndex = 7
    libScroll.Parent = libraryPage
    mkCorner(libScroll, 6)

    local libList = Instance.new("UIListLayout")
    libList.Padding = UDim.new(0, 4)
    libList.SortOrder = Enum.SortOrder.LayoutOrder
    libList.Parent = libScroll

    local libPad = Instance.new("UIPadding")
    libPad.PaddingTop = UDim.new(0, 6)
    libPad.PaddingBottom = UDim.new(0, 6)
    libPad.PaddingLeft = UDim.new(0, 6)
    libPad.PaddingRight = UDim.new(0, 6)
    libPad.Parent = libScroll

    local libItems = {}
    for i, f in ipairs(KNOWN_FLAGS) do
        local item = Instance.new("Frame")
        item.Size = UDim2.new(1, -2, 0, 44)
        item.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
        item.BorderSizePixel = 0
        item.LayoutOrder = i
        item.ZIndex = 8
        item.Parent = libScroll
        mkCorner(item, 5)

        local keyLbl = Instance.new("TextLabel")
        keyLbl.Size = UDim2.new(1, -70, 0, 16)
        keyLbl.Position = UDim2.new(0, 10, 0, 6)
        keyLbl.BackgroundTransparency = 1
        keyLbl.Text = f.key
        keyLbl.Font = Enum.Font.Code
        keyLbl.TextSize = 10
        keyLbl.TextColor3 = Color3.fromRGB(200, 200, 210)
        keyLbl.TextXAlignment = Enum.TextXAlignment.Left
        keyLbl.Active = false
        keyLbl.ZIndex = 9
        keyLbl.Parent = item

        local descLbl = Instance.new("TextLabel")
        descLbl.Size = UDim2.new(1, -70, 0, 12)
        descLbl.Position = UDim2.new(0, 10, 0, 22)
        descLbl.BackgroundTransparency = 1
        descLbl.Text = f.desc .. " · " .. f.cat
        descLbl.Font = Enum.Font.Gotham
        descLbl.TextSize = 9
        descLbl.TextColor3 = Color3.fromRGB(130, 130, 140)
        descLbl.TextXAlignment = Enum.TextXAlignment.Left
        descLbl.Active = false
        descLbl.ZIndex = 9
        descLbl.Parent = item

        local addBtn = Instance.new("TextButton")
        addBtn.Size = UDim2.new(0, 50, 0, 26)
        addBtn.Position = UDim2.new(1, -58, 0.5, -13)
        addBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 58)
        addBtn.BorderSizePixel = 0
        addBtn.Text = ""
        addBtn.AutoButtonColor = false
        addBtn.ZIndex = 9
        addBtn.Parent = item
        mkCorner(addBtn, 5)
        local addLbl = Instance.new("TextLabel")
        addLbl.Size = UDim2.new(1, 0, 1, 0)
        addLbl.BackgroundTransparency = 1
        addLbl.Text = "+ ADD"
        addLbl.Font = Enum.Font.GothamBold
        addLbl.TextSize = 9
        addLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        addLbl.Active = false
        addLbl.ZIndex = 10
        addLbl.Parent = addBtn

        addBtn.MouseButton1Click:Connect(function()
            local cur = input.Text
            if cur ~= "" and not cur:match("\n$") then cur = cur .. "\n" end
            input.Text = cur .. f.key .. " = "
            Toast:show(win, "Added: " .. f.key, Color3.fromRGB(120, 220, 140))
        end)

        libItems[#libItems + 1] = { frame = item, key = f.key:lower(), desc = f.desc:lower() }
    end

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local q = searchBox.Text:lower()
        for _, it in ipairs(libItems) do
            it.frame.Visible = q == "" or it.key:find(q, 1, true) or it.desc:find(q, 1, true)
        end
    end)

    -- Page: HISTORY
    local historyPage = Instance.new("Frame")
    historyPage.Size = UDim2.new(1, 0, 1, 0)
    historyPage.BackgroundTransparency = 1
    historyPage.Visible = false
    historyPage.ZIndex = 6
    historyPage.Parent = content
    tabPages.history = historyPage

    local histScroll = Instance.new("ScrollingFrame")
    histScroll.Size = UDim2.new(1, 0, 1, 0)
    histScroll.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
    histScroll.BorderSizePixel = 0
    histScroll.ScrollBarThickness = 4
    histScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
    histScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    histScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    histScroll.ZIndex = 7
    histScroll.Parent = historyPage
    mkCorner(histScroll, 6)

    local histList = Instance.new("UIListLayout")
    histList.Padding = UDim.new(0, 4)
    histList.SortOrder = Enum.SortOrder.LayoutOrder
    histList.Parent = histScroll

    local histPad = Instance.new("UIPadding")
    histPad.PaddingTop = UDim.new(0, 6)
    histPad.PaddingBottom = UDim.new(0, 6)
    histPad.PaddingLeft = UDim.new(0, 6)
    histPad.PaddingRight = UDim.new(0, 6)
    histPad.Parent = histScroll

    local function renderHistory()
        for _, c in ipairs(histScroll:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local h = Engine:getHistory()
        if #h == 0 then
            local empty = Instance.new("TextLabel")
            empty.Size = UDim2.new(1, 0, 0, 40)
            empty.BackgroundTransparency = 1
            empty.Text = "Chưa có lịch sử apply"
            empty.Font = Enum.Font.Gotham
            empty.TextSize = 11
            empty.TextColor3 = Color3.fromRGB(100, 100, 110)
            empty.LayoutOrder = 1
            empty.ZIndex = 8
            empty.Parent = histScroll
            return
        end
        for i, entry in ipairs(h) do
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -2, 0, 44)
            row.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
            row.BorderSizePixel = 0
            row.LayoutOrder = i
            row.ZIndex = 8
            row.Parent = histScroll
            mkCorner(row, 5)

            local timeLbl = Instance.new("TextLabel")
            timeLbl.Size = UDim2.new(0, 60, 0, 16)
            timeLbl.Position = UDim2.new(0, 10, 0, 6)
            timeLbl.BackgroundTransparency = 1
            timeLbl.Text = entry.time
            timeLbl.Font = Enum.Font.Code
            timeLbl.TextSize = 10
            timeLbl.TextColor3 = Color3.fromRGB(200, 200, 210)
            timeLbl.TextXAlignment = Enum.TextXAlignment.Left
            timeLbl.Active = false
            timeLbl.ZIndex = 9
            timeLbl.Parent = row

            local countLbl = Instance.new("TextLabel")
            countLbl.Size = UDim2.new(0, 80, 0, 16)
            countLbl.Position = UDim2.new(0, 74, 0, 6)
            countLbl.BackgroundTransparency = 1
            countLbl.Text = entry.count .. " flags"
            countLbl.Font = Enum.Font.Gotham
            countLbl.TextSize = 10
            countLbl.TextColor3 = Color3.fromRGB(150, 150, 160)
            countLbl.TextXAlignment = Enum.TextXAlignment.Left
            countLbl.Active = false
            countLbl.ZIndex = 9
            countLbl.Parent = row

            local statusLbl = Instance.new("TextLabel")
            statusLbl.Size = UDim2.new(1, -20, 0, 14)
            statusLbl.Position = UDim2.new(0, 10, 0, 24)
            statusLbl.BackgroundTransparency = 1
            statusLbl.Text = entry.status
            statusLbl.Font = Enum.Font.Gotham
            statusLbl.TextSize = 9
            statusLbl.TextColor3 = Color3.fromRGB(120, 220, 140)
            statusLbl.TextXAlignment = Enum.TextXAlignment.Left
            statusLbl.Active = false
            statusLbl.ZIndex = 9
            statusLbl.Parent = row
        end
    end

    -- Tab switch
    local function setTab(id)
        if currentTab == id then return end
        currentTab = id
        for tid, data in pairs(tabButtons) do
            local active = (tid == id)
            data.btn.BackgroundTransparency = active and 0 or 1
            data.btn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
            data.lbl.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(140, 140, 150)
        end
        for pid, page in pairs(tabPages) do
            page.Visible = (pid == id)
        end
        if id == "history" then renderHistory() end
    end

    for id, data in pairs(tabButtons) do
        data.btn.MouseButton1Click:Connect(function() setTab(id) end)
    end
    setTab("inject")

    -- Actions
    applyBtn.MouseButton1Click:Connect(function()
        if not HAS_SET then
            Toast:show(win, "Executor không có setfflag", Color3.fromRGB(255, 90, 90))
            return
        end
        if input.Text == "" then
            Toast:show(win, "Input rỗng", Color3.fromRGB(255, 90, 90))
            return
        end
        local flags, err = parse(input.Text)
        if not flags then
            Toast:show(win, err, Color3.fromRGB(255, 90, 90))
            return
        end
        local count = 0
        for _ in pairs(flags) do count = count + 1 end
        Toast:show(win, "Applying " .. count .. " flags...", Color3.fromRGB(200, 200, 220))

        local res = Engine:apply(flags)

        if res.inactive and res.inactive > 0 then
            Toast:show(win, "INACTIVE: " .. res.inactive .. "/" .. count, Color3.fromRGB(255, 150, 60))
        elseif res.ok and res.ok > 0 then
            Toast:show(win, "✓ Applied " .. res.ok .. "/" .. count, Color3.fromRGB(120, 220, 140))
        elseif res.unknown and res.unknown > 0 then
            Toast:show(win, "Set " .. res.unknown .. " (no verify)", Color3.fromRGB(255, 210, 80))
        end
    end)

    clearBtn.MouseButton1Click:Connect(function()
        input.Text = ""
        Toast:show(win, "Cleared", Color3.fromRGB(180, 180, 180))
    end)

    saveBtn.MouseButton1Click:Connect(function()
        if not HAS_WRITE then
            Toast:show(win, "Executor không có writefile", Color3.fromRGB(255, 90, 90))
            return
        end
        local ok, err = pcall(writefile, "fflaginjector_profile.txt", input.Text)
        if ok then
            Toast:show(win, "✓ Saved profile", Color3.fromRGB(120, 220, 140))
        else
            Toast:show(win, "Save failed: " .. tostring(err), Color3.fromRGB(255, 90, 90))
        end
    end)

    -- Auto-load saved profile
    if HAS_READ and HAS_ISFILE then
        pcall(function()
            if isfile("fflaginjector_profile.txt") then
                local content = readfile("fflaginjector_profile.txt")
                if content and content ~= "" then
                    input.Text = content
                    task.delay(1, function()
                        Toast:show(win, "Loaded saved profile", Color3.fromRGB(120, 220, 140))
                    end)
                end
            end
        end)
    end

    -- Minimize icon
    local mini = Instance.new("TextButton")
    mini.Size = UDim2.new(0, 48, 0, 48)
    mini.Position = UDim2.new(1, -64, 1, -64)
    mini.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    mini.BackgroundTransparency = 0.1
    mini.BorderSizePixel = 0
    mini.Text = ""
    mini.AutoButtonColor = false
    mini.Visible = false
    mini.Parent = sg
    mkCorner(mini, 24)
    mkStroke(mini, Color3.fromRGB(255, 255, 255), 0.5)

    local miniLbl = Instance.new("TextLabel")
    miniLbl.Size = UDim2.new(1, 0, 1, 0)
    miniLbl.BackgroundTransparency = 1
    miniLbl.Text = "⚡"
    miniLbl.Font = Enum.Font.GothamBold
    miniLbl.TextSize = 22
    miniLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    miniLbl.Active = false
    miniLbl.Parent = mini

    mkDraggable(mini, mini)
    local moved, downAt = false, nil
    mini.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            moved = false; downAt = i.Position
        end
    end)
    S.UIS.InputChanged:Connect(function(i)
        if downAt and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            if (i.Position - downAt).Magnitude > 5 then moved = true end
        end
    end)
    S.UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            downAt = nil
        end
    end)
    mini.MouseButton1Click:Connect(function()
        if not moved then
            win.Visible = true
            mini.Visible = false
            winScale.Scale = 0.9 * SC
            S.Tween:Create(winScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = SC }):Play()
        end
    end)
    minBtn.MouseButton1Click:Connect(function()
        win.Visible = false
        mini.Visible = true
    end)

    -- Counter
    local csg = Instance.new("ScreenGui")
    csg.Name = "FFlagCounterV11_" .. tostring(math.random(100000, 999999))
    csg.ResetOnSpawn = false
    csg.IgnoreGuiInset = true
    csg.DisplayOrder = 999998
    csg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    csg.Parent = UI_ROOT

    local cnt = Instance.new("Frame")
    cnt.Size = UDim2.new(0, 120, 0, 40)
    cnt.Position = UDim2.new(1, -140, 0, 16)
    cnt.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
    cnt.BackgroundTransparency = 0.1
    cnt.BorderSizePixel = 0
    cnt.Active = true
    cnt.Visible = false
    cnt.Parent = csg
    mkCorner(cnt, 10)
    mkStroke(cnt, Color3.fromRGB(255, 255, 255), 0.7)

    local cntScale = Instance.new("UIScale")
    cntScale.Scale = SC
    cntScale.Parent = cnt

    local fpsBox = Instance.new("Frame")
    fpsBox.Size = UDim2.new(0.5, -6, 1, -12)
    fpsBox.Position = UDim2.new(0, 6, 0, 6)
    fpsBox.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    fpsBox.BorderSizePixel = 0
    fpsBox.Active = false
    fpsBox.Parent = cnt
    mkCorner(fpsBox, 6)

    local fpsT = Instance.new("TextLabel")
    fpsT.Size = UDim2.new(1, 0, 0, 10)
    fpsT.Position = UDim2.new(0, 0, 0, 2)
    fpsT.BackgroundTransparency = 1
    fpsT.Text = "FPS"
    fpsT.Font = Enum.Font.GothamBold
    fpsT.TextSize = 8
    fpsT.TextColor3 = Color3.fromRGB(140, 140, 150)
    fpsT.Active = false
    fpsT.Parent = fpsBox

    local fpsV = Instance.new("TextLabel")
    fpsV.Size = UDim2.new(1, 0, 0, 14)
    fpsV.Position = UDim2.new(0, 0, 0, 12)
    fpsV.BackgroundTransparency = 1
    fpsV.Text = "--"
    fpsV.Font = Enum.Font.GothamBold
    fpsV.TextSize = 12
    fpsV.TextColor3 = Color3.fromRGB(255, 255, 255)
    fpsV.Active = false
    fpsV.Parent = fpsBox

    local pingBox = Instance.new("Frame")
    pingBox.Size = UDim2.new(0.5, -6, 1, -12)
    pingBox.Position = UDim2.new(0.5, 0, 0, 6)
    pingBox.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    pingBox.BorderSizePixel = 0
    pingBox.Active = false
    pingBox.Parent = cnt
    mkCorner(pingBox, 6)

    local pingT = Instance.new("TextLabel")
    pingT.Size = UDim2.new(1, 0, 0, 10)
    pingT.Position = UDim2.new(0, 0, 0, 2)
    pingT.BackgroundTransparency = 1
    pingT.Text = "PING"
    pingT.Font = Enum.Font.GothamBold
    pingT.TextSize = 8
    pingT.TextColor3 = Color3.fromRGB(140, 140, 150)
    pingT.Active = false
    pingT.Parent = pingBox

    local pingV = Instance.new("TextLabel")
    pingV.Size = UDim2.new(1, 0, 0, 14)
    pingV.Position = UDim2.new(0, 0, 0, 12)
    pingV.BackgroundTransparency = 1
    pingV.Text = "--"
    pingV.Font = Enum.Font.GothamBold
    pingV.TextSize = 12
    pingV.TextColor3 = Color3.fromRGB(255, 255, 255)
    pingV.Active = false
    pingV.Parent = pingBox

    mkDraggable(cnt, cnt)

    -- Simple toggle via clicking counter itself: double-click to hide
    local lastClick = 0
    cnt.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            local now = tick()
            if now - lastClick < 0.3 then
                cnt.Visible = false
            end
            lastClick = now
        end
    end)

    local frames = 0
    S.Run.RenderStepped:Connect(function() frames = frames + 1 end)
    task.spawn(function()
        while csg.Parent do
            task.wait(1)
            if cnt.Visible then
                fpsV.Text = tostring(frames)
                frames = 0
                local p = 0
                pcall(function()
                    p = math.floor(S.Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
                end)
                pingV.Text = p .. "ms"
            end
        end
    end)

    return {
        showCounter = function()
            cnt.Visible = true
            cnt.BackgroundTransparency = 1
            cntScale.Scale = 0.5 * SC
            S.Tween:Create(cnt, TweenInfo.new(0.2), { BackgroundTransparency = 0.1 }):Play()
            S.Tween:Create(cntScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = SC }):Play()
        end,
    }
end

-- ============================================
-- NOTIFY EXECUTOR
-- ============================================
local function notify()
    local sg = Instance.new("ScreenGui")
    sg.Name = "NotifyV11_" .. tostring(math.random(100000, 999999))
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 2147483647
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = UI_ROOT

    local card = Instance.new("Frame")
    card.Size = UDim2.new(0, 340, 0, 96)
    card.Position = UDim2.new(0.5, -170, 0, -120)
    card.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
    card.BorderSizePixel = 0
    card.Parent = sg
    mkCorner(card, 12)
    local strk = mkStroke(card, Color3.fromRGB(255, 255, 255), 0.3)

    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(0, 4, 1, -20)
    accent.Position = UDim2.new(0, 8, 0, 10)
    accent.BorderSizePixel = 0
    accent.Parent = card
    mkCorner(accent, 2)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -28, 0, 22)
    title.Position = UDim2.new(0, 20, 0, 12)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -28, 0, 16)
    sub.Position = UDim2.new(0, 20, 0, 36)
    sub.BackgroundTransparency = 1
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 10
    sub.TextColor3 = Color3.fromRGB(140, 140, 150)
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.Parent = card

    local msg = Instance.new("TextLabel")
    msg.Size = UDim2.new(1, -28, 0, 32)
    msg.Position = UDim2.new(0, 20, 0, 56)
    msg.BackgroundTransparency = 1
    msg.Font = Enum.Font.Gotham
    msg.TextSize = 10
    msg.TextWrapped = true
    msg.TextXAlignment = Enum.TextXAlignment.Left
    msg.TextYAlignment = Enum.TextYAlignment.Top
    msg.Parent = card

    if HAS_SET then
        accent.BackgroundColor3 = Color3.fromRGB(120, 220, 140)
        strk.Color = Color3.fromRGB(120, 220, 140)
        title.Text = "✓ FFlag Supported"
        title.TextColor3 = Color3.fromRGB(120, 220, 140)
        sub.Text = "Executor: Delta / Codex / Wave / AWP"
        msg.Text = "setfflag: " .. tostring(HAS_SET) .. " | getfflag: " .. tostring(HAS_GET)
    else
        accent.BackgroundColor3 = Color3.fromRGB(255, 90, 90)
        strk.Color = Color3.fromRGB(255, 90, 90)
        title.Text = "✕ FFlag Not Supported"
        title.TextColor3 = Color3.fromRGB(255, 90, 90)
        sub.Text = "Executor: Arceus X / low-UNC"
        msg.Text = "Executor không có setfflag. Chỉ counter FPS/Ping hoạt động."
    end

    S.Tween:Create(card, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0.5, -170, 0, 20)
    }):Play()

    task.delay(4, function()
        local tw = S.Tween:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.new(0.5, -170, 0, -120)
        })
        tw:Play()
        tw.Completed:Connect(function() sg:Destroy() end)
    end)
end

-- ============================================
-- LOADER
-- ============================================
local function showLoader(cb)
    local sg = Instance.new("ScreenGui")
    sg.Name = "LoaderV11"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 2147483647
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = UI_ROOT

    local bd = Instance.new("Frame")
    bd.Size = UDim2.new(1, 0, 1, 0)
    bd.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bd.BackgroundTransparency = 0.5
    bd.BorderSizePixel = 0
    bd.Parent = sg

    local card = Instance.new("Frame")
    card.Size = UDim2.new(0, 280, 0, 90)
    card.Position = UDim2.new(0.5, -140, 0.5, -45)
    card.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
    card.BorderSizePixel = 0
    card.Parent = sg
    mkCorner(card, 12)
    local strk = mkStroke(card, Color3.fromRGB(255, 255, 255), 0.5)

    local cs = Instance.new("UIScale")
    cs.Scale = 0.85
    cs.Parent = card
    S.Tween:Create(cs, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -24, 0, 18)
    title.Position = UDim2.new(0, 12, 0, 12)
    title.BackgroundTransparency = 1
    title.Text = "FFlag Injector v11"
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local cr = Instance.new("TextLabel")
    cr.Size = UDim2.new(1, -24, 0, 12)
    cr.Position = UDim2.new(0, 12, 0, 32)
    cr.BackgroundTransparency = 1
    cr.Text = "by @realz29001"
    cr.Font = Enum.Font.Gotham
    cr.TextSize = 10
    cr.TextColor3 = Color3.fromRGB(140, 140, 150)
    cr.TextXAlignment = Enum.TextXAlignment.Left
    cr.Parent = card

    local barBg = Instance.new("Frame")
    barBg.Size = UDim2.new(1, -24, 0, 3)
    barBg.Position = UDim2.new(0, 12, 0, 60)
    barBg.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
    barBg.BorderSizePixel = 0
    barBg.ClipsDescendants = true
    barBg.Parent = card
    mkCorner(barBg, 999)

    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.new(0, 0, 1, 0)
    barFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    barFill.BorderSizePixel = 0
    barFill.Parent = barBg
    mkCorner(barFill, 999)

    task.spawn(function()
        local t0 = tick()
        while true do
            local p = math.min((tick() - t0) / 1.5, 1)
            barFill.Size = UDim2.new(p, 0, 1, 0)
            if p >= 1 then break end
            task.wait(0.02)
        end
        task.wait(0.2)
        S.Tween:Create(card, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
        S.Tween:Create(cs, TweenInfo.new(0.35), { Scale = 0.9 }):Play()
        S.Tween:Create(bd, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
        S.Tween:Create(strk, TweenInfo.new(0.35), { Transparency = 1 }):Play()
        for _, c in ipairs(card:GetDescendants()) do
            if c:IsA("TextLabel") then
                S.Tween:Create(c, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
            elseif c:IsA("Frame") and c ~= card then
                pcall(function() S.Tween:Create(c, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play() end)
            end
        end
        task.wait(0.4)
        sg:Destroy()
        if cb then cb() end
    end)
end

-- ============================================
-- BOOT SEQUENCE
-- ============================================
showLoader(function()
    notify()
    task.wait(0.15)
    build()
    print("[FFlag Injector v11] Ready")
end)