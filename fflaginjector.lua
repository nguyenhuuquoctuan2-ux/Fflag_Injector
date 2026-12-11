-- ============================================
-- Legacy Optimizer v10
-- by @realz29001
-- ============================================

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Stats            = game:GetService("Stats")
local CoreGui          = game:GetService("CoreGui")
local HttpService      = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local uiParent = PlayerGui
pcall(function()
    if gethui then uiParent = gethui()
    elseif cloneref then uiParent = cloneref(CoreGui) end
end)

local hasSetFFlag = pcall(function() return setfflag ~= nil end) and setfflag ~= nil
local hasGetFFlag = pcall(function() return getfflag ~= nil end) and getfflag ~= nil

local viewport = workspace.CurrentCamera.ViewportSize
local SCALE = math.clamp(viewport.Y / 900, 0.7, 1.1)

print("[Legacy v10] setfflag=" .. tostring(hasSetFFlag) .. " getfflag=" .. tostring(hasGetFFlag))

-- ============================================
-- UTILS
-- ============================================
local function corner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = parent
    return c
end

local function stroke(parent, color, transparency)
    local s = Instance.new("UIStroke")
    s.Thickness = 1
    s.Color = color or Color3.fromRGB(255, 255, 255)
    s.Transparency = transparency or 0.75
    s.Parent = parent
    return s
end

local function dragify(frame, handle)
    local dragging = false
    local startPos, startFrame

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startPos = UserInputService:GetMouseLocation()
            startFrame = frame.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and
           input.UserInputType ~= Enum.UserInputType.Touch then return end
        local cur = UserInputService:GetMouseLocation()
        local d = cur - startPos
        frame.Position = UDim2.new(
            startFrame.X.Scale, startFrame.X.Offset + d.X,
            startFrame.Y.Scale, startFrame.Y.Offset + d.Y
        )
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function normalizeVal(v)
    if type(v) == "boolean" then return v and "True" or "False" end
    if type(v) == "number" then
        if v == math.floor(v) then return tostring(math.floor(v)) end
        return tostring(v)
    end
    return tostring(v)
end

-- ============================================
-- FFLAG VALIDATION + APPLY
-- ============================================
local VALID_PREFIXES = {"FFlag", "FInt", "DFFlag", "DFInt", "FString", "DFString", "FLog"}

local function isValidKey(k)
    if type(k) ~= "string" or #k < 5 then return false end
    for _, p in ipairs(VALID_PREFIXES) do
        if k:sub(1, #p) == p and #k > #p then return true end
    end
    return false
end

local function parseFlags(text)
    if not text or text == "" then return nil, "Input rỗng" end
    local t = text:gsub("^%s+", ""):gsub("%s+$", "")

    -- JSON
    if t:sub(1, 1) == "{" then
        local ok, decoded = pcall(HttpService.JSONDecode, HttpService, t)
        if not ok then return nil, "JSON không hợp lệ" end
        if type(decoded) ~= "table" then return nil, "JSON phải là object {}" end
        local out = {}
        for k, v in pairs(decoded) do
            if isValidKey(tostring(k)) then
                out[tostring(k)] = normalizeVal(v)
            end
        end
        if next(out) == nil then return nil, "Không có FFlag hợp lệ" end
        return out
    end

    -- Key = Value
    local out = {}
    local bad = {}
    local n = 0
    for line in text:gmatch("[^\r\n]+") do
        n = n + 1
        local s = line:gsub("^%s+", ""):gsub("%s+$", ""):gsub(",%s*$", "")
        if s ~= "" and not s:match("^%-%-") and not s:match("^//") then
            local k, v = s:match('^"?([^":=]+)"?%s*[:=]%s*"?(.-)"?$')
            if k and v and k ~= "" and v ~= "" then
                k = k:gsub("^%s+", ""):gsub("%s+$", ""):gsub('"', "")
                v = v:gsub("^%s+", ""):gsub("%s+$", ""):gsub('"', "")
                if isValidKey(k) then
                    out[k] = v
                else
                    bad[#bad + 1] = n
                end
            elseif s ~= "" then
                bad[#bad + 1] = n
            end
        end
    end
    if #bad > 0 then
        return nil, "Dòng lỗi: " .. table.concat(bad, ", ", 1, math.min(#bad, 5))
    end
    if next(out) == nil then return nil, "Không có FFlag hợp lệ" end
    return out
end

local function applyAll(flags)
    if not hasSetFFlag then return 0, 0, 0 end
    local keys = {}
    for k, v in pairs(flags) do
        keys[#keys + 1] = k
        local ok = pcall(setfflag, k, tostring(v))
        if not ok then
            print("[Legacy v10] setfflag fail: " .. k)
        end
    end
    task.wait(0.3)

    if not hasGetFFlag then
        return #keys, 0, #keys
    end

    local ok, inactive, unknown = 0, 0, 0
    for _, k in ipairs(keys) do
        local expected = flags[k]
        local r, actual = pcall(getfflag, k)
        if not r or actual == nil then
            unknown = unknown + 1
        else
            local a = tostring(actual):lower()
            local e = tostring(expected):lower()
            local na, ne = tonumber(a), tonumber(e)
            local match = (na and ne and math.abs(na - ne) < 0.0001) or (a == e)
            if match then
                ok = ok + 1
            else
                inactive = inactive + 1
                print("[Legacy v10] INACTIVE " .. k .. " (set=" .. e .. ", got=" .. a .. ")")
            end
        end
    end
    print("[Legacy v10] ok=" .. ok .. " inactive=" .. inactive .. " unknown=" .. unknown)
    return ok, inactive, unknown
end

-- ============================================
-- UI WIDGETS
-- ============================================
local function newWindow()
    local sg = Instance.new("ScreenGui")
    sg.Name = "LegacyV10_" .. tostring(math.random(100000, 999999))
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 999999
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = uiParent

    local win = Instance.new("Frame")
    win.Size = UDim2.new(0, 480, 0, 500)
    win.Position = UDim2.new(0.5, -240, 0.5, -250)
    win.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    win.BackgroundTransparency = 0.05
    win.BorderSizePixel = 0
    win.Active = true
    win.Parent = sg
    corner(win, 10)
    stroke(win, nil, 0.75)

    local uiScale = Instance.new("UIScale")
    uiScale.Scale = 0.85 * SCALE
    uiScale.Parent = win
    TweenService:Create(uiScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = SCALE
    }):Play()

    return sg, win
end

local function makeTitleBar(win, title, subtitle)
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 40)
    bar.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    bar.BorderSizePixel = 0
    bar.Active = true
    bar.ZIndex = 10
    bar.Parent = win
    corner(bar, 10)

    -- Fix góc dưới
    local fix = Instance.new("Frame")
    fix.Size = UDim2.new(1, 0, 0, 10)
    fix.Position = UDim2.new(0, 0, 1, -10)
    fix.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    fix.BorderSizePixel = 0
    fix.ZIndex = 10
    fix.Parent = bar

    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(0, 200, 0, 20)
    t.Position = UDim2.new(0, 12, 0, 8)
    t.BackgroundTransparency = 1
    t.Text = title
    t.Font = Enum.Font.GothamBold
    t.TextSize = 14
    t.TextColor3 = Color3.fromRGB(255, 255, 255)
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Active = false
    t.ZIndex = 11
    t.Parent = bar

    local s = Instance.new("TextLabel")
    s.Size = UDim2.new(0, 200, 0, 12)
    s.Position = UDim2.new(0, 12, 0, 24)
    s.BackgroundTransparency = 1
    s.Text = subtitle
    s.Font = Enum.Font.Gotham
    s.TextSize = 10
    s.TextColor3 = Color3.fromRGB(140, 140, 140)
    s.TextXAlignment = Enum.TextXAlignment.Left
    s.Active = false
    s.ZIndex = 11
    s.Parent = bar

    local function iconBtn(glyph, pos, color, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 26, 0, 26)
        b.Position = pos
        b.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        b.BorderSizePixel = 0
        b.Text = ""
        b.AutoButtonColor = false
        b.ZIndex = 100
        b.Parent = bar
        corner(b, 6)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = glyph
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 14
        lbl.TextColor3 = color
        lbl.Active = false
        lbl.ZIndex = 101
        lbl.Parent = b
        b.MouseButton1Click:Connect(cb)
        return b
    end

    return bar, iconBtn
end

-- ============================================
-- MAIN BUILD
-- ============================================
local function buildMain()
    local sg, win = newWindow()
    local bar, iconBtn = makeTitleBar(win, "Legacy Optimizer", "by @realz29001")

    local minimizeBtn = iconBtn("–", UDim2.new(1, -64, 0.5, -13), Color3.fromRGB(230, 230, 230), function() end)
    local closeBtn = iconBtn("✕", UDim2.new(1, -34, 0.5, -13), Color3.fromRGB(255, 255, 255), function() sg:Destroy() end)

    dragify(win, bar)

    -- Tabs
    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, -24, 0, 32)
    tabBar.Position = UDim2.new(0, 12, 0, 50)
    tabBar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    tabBar.BorderSizePixel = 0
    tabBar.ZIndex = 20
    tabBar.Parent = win
    corner(tabBar, 6)

    local function newTab(text, xPos, xSize)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(xSize, -4, 1, -4)
        b.Position = UDim2.new(xPos, 2, 0, 2)
        b.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        b.BackgroundTransparency = 1
        b.BorderSizePixel = 0
        b.Text = ""
        b.AutoButtonColor = false
        b.ZIndex = 21
        b.Parent = tabBar
        corner(b, 4)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextColor3 = Color3.fromRGB(150, 150, 150)
        lbl.Active = false
        lbl.ZIndex = 22
        lbl.Parent = b
        return b, lbl
    end

    local tFF, tFFLbl = newTab("FFLAGS", 0, 0.5)
    local tST, tSTLbl = newTab("SETTINGS", 0.5, 0.5)

    -- Pages
    local function newPage()
        local p = Instance.new("Frame")
        p.Size = UDim2.new(1, -24, 1, -140)
        p.Position = UDim2.new(0, 12, 0, 88)
        p.BackgroundTransparency = 1
        p.Visible = false
        p.ZIndex = 5
        p.Parent = win
        return p
    end

    local pageFF = newPage()
    local pageST = newPage()
    pageFF.Visible = true

    -- FFLAGS page content
    local inputLabel = Instance.new("TextLabel")
    inputLabel.Size = UDim2.new(1, 0, 0, 14)
    inputLabel.BackgroundTransparency = 1
    inputLabel.Text = "Paste FFLAGS (JSON or key = value)"
    inputLabel.Font = Enum.Font.GothamBold
    inputLabel.TextSize = 9
    inputLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
    inputLabel.TextXAlignment = Enum.TextXAlignment.Left
    inputLabel.Active = false
    inputLabel.ZIndex = 6
    inputLabel.Parent = pageFF

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -50)
    scroll.Position = UDim2.new(0, 0, 0, 20)
    scroll.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 5
    scroll.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.ZIndex = 6
    scroll.Parent = pageFF
    corner(scroll, 6)

    local tb = Instance.new("TextBox")
    tb.Size = UDim2.new(1, -20, 1, -12)
    tb.Position = UDim2.new(0, 8, 0, 6)
    tb.BackgroundTransparency = 1
    tb.Text = ""
    tb.PlaceholderText = 'FFlagDebugSkyGray = True\nFIntFRMMaxGrassDistance = 0'
    tb.PlaceholderColor3 = Color3.fromRGB(70, 70, 70)
    tb.Font = Enum.Font.Code
    tb.TextSize = 12
    tb.TextColor3 = Color3.fromRGB(220, 220, 220)
    tb.TextXAlignment = Enum.TextXAlignment.Left
    tb.TextYAlignment = Enum.TextYAlignment.Top
    tb.TextWrapped = true
    tb.MultiLine = true
    tb.ClearTextOnFocus = false
    tb.ZIndex = 7
    tb.Parent = scroll

    local btnRow = Instance.new("Frame")
    btnRow.Size = UDim2.new(1, 0, 0, 28)
    btnRow.Position = UDim2.new(0, 0, 1, -28)
    btnRow.BackgroundTransparency = 1
    btnRow.ZIndex = 6
    btnRow.Parent = pageFF

    local function actionBtn(text, xPos, xSize, bg, fg)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(xSize, -4, 1, 0)
        b.Position = UDim2.new(xPos, 2, 0, 0)
        b.BackgroundColor3 = bg
        b.BorderSizePixel = 0
        b.Text = ""
        b.AutoButtonColor = false
        b.ZIndex = 8
        b.Parent = btnRow
        corner(b, 5)
        stroke(b, nil, 0.7)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextColor3 = fg
        lbl.Active = false
        lbl.ZIndex = 9
        lbl.Parent = b
        return b
    end

    local clearBtn = actionBtn("CLEAR", 0, 0.32, Color3.fromRGB(25, 25, 25), Color3.fromRGB(255, 255, 255))
    local applyBtn = actionBtn("APPLY FFLAGS", 0.32, 0.68, Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 0, 0))

    -- SETTINGS page content
    local stScroll = Instance.new("ScrollingFrame")
    stScroll.Size = UDim2.new(1, 0, 1, 0)
    stScroll.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    stScroll.BorderSizePixel = 0
    stScroll.ScrollBarThickness = 5
    stScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
    stScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    stScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    stScroll.ZIndex = 6
    stScroll.Parent = pageST
    corner(stScroll, 6)

    local stList = Instance.new("UIListLayout")
    stList.Padding = UDim.new(0, 6)
    stList.SortOrder = Enum.SortOrder.LayoutOrder
    stList.Parent = stScroll

    local stPad = Instance.new("UIPadding")
    stPad.PaddingTop = UDim.new(0, 8)
    stPad.PaddingBottom = UDim.new(0, 8)
    stPad.PaddingLeft = UDim.new(0, 10)
    stPad.PaddingRight = UDim.new(0, 10)
    stPad.Parent = stScroll

    local function row(name)
        local r = Instance.new("Frame")
        r.Size = UDim2.new(1, -4, 0, 32)
        r.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        r.BorderSizePixel = 0
        r.ZIndex = 7
        r.Parent = stScroll
        corner(r, 5)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(0.55, 0, 1, 0)
        l.Position = UDim2.new(0, 10, 0, 0)
        l.BackgroundTransparency = 1
        l.Text = name
        l.Font = Enum.Font.Gotham
        l.TextSize = 11
        l.TextColor3 = Color3.fromRGB(220, 220, 220)
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Active = false
        l.ZIndex = 8
        l.Parent = r
        return r
    end

    local function toggle(r, def, cb)
        local state = def
        local tg = Instance.new("Frame")
        tg.Size = UDim2.new(0, 30, 0, 15)
        tg.Position = UDim2.new(1, -42, 0.5, -7.5)
        tg.BackgroundColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(50, 50, 50)
        tg.BorderSizePixel = 0
        tg.ZIndex = 8
        tg.Parent = r
        corner(tg, 999)
        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 11, 0, 11)
        knob.Position = state and UDim2.new(1, -13, 0.5, -5.5) or UDim2.new(0, 2, 0.5, -5.5)
        knob.BackgroundColor3 = state and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(180, 180, 180)
        knob.BorderSizePixel = 0
        knob.ZIndex = 9
        knob.Parent = tg
        corner(knob, 999)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 1, 0)
        b.BackgroundTransparency = 1
        b.Text = ""
        b.ZIndex = 10
        b.Parent = tg
        local function set(v)
            state = v
            TweenService:Create(tg, TweenInfo.new(0.2), {
                BackgroundColor3 = v and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(50, 50, 50)
            }):Play()
            TweenService:Create(knob, TweenInfo.new(0.2), {
                Position = v and UDim2.new(1, -13, 0.5, -5.5) or UDim2.new(0, 2, 0.5, -5.5),
                BackgroundColor3 = v and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(180, 180, 180)
            }):Play()
            if cb then cb(v) end
        end
        b.MouseButton1Click:Connect(function() set(not state) end)
        return set
    end

    local function inputRow(r, def, cb)
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(0, 130, 0, 22)
        box.Position = UDim2.new(1, -142, 0.5, -11)
        box.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
        box.BorderSizePixel = 0
        box.Text = tostring(def)
        box.Font = Enum.Font.Code
        box.TextSize = 11
        box.TextColor3 = Color3.fromRGB(255, 255, 255)
        box.ClearTextOnFocus = false
        box.ZIndex = 9
        box.Parent = r
        corner(box, 4)
        box.FocusLost:Connect(function()
            if cb then cb(box.Text) end
        end)
        return box
    end

    local vMSAA, vGFX, vFPS = "0", "1", "9999"
    local vShadow, vTex, vPostFX = false, false, false
    local vStats = false

    inputRow(row("Force MSAA samples"), "0", function(v) vMSAA = v end)
    inputRow(row("Force Graphics Quality"), "1", function(v) vGFX = v end)
    inputRow(row("Target FPS"), "9999", function(v) vFPS = v end)
    toggle(row("Disable Shadows"), false, function(v) vShadow = v end)
    toggle(row("Disable Textures"), false, function(v) vTex = v end)
    toggle(row("Disable PostFX"), false, function(v) vPostFX = v end)
    local setStatsVisible
    toggle(row("Display FPS and Ping"), false, function(v)
        if setStatsVisible then setStatsVisible(v) end
    end)

    local applyStRow = Instance.new("Frame")
    applyStRow.Size = UDim2.new(1, -4, 0, 32)
    applyStRow.BackgroundTransparency = 1
    applyStRow.ZIndex = 7
    applyStRow.Parent = stScroll

    local applyStBtn = Instance.new("TextButton")
    applyStBtn.Size = UDim2.new(1, 0, 1, 0)
    applyStBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    applyStBtn.BorderSizePixel = 0
    applyStBtn.Text = ""
    applyStBtn.AutoButtonColor = false
    applyStBtn.ZIndex = 9
    applyStBtn.Parent = applyStRow
    corner(applyStBtn, 5)
    local applyStLbl = Instance.new("TextLabel")
    applyStLbl.Size = UDim2.new(1, 0, 1, 0)
    applyStLbl.BackgroundTransparency = 1
    applyStLbl.Text = "APPLY SETTINGS"
    applyStLbl.Font = Enum.Font.GothamBold
    applyStLbl.TextSize = 11
    applyStLbl.TextColor3 = Color3.fromRGB(0, 0, 0)
    applyStLbl.Active = false
    applyStLbl.ZIndex = 10
    applyStLbl.Parent = applyStBtn

    -- Tab switch
    local current = 0
    local function setTab(i)
        if i == current then return end
        current = i
        pageFF.Visible = (i == 1)
        pageST.Visible = (i == 2)
        tFF.BackgroundTransparency = (i == 1) and 0 or 1
        tFF.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        tST.BackgroundTransparency = (i == 2) and 0 or 1
        tST.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        tFFLbl.TextColor3 = (i == 1) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 150, 150)
        tSTLbl.TextColor3 = (i == 2) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 150, 150)
    end
    tFF.MouseButton1Click:Connect(function() setTab(1) end)
    tST.MouseButton1Click:Connect(function() setTab(2) end)
    setTab(1)

    -- Toast
    local toast = Instance.new("Frame")
    toast.Size = UDim2.new(0, 300, 0, 40)
    toast.Position = UDim2.new(0.5, -150, 1, 10)
    toast.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    toast.BorderSizePixel = 0
    toast.Visible = false
    toast.ZIndex = 200
    toast.Parent = win
    corner(toast, 6)
    local toastStroke = stroke(toast, Color3.fromRGB(120, 220, 140), 0.3)
    local toastLbl = Instance.new("TextLabel")
    toastLbl.Size = UDim2.new(1, -16, 1, 0)
    toastLbl.Position = UDim2.new(0, 8, 0, 0)
    toastLbl.BackgroundTransparency = 1
    toastLbl.Text = ""
    toastLbl.Font = Enum.Font.GothamBold
    toastLbl.TextSize = 10
    toastLbl.TextColor3 = Color3.fromRGB(120, 220, 140)
    toastLbl.TextWrapped = true
    toastLbl.Active = false
    toastLbl.ZIndex = 201
    toastLbl.Parent = toast

    local token = 0
    local function showToast(text, color)
        token = token + 1
        local my = token
        toastLbl.Text = text
        toastLbl.TextColor3 = color
        toastStroke.Color = color
        toast.Visible = true
        toast.Position = UDim2.new(0.5, -150, 1, 10)
        TweenService:Create(toast, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = UDim2.new(0.5, -150, 1, -50)
        }):Play()
        task.delay(3.5, function()
            if my == token and toast.Visible then
                local tw = TweenService:Create(toast, TweenInfo.new(0.22), {
                    Position = UDim2.new(0.5, -150, 1, 10)
                })
                tw:Play()
                tw.Completed:Wait()
                if my == token then toast.Visible = false end
            end
        end)
    end

    -- Actions
    applyBtn.MouseButton1Click:Connect(function()
        if not hasSetFFlag then
            showToast("Executor không có setfflag", Color3.fromRGB(255, 90, 90))
            return
        end
        if tb.Text == "" then
            showToast("Input rỗng", Color3.fromRGB(255, 90, 90))
            return
        end
        local flags, err = parseFlags(tb.Text)
        if not flags then
            showToast(err, Color3.fromRGB(255, 90, 90))
            return
        end
        local count = 0
        for _ in pairs(flags) do count = count + 1 end
        local ok, inactive, unknown = applyAll(flags)
        if inactive > 0 then
            showToast("INACTIVE " .. inactive .. "/" .. count .. " (allowlist chặn)", Color3.fromRGB(255, 150, 60))
        elseif ok > 0 then
            showToast("Đã apply ✓ " .. ok .. "/" .. count, Color3.fromRGB(120, 220, 140))
        elseif unknown > 0 then
            showToast("Set " .. unknown .. " flags (không verify được)", Color3.fromRGB(255, 210, 80))
        end
    end)

    clearBtn.MouseButton1Click:Connect(function()
        tb.Text = ""
        showToast("Đã xoá", Color3.fromRGB(180, 180, 180))
    end)

    applyStBtn.MouseButton1Click:Connect(function()
        if not hasSetFFlag then
            showToast("Executor không có setfflag", Color3.fromRGB(255, 90, 90))
            return
        end
        local flags = {}
        flags["FIntDebugForceMSAASamples"] = vMSAA
        flags["DFIntDebugFRMQualityLevelOverride"] = vGFX
        if vFPS ~= "" then
            local n = tonumber(vFPS) or 9999
            n = math.clamp(n, 30, 9999)
            flags["DFIntTaskSchedulerTargetFps"] = tostring(n)
        end
        if vShadow then flags["FIntRenderShadowIntensity"] = "0" end
        if vTex then flags["DFIntTextureQualityOverride"] = "0" end
        if vPostFX then flags["DisablePostFx"] = "True" end
        local ok, inactive, unknown = applyAll(flags)
        if inactive > 0 then
            showToast("Settings INACTIVE: " .. inactive, Color3.fromRGB(255, 150, 60))
        elseif ok > 0 then
            showToast("Settings applied ✓", Color3.fromRGB(120, 220, 140))
        else
            showToast("Set flags (không verify)", Color3.fromRGB(255, 210, 80))
        end
    end)

    -- Minimize
    local mini = Instance.new("TextButton")
    mini.Size = UDim2.new(0, 44, 0, 44)
    mini.Position = UDim2.new(1, -60, 1, -60)
    mini.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    mini.BackgroundTransparency = 0.1
    mini.BorderSizePixel = 0
    mini.Text = ""
    mini.AutoButtonColor = false
    mini.Visible = false
    mini.Parent = sg
    corner(mini, 22)
    stroke(mini, nil, 0.5)
    local miniLbl = Instance.new("TextLabel")
    miniLbl.Size = UDim2.new(1, 0, 1, 0)
    miniLbl.BackgroundTransparency = 1
    miniLbl.Text = "⚡"
    miniLbl.Font = Enum.Font.Gotham
    miniLbl.TextSize = 20
    miniLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    miniLbl.Active = false
    miniLbl.Parent = mini

    dragify(mini, mini)
    local moved = false
    local downAt = nil
    mini.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            moved = false
            downAt = i.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if downAt and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            if (i.Position - downAt).Magnitude > 5 then moved = true end
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            downAt = nil
        end
    end)
    mini.MouseButton1Click:Connect(function()
        if not moved then
            win.Visible = true
            mini.Visible = false
            uiScale.Scale = 0.9 * SCALE
            TweenService:Create(uiScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Scale = SCALE
            }):Play()
        end
    end)
    minimizeBtn.MouseButton1Click:Connect(function()
        win.Visible = false
        mini.Visible = true
    end)

    -- Counter
    local csg = Instance.new("ScreenGui")
    csg.Name = "CounterV10_" .. tostring(math.random(100000, 999999))
    csg.ResetOnSpawn = false
    csg.IgnoreGuiInset = true
    csg.DisplayOrder = 999998
    csg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    csg.Parent = uiParent

    local cnt = Instance.new("Frame")
    cnt.Size = UDim2.new(0, 110, 0, 36)
    cnt.Position = UDim2.new(1, -130, 0, 16)
    cnt.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    cnt.BackgroundTransparency = 0.1
    cnt.BorderSizePixel = 0
    cnt.Active = true
    cnt.Visible = false
    cnt.Parent = csg
    corner(cnt, 9)
    stroke(cnt, nil, 0.6)

    local cScale = Instance.new("UIScale")
    cScale.Scale = SCALE
    cScale.Parent = cnt

    local fpsRow = Instance.new("Frame")
    fpsRow.Size = UDim2.new(1, -12, 0, 14)
    fpsRow.Position = UDim2.new(0, 6, 0, 4)
    fpsRow.BackgroundTransparency = 1
    fpsRow.Active = false
    fpsRow.Parent = cnt
    local fpsI = Instance.new("TextLabel")
    fpsI.Size = UDim2.new(0, 12, 1, 0)
    fpsI.BackgroundTransparency = 1
    fpsI.Text = "⚡"
    fpsI.Font = Enum.Font.Gotham
    fpsI.TextSize = 9
    fpsI.TextColor3 = Color3.fromRGB(255, 255, 255)
    fpsI.TextXAlignment = Enum.TextXAlignment.Left
    fpsI.Active = false
    fpsI.Parent = fpsRow
    local fpsV = Instance.new("TextLabel")
    fpsV.Size = UDim2.new(0, 60, 1, 0)
    fpsV.Position = UDim2.new(1, -60, 0, 0)
    fpsV.BackgroundTransparency = 1
    fpsV.Text = "--"
    fpsV.Font = Enum.Font.GothamBold
    fpsV.TextSize = 10
    fpsV.TextColor3 = Color3.fromRGB(255, 255, 255)
    fpsV.TextXAlignment = Enum.TextXAlignment.Right
    fpsV.Active = false
    fpsV.Parent = fpsRow

    local pingRow = Instance.new("Frame")
    pingRow.Size = UDim2.new(1, -12, 0, 14)
    pingRow.Position = UDim2.new(0, 6, 0, 18)
    pingRow.BackgroundTransparency = 1
    pingRow.Active = false
    pingRow.Parent = cnt
    local pingI = Instance.new("TextLabel")
    pingI.Size = UDim2.new(0, 12, 1, 0)
    pingI.BackgroundTransparency = 1
    pingI.Text = "📶"
    pingI.Font = Enum.Font.Gotham
    pingI.TextSize = 8
    pingI.TextColor3 = Color3.fromRGB(255, 255, 255)
    pingI.TextXAlignment = Enum.TextXAlignment.Left
    pingI.Active = false
    pingI.Parent = pingRow
    local pingV = Instance.new("TextLabel")
    pingV.Size = UDim2.new(0, 60, 1, 0)
    pingV.Position = UDim2.new(1, -60, 0, 0)
    pingV.BackgroundTransparency = 1
    pingV.Text = "--"
    pingV.Font = Enum.Font.GothamBold
    pingV.TextSize = 10
    pingV.TextColor3 = Color3.fromRGB(255, 255, 255)
    pingV.TextXAlignment = Enum.TextXAlignment.Right
    pingV.Active = false
    pingV.Parent = pingRow

    dragify(cnt, cnt)

    local counterVisible = false
    setStatsVisible = function(v)
        counterVisible = v
        if v then
            cnt.Visible = true
            cnt.BackgroundTransparency = 1
            cScale.Scale = 0.5 * SCALE
            TweenService:Create(cnt, TweenInfo.new(0.2), {BackgroundTransparency = 0.1}):Play()
            TweenService:Create(cScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Scale = SCALE
            }):Play()
        else
            TweenService:Create(cnt, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
            local tw = TweenService:Create(cScale, TweenInfo.new(0.2), {Scale = 0.5 * SCALE})
            tw:Play()
            tw.Completed:Connect(function() cnt.Visible = false end)
        end
    end

    local frames = 0
    RunService.RenderStepped:Connect(function() frames = frames + 1 end)
    task.spawn(function()
        while csg.Parent do
            task.wait(1)
            if counterVisible then
                fpsV.Text = tostring(frames)
                frames = 0
                local p = 0
                pcall(function()
                    p = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
                end)
                pingV.Text = p .. "ms"
            end
        end
    end)
end

-- ============================================
-- NOTIFY EXECUTOR
-- ============================================
local function notifyExecutor()
    local sg = Instance.new("ScreenGui")
    sg.Name = "NotifV10_" .. tostring(math.random(100000, 999999))
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 2147483647
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = uiParent

    local card = Instance.new("Frame")
    card.Size = UDim2.new(0, 320, 0, 90)
    card.Position = UDim2.new(0.5, -160, 0, -100)
    card.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    card.BorderSizePixel = 0
    card.Parent = sg
    corner(card, 10)
    local s = stroke(card, nil, 0.3)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -24, 0, 20)
    title.Position = UDim2.new(0, 12, 0, 12)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local msg = Instance.new("TextLabel")
    msg.Size = UDim2.new(1, -24, 0, 44)
    msg.Position = UDim2.new(0, 12, 0, 34)
    msg.BackgroundTransparency = 1
    msg.Font = Enum.Font.Gotham
    msg.TextSize = 11
    msg.TextWrapped = true
    msg.TextXAlignment = Enum.TextXAlignment.Left
    msg.TextYAlignment = Enum.TextYAlignment.Top
    msg.Parent = card

    if hasSetFFlag then
        s.Color = Color3.fromRGB(120, 220, 140)
        title.Text = "✓ FFlag Supported"
        title.TextColor3 = Color3.fromRGB(120, 220, 140)
        msg.Text = "Executor có setfflag. getfflag: " .. tostring(hasGetFFlag)
    else
        s.Color = Color3.fromRGB(255, 90, 90)
        title.Text = "✕ FFlag Not Supported"
        title.TextColor3 = Color3.fromRGB(255, 90, 90)
        msg.Text = "Executor không có setfflag (Arceus X). Chỉ counter hoạt động."
    end

    TweenService:Create(card, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0.5, -160, 0, 20)
    }):Play()
    task.delay(4, function()
        local tw = TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.new(0.5, -160, 0, -100)
        })
        tw:Play()
        tw.Completed:Connect(function() sg:Destroy() end)
    end)
end

-- ============================================
-- LOADER → NOTIFY → MAIN
-- ============================================
local loaderGui = Instance.new("ScreenGui")
loaderGui.Name = "LoaderV10"
loaderGui.ResetOnSpawn = false
loaderGui.IgnoreGuiInset = true
loaderGui.DisplayOrder = 2147483647
loaderGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
loaderGui.Parent = uiParent

local lb = Instance.new("Frame")
lb.Size = UDim2.new(1, 0, 1, 0)
lb.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
lb.BackgroundTransparency = 0.5
lb.BorderSizePixel = 0
lb.Parent = loaderGui

local lc = Instance.new("Frame")
lc.Size = UDim2.new(0, 260, 0, 84)
lc.Position = UDim2.new(0.5, -130, 0.5, -42)
lc.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
lc.BorderSizePixel = 0
lc.Parent = loaderGui
corner(lc, 10)
local lst = stroke(lc, nil, 0.5)

local ls = Instance.new("UIScale")
ls.Scale = 0.85
ls.Parent = lc
TweenService:Create(ls, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

local lt = Instance.new("TextLabel")
lt.Size = UDim2.new(1, -24, 0, 16)
lt.Position = UDim2.new(0, 12, 0, 12)
lt.BackgroundTransparency = 1
lt.Text = "Legacy Optimizer"
lt.Font = Enum.Font.GothamBold
lt.TextSize = 13
lt.TextColor3 = Color3.fromRGB(255, 255, 255)
lt.TextXAlignment = Enum.TextXAlignment.Left
lt.Parent = lc

local lcr = Instance.new("TextLabel")
lcr.Size = UDim2.new(1, -24, 0, 12)
lcr.Position = UDim2.new(0, 12, 0, 30)
lcr.BackgroundTransparency = 1
lcr.Text = "by @realz29001"
lcr.Font = Enum.Font.Gotham
lcr.TextSize = 10
lcr.TextColor3 = Color3.fromRGB(150, 150, 150)
lcr.TextXAlignment = Enum.TextXAlignment.Left
lcr.Parent = lc

local lbb = Instance.new("Frame")
lbb.Size = UDim2.new(1, -24, 0, 3)
lbb.Position = UDim2.new(0, 12, 0, 56)
lbb.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
lbb.BorderSizePixel = 0
lbb.ClipsDescendants = true
lbb.Parent = lc
corner(lbb, 999)

local lbf = Instance.new("Frame")
lbf.Size = UDim2.new(0, 0, 1, 0)
lbf.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
lbf.BorderSizePixel = 0
lbf.Parent = lbb
corner(lbf, 999)

task.spawn(function()
    local t0 = tick()
    while true do
        local p = math.min((tick() - t0) / 1.5, 1)
        lbf.Size = UDim2.new(p, 0, 1, 0)
        if p >= 1 then break end
        task.wait(0.02)
    end
    task.wait(0.2)
    TweenService:Create(lc, TweenInfo.new(0.35), {BackgroundTransparency = 1}):Play()
    TweenService:Create(ls, TweenInfo.new(0.35), {Scale = 0.9}):Play()
    TweenService:Create(lb, TweenInfo.new(0.35), {BackgroundTransparency = 1}):Play()
    TweenService:Create(lst, TweenInfo.new(0.35), {Transparency = 1}):Play()
    for _, c in ipairs(lc:GetDescendants()) do
        if c:IsA("TextLabel") then
            TweenService:Create(c, TweenInfo.new(0.35), {TextTransparency = 1}):Play()
        elseif c:IsA("Frame") and c ~= lc then
            pcall(function() TweenService:Create(c, TweenInfo.new(0.35), {BackgroundTransparency = 1}):Play() end)
        end
    end
    task.wait(0.4)
    loaderGui:Destroy()
    notifyExecutor()
    task.wait(0.15)
    buildMain()
end)

print("[Legacy Optimizer v10] Loaded — by @realz29001")