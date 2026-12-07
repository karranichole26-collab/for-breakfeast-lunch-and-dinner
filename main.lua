-- ZERN HUB KEY GATE (DELTA-COMPATIBLE)
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local function StartZernHub()
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-------------------------------------------------
-- EXECUTOR COMPATIBILITY
-------------------------------------------------
local EXEC_NAME = ""
pcall(function()
    EXEC_NAME = string.lower((identifyexecutor and identifyexecutor()) or (getexecutorname and getexecutorname()) or "")
end)
local IS_SOLARA = EXEC_NAME:find("solara") ~= nil
local IS_DELTA  = EXEC_NAME:find("delta") ~= nil
local IS_XENO   = EXEC_NAME:find("xeno") ~= nil
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- Robust firetouchinterest grab (Delta exposes it as a global)
local CAN_FIRE_TOUCH = true
local FIRE_TOUCH_FN = nil
if type(firetouchinterest) == "function" then
    FIRE_TOUCH_FN = firetouchinterest
elseif typeof(_G) == "table" and type(_G.firetouchinterest) == "function" then
    FIRE_TOUCH_FN = _G.firetouchinterest
elseif type(getfenv) == "function" then
    pcall(function()
        local env = getfenv()
        if type(env.firetouchinterest) == "function" then FIRE_TOUCH_FN = env.firetouchinterest end
    end)
end

if IS_SOLARA then
    CAN_FIRE_TOUCH = false
    warn("[Zern Hub] Solara detected: Disabling firetouchinterest.")
elseif IS_DELTA and not FIRE_TOUCH_FN then
    CAN_FIRE_TOUCH = false
    warn("[Zern Hub] Delta detected but firetouchinterest not found: Ball TP will use CFrame-only mode.")
end

-------------------------------------------------
-- SETTINGS
-------------------------------------------------
local PULL_ENABLED = true
local magnetSmoothness = 0.1
local pullRadius = 30
local burstStrength = 11
local MIN_SMOOTHNESS, MAX_SMOOTHNESS = 0.001, 3
local MIN_RADIUS, MAX_RADIUS = 5, 500
local MIN_BURST, MAX_BURST = 0, 100
local UPDATE_RATE = 1 / 30
local MAX_STEP_DISTANCE = 8
local BURST_FALLOFF_DISTANCE = 45
local POSITION_DEADZONE = 0.15
local WALK_SPEED_ENABLED = true
local CUSTOM_WALKSPEED = 21.5
local DEFAULT_WALKSPEED = 16
local CF_SPEED_ENABLED = false
local CF_SPEED_BOOST = 5.7
local HITBOX_ENABLED = true
local HITBOX_SIZE = 2.3
local DEFAULT_HITBOX_SIZE = Vector3.new(2, 2, 1)
local ROUND_HITBOX_ENABLED = false
local ROUND_HITBOX_SIZE = 3.5
local ROUND_HITBOX_TRANSPARENCY = 0.75
local TR_ENABLED = true
local TR_SIZE = 4.0
local TR_TRANS = 1
local AUTO_STICKY_ENABLED = false
local balanceRadius, verticalRangeMin, verticalRangeMax = 5.6, -3.1, 7
local correctionSpeed, randomOffset, pullCooldown = 3.0, 0.015, 0.15
local yOffset, BOOST_POWER, BOOST_COOLDOWN = 3.3, 50, 4
local OG_CATCH_ENABLED = false
local OG_CATCH_ANGLE = 80
local AUTO_BOOST_ENABLED = false
local AUTO_BOOST_FORCE = 80
local autoBoostCanBoost = true
local ANTI_BALL_PHASE_ENABLED = false
local ABP_DETECTION_RADIUS = 50
local ABP_DROP_HEIGHT = 5
local ABP_DETECTION_INTERVAL = 0.3
local AUTO_SIDE_TECH_ENABLED = false
local AST_DETECT_RANGE = 10
local AST_SIDE_ANGLE = 90
local AST_LOCK_ROTATION = true
local BALL_TP_ENABLED = false
local BALL_TP_REACH = 15
local BALL_TP_COOLDOWN = 0.8
local BALL_TP_SCAN_INTERVAL = 0.15
local BALL_TP_COLLECTION_TAG = nil
local BALL_TP_USE_SIZE_HEURISTIC = false
local BALL_TP_DEBUG = false
local BALL_TP_SHRINK_HITBOXES = true
local BALL_TP_SEARCH_FOLDERS = { "Games", "Game", "Field", "Football", "Ball", "Arena", "Stadium", "WorkspaceMap" }
local EXT_REACH_ENABLED = false
local EXT_REACH_DISTANCE = 195
local EXT_REACH_COOLDOWN = 0.05
local EXT_REACH_AGGRESSION = 3
local EXT_REACH_PREDICTION_FRAMES = 12
local EXT_REACH_MULTIPLIER = 2.0
local extReachLastTick = 0
local PREPACKET_ENABLED = false
local PREPACKET_THROW_DETECT_SPEED = 30
local PREPACKET_INTERVAL = 0.12
local prepacketLastTick = 0

-------------------------------------------------
-- TABLE-BASED VARIABLES
-------------------------------------------------
local Keys = {
    PullHold = {Kind = "Mouse", Code = Enum.UserInputType.MouseButton1},
    PullToggle = {Kind = "Key", Code = Enum.KeyCode.P},
    WalkSpeed = {Kind = "Key", Code = Enum.KeyCode.V},
    AutoBoost = {Kind = "Key", Code = Enum.KeyCode.ButtonR1},
    AutoSideTech = {Kind = "Key", Code = Enum.KeyCode.ButtonL1},
    CfSpeed = {Kind = "Key", Code = Enum.KeyCode.ButtonR3}
}

local UI = {
    Walk = {}, Cf = {}, Hit = {}, Tr = {}, Round = {}, Sticky = {}, Og = {},
    Boost = {}, Abp = {}, Ast = {}, Ext = {}, BallTp = {}, Pull = {}, Pre = {}
}

-------------------------------------------------
-- CONFIG SYSTEM
-------------------------------------------------
local CONFIG_FOLDER = "ZernHub_Configs"
local function ensureConfigFolder()
    if not isfolder or not makefolder then return false end
    if not isfolder(CONFIG_FOLDER) then makefolder(CONFIG_FOLDER) end
    return true
end

local function saveConfig(configName)
    if not writefile then return warn("Executor doesn't support writefile") end
    ensureConfigFolder()
    local data = {
        WALK_SPEED_ENABLED = WALK_SPEED_ENABLED, CUSTOM_WALKSPEED = CUSTOM_WALKSPEED,
        CF_SPEED_ENABLED = CF_SPEED_ENABLED, CF_SPEED_BOOST = CF_SPEED_BOOST,
        HITBOX_ENABLED = HITBOX_ENABLED, HITBOX_SIZE = HITBOX_SIZE,
        TR_ENABLED = TR_ENABLED, TR_SIZE = TR_SIZE,
        ROUND_HITBOX_ENABLED = ROUND_HITBOX_ENABLED, ROUND_HITBOX_SIZE = ROUND_HITBOX_SIZE,
        AUTO_STICKY_ENABLED = AUTO_STICKY_ENABLED, balanceRadius = balanceRadius, correctionSpeed = correctionSpeed, BOOST_POWER = BOOST_POWER, yOffset = yOffset,
        OG_CATCH_ENABLED = OG_CATCH_ENABLED, OG_CATCH_ANGLE = OG_CATCH_ANGLE,
        AUTO_BOOST_ENABLED = AUTO_BOOST_ENABLED, AUTO_BOOST_FORCE = AUTO_BOOST_FORCE,
        ANTI_BALL_PHASE_ENABLED = ANTI_BALL_PHASE_ENABLED, ABP_DETECTION_RADIUS = ABP_DETECTION_RADIUS, ABP_DROP_HEIGHT = ABP_DROP_HEIGHT,
        AUTO_SIDE_TECH_ENABLED = AUTO_SIDE_TECH_ENABLED, AST_DETECT_RANGE = AST_DETECT_RANGE,
        EXT_REACH_ENABLED = EXT_REACH_ENABLED, EXT_REACH_DISTANCE = EXT_REACH_DISTANCE, EXT_REACH_AGGRESSION = EXT_REACH_AGGRESSION,
        BALL_TP_ENABLED = BALL_TP_ENABLED, BALL_TP_REACH = BALL_TP_REACH,
        PULL_ENABLED = PULL_ENABLED, magnetSmoothness = magnetSmoothness, pullRadius = pullRadius, burstStrength = burstStrength,
        PREPACKET_ENABLED = PREPACKET_ENABLED, PREPACKET_THROW_DETECT_SPEED = PREPACKET_THROW_DETECT_SPEED, PREPACKET_INTERVAL = PREPACKET_INTERVAL
    }
    local success, encoded = pcall(function() return HttpService:JSONEncode(data) end)
    if success then
        local filePath = CONFIG_FOLDER .. "/" .. configName .. ".json"
        writefile(filePath, encoded)
        return filePath
    end
    return nil
end

local function loadConfig(configName)
    if not readfile or not isfile then return warn("Executor doesn't support readfile") end
    local filePath = CONFIG_FOLDER .. "/" .. configName .. ".json"
    if not isfile(filePath) then return warn("Config not found: " .. filePath) end
    local success, raw = pcall(readfile, filePath)
    if not success or not raw then return end
    local success2, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if success2 and type(data) == "table" then
        WALK_SPEED_ENABLED = data.WALK_SPEED_ENABLED or WALK_SPEED_ENABLED
        CUSTOM_WALKSPEED = data.CUSTOM_WALKSPEED or CUSTOM_WALKSPEED
        CF_SPEED_ENABLED = data.CF_SPEED_ENABLED or CF_SPEED_ENABLED
        CF_SPEED_BOOST = data.CF_SPEED_BOOST or CF_SPEED_BOOST
        HITBOX_ENABLED = data.HITBOX_ENABLED or HITBOX_ENABLED
        HITBOX_SIZE = data.HITBOX_SIZE or HITBOX_SIZE
        TR_ENABLED = data.TR_ENABLED or TR_ENABLED
        TR_SIZE = data.TR_SIZE or TR_SIZE
        ROUND_HITBOX_ENABLED = data.ROUND_HITBOX_ENABLED or ROUND_HITBOX_ENABLED
        ROUND_HITBOX_SIZE = data.ROUND_HITBOX_SIZE or ROUND_HITBOX_SIZE
        AUTO_STICKY_ENABLED = data.AUTO_STICKY_ENABLED or AUTO_STICKY_ENABLED
        balanceRadius = data.balanceRadius or balanceRadius
        correctionSpeed = data.correctionSpeed or correctionSpeed
        BOOST_POWER = data.BOOST_POWER or BOOST_POWER
        yOffset = data.yOffset or yOffset
        OG_CATCH_ENABLED = data.OG_CATCH_ENABLED or OG_CATCH_ENABLED
        OG_CATCH_ANGLE = data.OG_CATCH_ANGLE or OG_CATCH_ANGLE
        AUTO_BOOST_ENABLED = data.AUTO_BOOST_ENABLED or AUTO_BOOST_ENABLED
        AUTO_BOOST_FORCE = data.AUTO_BOOST_FORCE or AUTO_BOOST_FORCE
        ANTI_BALL_PHASE_ENABLED = data.ANTI_BALL_PHASE_ENABLED or ANTI_BALL_PHASE_ENABLED
        ABP_DETECTION_RADIUS = data.ABP_DETECTION_RADIUS or ABP_DETECTION_RADIUS
        ABP_DROP_HEIGHT = data.ABP_DROP_HEIGHT or ABP_DROP_HEIGHT
        AUTO_SIDE_TECH_ENABLED = data.AUTO_SIDE_TECH_ENABLED or AUTO_SIDE_TECH_ENABLED
        AST_DETECT_RANGE = data.AST_DETECT_RANGE or AST_DETECT_RANGE
        EXT_REACH_ENABLED = data.EXT_REACH_ENABLED or EXT_REACH_ENABLED
        EXT_REACH_DISTANCE = data.EXT_REACH_DISTANCE or EXT_REACH_DISTANCE
        EXT_REACH_AGGRESSION = data.EXT_REACH_AGGRESSION or EXT_REACH_AGGRESSION
        BALL_TP_ENABLED = data.BALL_TP_ENABLED or BALL_TP_ENABLED
        BALL_TP_REACH = data.BALL_TP_REACH or BALL_TP_REACH
        PULL_ENABLED = data.PULL_ENABLED or PULL_ENABLED
        magnetSmoothness = data.magnetSmoothness or magnetSmoothness
        pullRadius = data.pullRadius or pullRadius
        burstStrength = data.burstStrength or burstStrength
        PREPACKET_ENABLED = data.PREPACKET_ENABLED or PREPACKET_ENABLED
        PREPACKET_THROW_DETECT_SPEED = data.PREPACKET_THROW_DETECT_SPEED or PREPACKET_THROW_DETECT_SPEED
        PREPACKET_INTERVAL = data.PREPACKET_INTERVAL or PREPACKET_INTERVAL
        if humanoid then humanoid.WalkSpeed = WALK_SPEED_ENABLED and CUSTOM_WALKSPEED or DEFAULT_WALKSPEED end
        return true
    end
    return false
end

local function deleteConfig(configName)
    if delfile and isfile then
        local filePath = CONFIG_FOLDER .. "/" .. configName .. ".json"
        if isfile(filePath) then delfile(filePath); return true end
    end
    return false
end

local function getConfigList()
    local list = {}
    if listfiles and isfolder and isfolder(CONFIG_FOLDER) then
        local ok, files = pcall(listfiles, CONFIG_FOLDER)
        if ok and files then
            for _, f in ipairs(files) do
                local name = f:match("([^/\\]+)%.json$")
                if name then table.insert(list, name) end
            end
        end
    end
    return list
end

-------------------------------------------------
-- OUTLINE REMOVER
-------------------------------------------------
local OUTLINE_KEYWORDS = { "Football", "FootballGrip", "Ball", "Highlight", "SelectionBox" }
local function isOutlineTarget(obj)
    if not (obj:IsA("Highlight") or obj:IsA("SelectionBox")) then return false end
    local nameLower = string.lower(obj.Name)
    local parentLower = obj.Parent and string.lower(obj.Parent.Name) or ""
    for _, keyword in ipairs(OUTLINE_KEYWORDS) do
        local k = string.lower(keyword)
        if string.find(nameLower, k) or string.find(parentLower, k) then return true end
    end
    return false
end
local function removeOutline(obj) if isOutlineTarget(obj) then obj.Enabled = false; obj:Destroy() end end
Workspace.DescendantAdded:Connect(function(descendant) task.defer(removeOutline, descendant) end)
task.spawn(function() for _, desc in ipairs(Workspace:GetDescendants()) do removeOutline(desc) end end)

-------------------------------------------------
-- BALL CACHE
-------------------------------------------------
local cachedBall = nil
local function considerBall(obj) if obj:IsA("BasePart") and obj.Name == "Football" then cachedBall = obj end end
for _, obj in ipairs(Workspace:GetDescendants()) do considerBall(obj); if cachedBall then break end end
Workspace.DescendantAdded:Connect(function(obj) if not cachedBall or not cachedBall.Parent then considerBall(obj) end end)
Workspace.DescendantRemoving:Connect(function(obj) if obj == cachedBall then cachedBall = nil end end)
local function getFootball() if cachedBall and cachedBall.Parent then return cachedBall end return nil end

-------------------------------------------------
-- HELD CHECK
-------------------------------------------------
local function isFootballJoint(obj)
    if not (obj:IsA("Weld") or obj:IsA("Motor6D") or obj:IsA("WeldConstraint")) then return false end
    return (obj.Part0 and obj.Part0.Name == "Football") or (obj.Part1 and obj.Part1.Name == "Football")
end
local magnetHeldCheckBall, magnetHeldCheckTime, magnetHeldCheckResult = nil, 0, false
local function isMagnetBallHeld(ball)
    local now = tick()
    if ball == magnetHeldCheckBall and now - magnetHeldCheckTime < 0.05 then return magnetHeldCheckResult end
    local function finish(result) magnetHeldCheckBall = ball; magnetHeldCheckTime = now; magnetHeldCheckResult = result; return result end
    if not ball or not ball.Parent then return finish(true) end
    for _, child in ipairs(ball:GetDescendants()) do if child:IsA("WeldConstraint") or child:IsA("Weld") or child:IsA("Motor6D") then return finish(true) end end
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if character then
            if ball:IsDescendantOf(character) then return finish(true) end
            for _, desc in ipairs(character:GetDescendants()) do
                if desc.Name == "FootballGrip" then return finish(true) end
                if desc:IsA("WeldConstraint") or desc:IsA("Weld") or desc:IsA("Motor6D") then if desc.Part0 == ball or desc.Part1 == ball then return finish(true) end end
            end
        end
    end
    return finish(false)
end

-------------------------------------------------
-- OG CATCH & AUTO BOOST
-------------------------------------------------
local ogCatchConnections, ogCatchLoopRunning = {}, false
local function ogCatchApplyGrip(joint) if not joint or not OG_CATCH_ENABLED then return end local grip = joint:FindFirstChild("FootballGrip") if grip and (grip:IsA("Motor") or grip:IsA("Motor6D")) then grip.CurrentAngle = OG_CATCH_ANGLE end end
local function ogCatchSetupJoint(joint) if not joint then return end ogCatchApplyGrip(joint) table.insert(ogCatchConnections, joint.ChildAdded:Connect(function(child) if child.Name == "FootballGrip" and OG_CATCH_ENABLED then child.CurrentAngle = OG_CATCH_ANGLE end end)) end
local function ogCatchStart()
    if ogCatchLoopRunning then return end
    ogCatchLoopRunning = true
    task.spawn(function()
        while OG_CATCH_ENABLED do
            local char = LocalPlayer.Character
            if char then
                local leftJoint, rightJoint = char:FindFirstChild("LeftHandJoint"), char:FindFirstChild("RightHandJoint")
                if leftJoint then local grip = leftJoint:FindFirstChild("FootballGrip"); if grip and grip.CurrentAngle ~= OG_CATCH_ANGLE then grip.CurrentAngle = OG_CATCH_ANGLE end end
                if rightJoint then local grip = rightJoint:FindFirstChild("FootballGrip"); if grip and grip.CurrentAngle ~= OG_CATCH_ANGLE then grip.CurrentAngle = OG_CATCH_ANGLE end end
            end
            task.wait(0.05)
        end
        ogCatchLoopRunning = false
    end)
end
local function ogCatchStop() OG_CATCH_ENABLED = false for _, conn in ipairs(ogCatchConnections) do conn:Disconnect() end table.clear(ogCatchConnections) end
local function ogCatchBindCharacter(char) if not OG_CATCH_ENABLED then return end ogCatchSetupJoint(char:WaitForChild("LeftHandJoint", 10)); ogCatchSetupJoint(char:WaitForChild("RightHandJoint", 10)) end

local autoBoostConnections = {}
local function autoBoostClearConnections() for _, conn in ipairs(autoBoostConnections) do conn:Disconnect() end table.clear(autoBoostConnections) end
local function autoBoostSetupChar(char)
    autoBoostClearConnections(); autoBoostCanBoost = true
    local humanoid, root = char:WaitForChild("Humanoid"), char:WaitForChild("HumanoidRootPart")
    table.insert(autoBoostConnections, humanoid.StateChanged:Connect(function(_, newState) if newState == Enum.HumanoidStateType.Landed or newState == Enum.HumanoidStateType.Running then autoBoostCanBoost = true end end))
    table.insert(autoBoostConnections, humanoid.Touched:Connect(function(hit)
        if not AUTO_BOOST_ENABLED or not autoBoostCanBoost then return end
        local otherChar = hit.Parent
        if otherChar and otherChar:FindFirstChild("Humanoid") and otherChar ~= char then
            if hit.Name == "Head" and root.Velocity.Y < -5 then root.Velocity = Vector3.new(root.Velocity.X, AUTO_BOOST_FORCE, root.Velocity.Z); autoBoostCanBoost = false end
        end
    end))
end

-------------------------------------------------
-- BALL TP & EXT REACH
-------------------------------------------------
local ballTpCache, ballTpLastScan = nil, 0
local fireTouchInterest = CAN_FIRE_TOUCH and FIRE_TOUCH_FN or nil

local function ballTpIsExcludedName(nameLower) local bad = { "marker", "decal", "shadow", "trail", "effect", "hitbox", "camera", "spawn", "goal", "net", "ui", "gui" } for i = 1, #bad do if string.find(nameLower, bad[i], 1, true) then return true end end return false end
local function ballTpNameLooksLikeBall(nameLower) if nameLower == "handle" then return true end local good = { "ball", "football", "pigskin", "pumpkin", "rugby", "nfl", "soccer" } for i = 1, #good do if string.find(nameLower, good[i], 1, true) then return true end end return false end
local function ballTpIsRoundishSmallPart(part) if not BALL_TP_USE_SIZE_HEURISTIC then return false end local s = part.Size local mx = math.max(s.X, s.Y, s.Z) local mn = math.min(s.X, s.Y, s.Z) if mx > 3.5 or mn < 0.12 then return false end if mx / math.max(mn, 1e-3) > 2.8 then return false end return true end
local function ballTpIsCandidate(part)
    if not part:IsA("BasePart") then return false end
    local char = LocalPlayer.Character
    if char and part:IsDescendantOf(char) then return false end
    if part:GetAttribute("Football") == true or part:GetAttribute("Ball") == true or part:GetAttribute("IsBall") == true then return true end
    local nameLower = string.lower(part.Name)
    if ballTpIsExcludedName(nameLower) then return false end
    if ballTpNameLooksLikeBall(nameLower) then return true end
    if ballTpIsRoundishSmallPart(part) then return true end
    return false
end
local function ballTpBuildExcludeList() local list = {} for _, plr in ipairs(Players:GetPlayers()) do if plr.Character then table.insert(list, plr.Character) end end return list end
local function ballTpConsider(best, bestDist, part, rootPosition, maxRange) if not ballTpIsCandidate(part) then return best, bestDist end local d = (part.Position - rootPosition).Magnitude if d <= maxRange and d < bestDist then return part, d end return best, bestDist end
local function ballTpConsiderTagged(best, bestDist, part, rootPosition, maxRange) if not part:IsA("BasePart") then return best, bestDist end local char = LocalPlayer.Character if char and part:IsDescendantOf(char) then return best, bestDist end local d = (part.Position - rootPosition).Magnitude if d <= maxRange and d < bestDist then return part, d end return best, bestDist end
local function ballTpFromTag(rootPosition, maxRange) local best, bestDist = nil, math.huge local ok, tagged = pcall(function() return CollectionService:GetTagged(BALL_TP_COLLECTION_TAG) end) if not ok or not tagged then return best end for _, inst in ipairs(tagged) do if inst:IsA("BasePart") then best, bestDist = ballTpConsiderTagged(best, bestDist, inst, rootPosition, maxRange) elseif inst:IsA("Model") then local pp = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true) if pp and pp:IsA("BasePart") then best, bestDist = ballTpConsiderTagged(best, bestDist, pp, rootPosition, maxRange) end end end return best end
local function ballTpFromProximity(rootPosition, maxRange) local best, bestDist = nil, math.huge local params = OverlapParams.new() params.FilterType = Enum.RaycastFilterType.Exclude params.FilterDescendantsInstances = ballTpBuildExcludeList() local ok, parts = pcall(function() return Workspace:GetPartBoundsInRadius(rootPosition, maxRange, params) end) if not ok or not parts then return best end for _, p in ipairs(parts) do best, bestDist = ballTpConsider(best, bestDist, p, rootPosition, maxRange) end return best end
local function ballTpFromFolders(rootPosition, maxRange) local best, bestDist = nil, math.huge for i = 1, #BALL_TP_SEARCH_FOLDERS do local node = Workspace:FindFirstChild(BALL_TP_SEARCH_FOLDERS[i]) if node then for _, inst in ipairs(node:GetDescendants()) do if inst:IsA("BasePart") then best, bestDist = ballTpConsider(best, bestDist, inst, rootPosition, maxRange) end end end end return best end
local function ballTpFindClosest(rootPosition, maxRange)
    if BALL_TP_COLLECTION_TAG and BALL_TP_COLLECTION_TAG ~= "" then local tagged = ballTpFromTag(rootPosition, maxRange) if tagged then return tagged end end
    local fromProx = ballTpFromProximity(rootPosition, maxRange) local fromFold = ballTpFromFolders(rootPosition, maxRange)
    if not fromProx then return fromFold end if not fromFold then return fromProx end
    local dp = (fromProx.Position - rootPosition).Magnitude local df = (fromFold.Position - rootPosition).Magnitude return dp <= df and fromProx or fromFold
end
local function ballTpGetBall(rootPosition) local now = tick() local range = BALL_TP_REACH + 2 if ballTpCache and ballTpCache.Parent then local stillOk = ballTpIsCandidate(ballTpCache) local d = (ballTpCache.Position - rootPosition).Magnitude if stillOk and d <= range + 3 and now - ballTpLastScan < BALL_TP_SCAN_INTERVAL then return ballTpCache end end ballTpLastScan = now ballTpCache = ballTpFindClosest(rootPosition, range) return ballTpCache end
local function ballTpResetOnCatch() local char = LocalPlayer.Character if not char then return end local root = char:FindFirstChild("HumanoidRootPart") if not root then return end root.AssemblyAngularVelocity = Vector3.zero local pos = root.CFrame.Position local look = root.CFrame.LookVector local flat = Vector3.new(look.X, 0, look.Z) if flat.Magnitude > 1e-3 then root.CFrame = CFrame.new(pos, pos + flat.Unit) end end
local function ballTpShrinkHitbox(target) if not BALL_TP_SHRINK_HITBOXES then return end local targetChar = target.Character if not targetChar then return end for _, part in ipairs(targetChar:GetDescendants()) do if part:IsA("BasePart") then part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.3, 0.5, 0.1, 0.1) if part.Name ~= "HumanoidRootPart" and part.Name ~= "Head" then part.CanCollide = false end end end end
local function ballTpHookOther(p) if p == LocalPlayer then return end if p.Character then ballTpShrinkHitbox(p) end p.CharacterAdded:Connect(function() task.wait(0.5); ballTpShrinkHitbox(p) end) end
local ballTpHitboxesHooked = false
local function ballTpStartHitboxHooks() if ballTpHitboxesHooked then return end ballTpHitboxesHooked = true for _, p in ipairs(Players:GetPlayers()) do ballTpHookOther(p) end Players.PlayerAdded:Connect(ballTpHookOther) end
local function ballTpTryCatch()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("LeftHand") or char:FindFirstChild("Right Arm") or char:FindFirstChild("Left Arm")
    if not root or not hand or not hand:IsA("BasePart") then return end
    local ballPart = ballTpGetBall(root.Position)
    if not ballPart then return end
    local assemblyRoot = ballPart:GetRootPart()
    local dist = (root.Position - assemblyRoot.Position).Magnitude
    if dist > BALL_TP_REACH then return end
    task.spawn(function()
        local wasAnchored = assemblyRoot.Anchored
        assemblyRoot.Anchored = true
        assemblyRoot.CFrame = hand.CFrame
        if fireTouchInterest then
            fireTouchInterest(assemblyRoot, hand, 0); task.wait(0.05); fireTouchInterest(assemblyRoot, hand, 1)
        else
            -- Delta fallback: hold longer for server to register
            task.wait(0.12)
        end
        task.delay(0.08, function() if assemblyRoot.Parent then assemblyRoot.Anchored = wasAnchored end end)
        ballTpResetOnCatch()
    end)
end

local function extReachHandPosition() local char = LocalPlayer.Character if not char then return nil, nil end local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm") if hand then return hand, hand.CFrame end local root = char:FindFirstChild("HumanoidRootPart") if root then return root, root.CFrame * CFrame.new(2, 0.5, -2) end return nil, nil end
local function extReachGrabBall(ball) if not ball or not ball:IsA("BasePart") then return end if isMagnetBallHeld(ball) then return end local hand, handCFrame = extReachHandPosition() if not handCFrame then return end ball.CFrame = handCFrame ball.AssemblyLinearVelocity = Vector3.zero ball.AssemblyAngularVelocity = Vector3.zero ball.CanCollide = false end
local function hasBallCached() local char = LocalPlayer.Character if not char then return false end for _, v in ipairs(char:GetDescendants()) do if v:IsA("Weld") or v:IsA("WeldConstraint") then if v.Part1 and v.Part1.Name == "Football" then return true end if v.Part0 and v.Part0.Name == "Football" then return true end end if v:IsA("BasePart") and v.Name == "Football" then return true end end return false end
local function extReachLoop(dt)
    if not EXT_REACH_ENABLED then return end
    local char = LocalPlayer.Character
    if not char or not char.Parent then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root or not root.Parent then return end
    local ball = getFootball()
    if not ball or hasBallCached() then return end
    local dist = (ball.Position - root.Position).Magnitude
    local effectiveReach = EXT_REACH_DISTANCE * EXT_REACH_MULTIPLIER
    if dist <= effectiveReach and not isMagnetBallHeld(ball) then
        local vel = ball.AssemblyLinearVelocity or Vector3.zero
        local intercept = ball.Position + vel * (EXT_REACH_PREDICTION_FRAMES * 0.033)
        local toIntercept = intercept - root.Position
        local flatTo = Vector3.new(toIntercept.X, 0, toIntercept.Z)
        if flatTo.Magnitude > 0.1 then local dir = flatTo.Unit root.AssemblyLinearVelocity = Vector3.new(dir.X * EXT_REACH_AGGRESSION * 40, root.AssemblyLinearVelocity.Y, dir.Z * EXT_REACH_AGGRESSION * 40) end
        if dist <= EXT_REACH_DISTANCE and tick() - extReachLastTick >= EXT_REACH_COOLDOWN then extReachGrabBall(ball); extReachLastTick = tick() end
    end
end

-------------------------------------------------
-- PREPACKET (DELTA-SPECIFIC __namecall HOOK)
-------------------------------------------------
local prepacketFindBall = nil
local prepacketHookActive = false
local prepacketOriginalNamecall = nil
local prepacketRemoteName = "Throw" -- adjust if game uses different remote

local function prepacketIsThrowRemote(remote)
    if typeof(remote) ~= "Instance" then return false end
    if not remote:IsA("RemoteEvent") and not remote:IsA("RemoteFunction") then return false end
    local n = string.lower(remote.Name)
    return n:find("throw") or n:find("kick") or n:find("shoot") or n:find("pass")
end

local function prepacketLoop()
    if not PREPACKET_ENABLED then return end
    local char = LocalPlayer.Character
    if not char or not char.Parent then return end
    local ball = getFootball() or (prepacketFindBall and prepacketFindBall())
    if not ball or not ball.Parent then return end
    if isMagnetBallHeld(ball) then return end
    if tick() - prepacketLastTick < PREPACKET_INTERVAL then return end
    local vel = ball.AssemblyLinearVelocity or Vector3.zero
    if vel.Magnitude >= PREPACKET_THROW_DETECT_SPEED then
        extReachGrabBall(ball)
        prepacketLastTick = tick()
    end
end

-- Delta: hook __namecall so we detect throw remote calls *before* they reach the server
local function prepacketStartDeltaHook()
    if prepacketHookActive then return end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        warn("[Zern Hub] Delta Prepacket: hookmetamethod unavailable, falling back to velocity detect.")
        return
    end
    local ok, hooked = pcall(function()
        local mt = getrawmetatable(game)
        local old
        old = hookmetamethod(game, "__namecall", function(self, ...)
            if getnamecallmethod() == "FireServer" and PREPACKET_ENABLED then
                if prepacketIsThrowRemote(self) then
                    local ball = getFootball() or (prepacketFindBall and prepacketFindBall())
                    if ball and ball.Parent and not isMagnetBallHeld(ball) then
                        -- Grab the ball just before the throw packet is sent
                        if tick() - prepacketLastTick >= PREPACKET_INTERVAL then
                            extReachGrabBall(ball)
                            prepacketLastTick = tick()
                        end
                    end
                end
            end
            return old(self, ...)
        end)
        return old
    end)
    if ok and hooked then
        prepacketOriginalNamecall = hooked
        prepacketHookActive = true
        print("[Zern Hub] Delta Prepacket hook installed.")
    else
        warn("[Zern Hub] Delta Prepacket hook failed.")
    end
end

local function prepacketStopDeltaHook()
    if not prepacketHookActive then return end
    prepacketHookActive = false
    -- Note: we can't easily unhook without the old function; leave the hook in place
    -- but it does nothing when PREPACKET_ENABLED is false.
end

-------------------------------------------------
-- CHARACTER & HITBOX
-------------------------------------------------
local character = LocalPlayer.Character
local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
local humanoid = character and character:FindFirstChildOfClass("Humanoid")
local characterHasBall = false
local characterConnections = {}
local roundHitboxPart, roundHitboxWeld = nil, nil
local stickyReachedHead, stickyLastPull, stickyOnBoostCooldown = false, 0, false

local function disconnectCharacterConnections() for _, connection in ipairs(characterConnections) do connection:Disconnect() end table.clear(characterConnections) end
local function destroyRoundHitbox() if roundHitboxWeld then roundHitboxWeld:Destroy(); roundHitboxWeld = nil end if roundHitboxPart then roundHitboxPart:Destroy(); roundHitboxPart = nil end end
local function createRoundHitbox(char)
    destroyRoundHitbox()
    if not ROUND_HITBOX_ENABLED then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local part = Instance.new("Part")
    part.Name = "RoundHitbox"; part.Shape = Enum.PartType.Ball; part.Size = Vector3.new(ROUND_HITBOX_SIZE, ROUND_HITBOX_SIZE, ROUND_HITBOX_SIZE); part.Transparency = ROUND_HITBOX_TRANSPARENCY; part.Color = Color3.fromRGB(220, 30, 40); part.Material = Enum.Material.ForceField; part.CanCollide = false; part.CanQuery = true; part.CanTouch = true; part.Massless = true; part.Anchored = false; part.CastShadow = false; part.Parent = char
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = hrp; weld.Part1 = part; weld.Parent = part
    part.CFrame = hrp.CFrame
    roundHitboxPart = part; roundHitboxWeld = weld
end
local function updateRoundHitbox() if roundHitboxPart and roundHitboxPart.Parent then roundHitboxPart.Size = Vector3.new(ROUND_HITBOX_SIZE, ROUND_HITBOX_SIZE, ROUND_HITBOX_SIZE); roundHitboxPart.Transparency = ROUND_HITBOX_TRANSPARENCY elseif ROUND_HITBOX_ENABLED and character then createRoundHitbox(character) end end
local function refreshPossession() characterHasBall = false if not character then return end for _, obj in ipairs(character:GetDescendants()) do if isFootballJoint(obj) then characterHasBall = true; return end end end
local function applyGrip(grip) if not grip then return end if not (grip:IsA("Motor") or grip:IsA("Motor6D")) then return end grip.MaxVelocity = 100 grip.DesiredAngle = 80 pcall(function() grip.CurrentAngle = 80 end) end
local function setupFootballGrip(char)
    task.spawn(function()
        local rightHandJoint = char:WaitForChild("RightHandJoint", 10)
        if not rightHandJoint then return end
        local existing = rightHandJoint:FindFirstChild("FootballGrip")
        if existing then applyGrip(existing) end
        table.insert(characterConnections, rightHandJoint.ChildAdded:Connect(function(child) if child.Name == "FootballGrip" then applyGrip(child) end end))
        task.spawn(function() while char.Parent and rightHandJoint.Parent do local grip = rightHandJoint:FindFirstChild("FootballGrip") if grip and (grip.DesiredAngle ~= 80 or (grip.MaxVelocity or 0) < 50) then applyGrip(grip) end task.wait(0.05) end end)
    end)
end
local function bindCharacter(newCharacter)
    disconnectCharacterConnections(); destroyRoundHitbox()
    character = newCharacter; humanoidRootPart = character:WaitForChild("HumanoidRootPart"); humanoid = character:WaitForChild("Humanoid")
    refreshPossession(); stickyReachedHead = false; stickyLastPull = 0
    if humanoid and WALK_SPEED_ENABLED then humanoid.WalkSpeed = CUSTOM_WALKSPEED end
    if humanoid then
        table.insert(characterConnections, humanoid.StateChanged:Connect(function(_, newState) if newState == Enum.HumanoidStateType.Landed then stickyReachedHead = false; stickyLastPull = 0 end end))
        table.insert(characterConnections, humanoid.Died:Connect(function() humanoid = nil; humanoidRootPart = nil; destroyRoundHitbox() end))
    end
    setupFootballGrip(character)
    if OG_CATCH_ENABLED then ogCatchBindCharacter(character) end
    if AUTO_BOOST_ENABLED then autoBoostSetupChar(character) end
    task.defer(function() createRoundHitbox(character) end)
    table.insert(characterConnections, character.DescendantAdded:Connect(function(obj) if isFootballJoint(obj) then characterHasBall = true end end))
    table.insert(characterConnections, character.DescendantRemoving:Connect(function(obj) if isFootballJoint(obj) then task.defer(refreshPossession) end end))
end
if character then bindCharacter(character) end
LocalPlayer.CharacterAdded:Connect(bindCharacter)

-------------------------------------------------
-- HITBOX & TACKLE
-------------------------------------------------
local lastHitboxUpdate, lastTRUpdate = 0, 0
local HITBOX_UPDATE_RATE, TR_UPDATE_RATE = 1.5, 0.4
local hitboxCache = {}
local function resetHitboxes() for _, v in ipairs(Players:GetPlayers()) do if v ~= LocalPlayer then local char = v.Character if char then local hrp = char:FindFirstChild("HumanoidRootPart") if hrp then hrp.Size = DEFAULT_HITBOX_SIZE; hrp.Transparency = 1; hitboxCache[v] = DEFAULT_HITBOX_SIZE end end end end end
local function applyHitboxes()
    if not HITBOX_ENABLED then return end
    local targetSize = Vector3.new(HITBOX_SIZE, HITBOX_SIZE, HITBOX_SIZE)
    for _, v in ipairs(Players:GetPlayers()) do
        if v ~= LocalPlayer then
            local char = v.Character
            if char then local hrp = char:FindFirstChild("HumanoidRootPart") if hrp and hitboxCache[v] ~= targetSize then hrp.Size = targetSize; hrp.Transparency = 1; hrp.CanCollide = true; hitboxCache[v] = targetSize end else hitboxCache[v] = nil end
        end
    end
end
local function applyTackleReach()
    if not TR_ENABLED or not character then return end
    local myName, myId = LocalPlayer.Name, tostring(LocalPlayer.UserId)
    local targetSize = Vector3.new(TR_SIZE, TR_SIZE * 1.5, TR_SIZE)
    for _, folderName in ipairs({"Games", "MiniGames", "ParkMap", "ParkMatchMap"}) do
        local folder = Workspace:FindFirstChild(folderName)
        if folder then
            for _, instance in ipairs(folder:GetChildren()) do
                local rep = instance:FindFirstChild("Replicated")
                if rep then
                    local hitboxes = rep:FindFirstChild("Hitboxes")
                    if hitboxes then
                        for _, part in ipairs(hitboxes:GetChildren()) do
                            if part:IsA("BasePart") and (part.Name == myName or part.Name == myId) then if part.Size ~= targetSize then part.Size = targetSize; part.Transparency = TR_TRANS end end
                        end
                    end
                end
            end
        end
    end
end
Players.PlayerRemoving:Connect(function(player) hitboxCache[player] = nil end)

-------------------------------------------------
-- PULL & STICKY
-------------------------------------------------
local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true
local raycastFilter = {}
local function isBallInAir(ball) if not ball then return false end if ball.AssemblyLinearVelocity.Magnitude <= 8 then return false end raycastFilter[1] = ball; raycastFilter[2] = character raycastParams.FilterDescendantsInstances = raycastFilter return Workspace:Raycast(ball.Position, Vector3.new(0, -4, 0), raycastParams) == nil end
local isPulling, updateAccumulator = false, 0
local function updatePull(stepTime)
    if not PULL_ENABLED or not isPulling then return end
    local hrp, ball = humanoidRootPart, getFootball()
    if not hrp or not hrp.Parent or not ball or characterHasBall then return end
    local distance = (ball.Position - hrp.Position).Magnitude
    if distance > pullRadius or distance < 0.001 then return end
    if not isBallInAir(ball) then return end
    local ballVelocity = ball.AssemblyLinearVelocity; local speed = ballVelocity.Magnitude
    local velocityDirection = speed > 0.001 and (ballVelocity / speed) or Vector3.zero
    local predictionTime = math.clamp(distance / 240, 0.02, 0.10)
    local targetPosition = ball.Position + ballVelocity * predictionTime + velocityDirection * 2 + Vector3.new(0, 1.75, 0)
    local targetDelta = targetPosition - hrp.Position
    if targetDelta.Magnitude <= POSITION_DEADZONE then return end
    local proximity = 1 - math.clamp(targetDelta.Magnitude / BURST_FALLOFF_DISTANCE, 0, 1)
    local smoothProximity = proximity * proximity * (3 - 2 * proximity)
    local response = math.max(magnetSmoothness, 0.001) * 12 + burstStrength * smoothProximity * 0.15
    local alpha = 1 - math.exp(-response * stepTime)
    local desiredStep = targetDelta * alpha
    if desiredStep.Magnitude > MAX_STEP_DISTANCE then desiredStep = desiredStep.Unit * MAX_STEP_DISTANCE end
    local targetCFrame = CFrame.new(hrp.Position + desiredStep) * hrp.CFrame.Rotation
    if character and character.Parent then local currentPivot = character:GetPivot() local rootRelativeToPivot = currentPivot:ToObjectSpace(hrp.CFrame) character:PivotTo(targetCFrame * rootRelativeToPivot:Inverse()) end
end
local function stickyIsInAir() return humanoid and (humanoid:GetState() == Enum.HumanoidStateType.Freefall or humanoid.FloorMaterial == Enum.Material.Air) end
local function stickyIsBeingTackled() if not humanoid then return false end local state = humanoid:GetState() return state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.Physics or humanoid.PlatformStand == true end
local function stickyFindClosestHead() if not humanoidRootPart then return nil end local closestHead = nil local shortestDistance = math.huge for _, player in ipairs(Players:GetPlayers()) do if player ~= LocalPlayer and player.Character then local head = player.Character:FindFirstChild("Head") if head then local dist = (head.Position - humanoidRootPart.Position).Magnitude if dist < balanceRadius and dist < shortestDistance then shortestDistance = dist; closestHead = head end end end end return closestHead end
local function stickyDoHeadBoost(rootPart)
    stickyOnBoostCooldown = true
    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.new(0, BOOST_POWER, 0); bv.MaxForce = Vector3.new(0, 9e9, 0); bv.Parent = rootPart
    task.delay(0.2, function() if bv and bv.Parent then bv:Destroy() end end)
    task.delay(BOOST_COOLDOWN, function() stickyOnBoostCooldown = false end)
end

-------------------------------------------------
-- ANTI BALL & SIDE TECH
-------------------------------------------------
local antiBallPhaseLoopRunning = false
local function antiBallPhaseFindBalls() local balls = {} for _, object in ipairs(Workspace:GetDescendants()) do if object:IsA("BasePart") and object.Parent then local name = object.Name:lower() if name:find("ball") or name:find("sphere") or (object.Shape == Enum.PartType.Ball) then table.insert(balls, object) end end end return balls end
local function antiBallPhaseIsOverBall(ball) if not ball or not ball.Parent or not humanoidRootPart or not humanoidRootPart.Parent then return false end local ballPosition = ball.Position; local playerPosition = humanoidRootPart.Position local horizontalDistance = Vector3.new(playerPosition.X - ballPosition.X, 0, playerPosition.Z - ballPosition.Z).Magnitude local isAbove = playerPosition.Y > ballPosition.Y return horizontalDistance <= ABP_DETECTION_RADIUS and isAbove and (playerPosition.Y - ballPosition.Y) <= ABP_DROP_HEIGHT end
local function antiBallPhaseDropToBall(ball) if not ANTI_BALL_PHASE_ENABLED or not humanoid or not humanoidRootPart then return end humanoid.Jump = false humanoidRootPart.Velocity = Vector3.new(0, -50, 0) task.delay(0.1, function() if humanoidRootPart and humanoidRootPart.Parent then humanoidRootPart.Velocity = Vector3.new(0, 0, 0) end end) end
local function antiBallPhaseStart()
    if antiBallPhaseLoopRunning then return end
    antiBallPhaseLoopRunning = true
    task.spawn(function()
        while ANTI_BALL_PHASE_ENABLED do
            pcall(function()
                if ANTI_BALL_PHASE_ENABLED and humanoid and humanoidRootPart and humanoidRootPart.Parent then
                    for _, ball in ipairs(antiBallPhaseFindBalls()) do if antiBallPhaseIsOverBall(ball) then antiBallPhaseDropToBall(ball); break end end
                end
            end)
            task.wait(ABP_DETECTION_INTERVAL)
        end
        antiBallPhaseLoopRunning = false
    end)
end
local function antiBallPhaseStop() ANTI_BALL_PHASE_ENABLED = false end
local astBall, astLastScan, astSideways, astLockedSideCF = nil, 0, false, nil
local AST_SCAN_INTERVAL = 0.15
local AST_BALL_NAMES = { Football = true, FootballMain = true, Pigskin = true, Ball = true, Handle = true }
local function astIsBallPart(v) if not v or not v:IsA("BasePart") then return false end if AST_BALL_NAMES[v.Name] then return true end local n = string.lower(v.Name) if string.find(n, "football", 1, true) and v.Size.Magnitude > 1 then return true end return false end
local function astScanChildren(parent) if not parent then return nil end for _, v in ipairs(parent:GetChildren()) do if astIsBallPart(v) then return v end if v:IsA("Model") then local b = v:FindFirstChild("Football") or v:FindFirstChild("FootballMain") or v:FindFirstChild("Pigskin") if b and b:IsA("BasePart") then return b end end end return nil end
local function astFindBall()
    if astBall and astBall.Parent then return astBall end
    local n = tick()
    if n - astLastScan < AST_SCAN_INTERVAL then return astBall end
    astLastScan = n
    local b = astScanChildren(Workspace)
    if b then astBall = b; return b end
    local found
    pcall(function() found = Workspace:FindFirstChild("Football", true) or Workspace:FindFirstChild("FootballMain", true) or Workspace:FindFirstChild("Pigskin", true) or game:GetService("ReplicatedStorage"):FindFirstChild("Football", true) end)
    if found and found:IsA("BasePart") then astBall = found; return astBall end
    return nil
end
prepacketFindBall = astFindBall
local function astBuildSideCFrame() if not humanoidRootPart or not humanoidRootPart.Parent then return nil end local baseCF = humanoidRootPart.CFrame local pos = baseCF.Position local look = baseCF.LookVector look = Vector3.new(look.X, 0, look.Z) if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) end look = look.Unit local angle = -math.rad(AST_SIDE_ANGLE) local cosA, sinA = math.cos(angle), math.sin(angle) local newLook = Vector3.new(look.X * cosA - look.Z * sinA, 0, look.X * sinA + look.Z * cosA) return CFrame.lookAt(pos, pos + newLook, Vector3.new(0, 1, 0)) end
local function astApplySideways() if not humanoidRootPart or not humanoidRootPart.Parent or not astLockedSideCF then return end local pos = humanoidRootPart.CFrame.Position local lockedRot = astLockedSideCF - astLockedSideCF.Position humanoidRootPart.CFrame = CFrame.new(pos) * lockedRot end
local function astClearSide() astSideways = false; astLockedSideCF = nil end
Workspace.DescendantRemoving:Connect(function(obj) if obj == astBall then astBall = nil end end)

-------------------------------------------------
-- MAIN LOOPS
-------------------------------------------------
RunService.Heartbeat:Connect(function(dt)
    if humanoid and humanoid.Parent and WALK_SPEED_ENABLED then if humanoid.WalkSpeed ~= CUSTOM_WALKSPEED then humanoid.WalkSpeed = CUSTOM_WALKSPEED end end
    lastHitboxUpdate += dt
    if lastHitboxUpdate >= HITBOX_UPDATE_RATE then lastHitboxUpdate = 0; if HITBOX_ENABLED then applyHitboxes() end end
    lastTRUpdate += dt
    if lastTRUpdate >= TR_UPDATE_RATE then lastTRUpdate = 0; if TR_ENABLED then applyTackleReach() end end
    if AUTO_SIDE_TECH_ENABLED then
        if not character or not character.Parent or not humanoid or not humanoidRootPart or not humanoidRootPart.Parent then if astSideways then astClearSide() end
        elseif humanoid.FloorMaterial ~= Enum.Material.Air then if astSideways then astClearSide() end
        else
            if not astSideways then local b = astFindBall() if b and b.Parent then local dist = (b.Position - humanoidRootPart.Position).Magnitude if dist <= AST_DETECT_RANGE then astSideways = true; astLockedSideCF = astBuildSideCFrame() end end end
            if astSideways then
                local b = astFindBall()
                if not b or not b.Parent then astClearSide()
                else local dist = (b.Position - humanoidRootPart.Position).Magnitude if dist > AST_DETECT_RANGE then astClearSide() elseif AST_LOCK_ROTATION and astLockedSideCF then astApplySideways() end end
            end
        end
    else if astSideways then astClearSide() end end
    if not PULL_ENABLED or not isPulling then updateAccumulator = 0; return end
    updateAccumulator += math.min(dt, 0.1)
    if updateAccumulator >= UPDATE_RATE then local stepTime = math.min(updateAccumulator, UPDATE_RATE * 2); updateAccumulator = 0; updatePull(stepTime) end
end)

RunService.RenderStepped:Connect(function(dt)
    if not (AUTO_STICKY_ENABLED and humanoidRootPart and humanoid) then return end
    if stickyIsInAir() and not stickyIsBeingTackled() and not stickyReachedHead then
        local horizontalSpeed = Vector3.new(humanoidRootPart.AssemblyLinearVelocity.X, 0, humanoidRootPart.AssemblyLinearVelocity.Z).Magnitude
        if horizontalSpeed <= 45 then
            local nowTick = tick()
            if nowTick - stickyLastPull >= pullCooldown then
                local head = stickyFindClosestHead()
                if head then
                    local flatDist = (Vector3.new(head.Position.X, 0, head.Position.Z) - Vector3.new(humanoidRootPart.Position.X, 0, humanoidRootPart.Position.Z)).Magnitude
                    if flatDist >= 0.5 then
                        local verticalDiff = humanoidRootPart.Position.Y - head.Position.Y
                        if verticalDiff >= verticalRangeMin and verticalDiff <= verticalRangeMax then
                            local offsetX = (math.random() - 0.5) * randomOffset
                            local offsetZ = (math.random() - 0.5) * randomOffset
                            local targetPos = Vector3.new(head.Position.X + offsetX, head.Position.Y + yOffset, head.Position.Z + offsetZ)
                            if (humanoidRootPart.Position - targetPos).Magnitude < 0.65 then stickyReachedHead = true; if not stickyOnBoostCooldown then stickyDoHeadBoost(humanoidRootPart) end
                            else local alpha = math.clamp(correctionSpeed * dt, 0, 0.65) local smoothPos = humanoidRootPart.Position:Lerp(targetPos, alpha) humanoidRootPart.CFrame = CFrame.new(smoothPos, smoothPos + humanoidRootPart.CFrame.LookVector) end
                        end
                    end
                end
            end
        end
    end
end)

RunService.Stepped:Connect(function()
    if not CF_SPEED_ENABLED or not humanoid or not humanoidRootPart or not humanoidRootPart.Parent then return end
    local moveDir = humanoid.MoveDirection
    if moveDir.X == 0 and moveDir.Z == 0 then return end
    humanoidRootPart.CFrame = humanoidRootPart.CFrame + (moveDir * (CF_SPEED_BOOST / 65))
end)

RunService.Heartbeat:Connect(function()
    if not BALL_TP_ENABLED or not humanoidRootPart or not humanoidRootPart.Parent or characterHasBall then return end
    ballTpTryCatch()
end)

RunService.Heartbeat:Connect(function(dt)
    extReachLoop(dt)
    prepacketLoop()
end)

-------------------------------------------------
-- GUI (ICE BLUE THEME + ELVES + SANTA)
-------------------------------------------------
pcall(function() if PlayerGui:FindFirstChild("Zern Hub") then PlayerGui["Zern Hub"]:Destroy() end end)

local mainGui = Instance.new("ScreenGui")
mainGui.Name = "Zern Hub"
mainGui.ResetOnSpawn = false
mainGui.IgnoreGuiInset = true
mainGui.Parent = PlayerGui

local BG        = Color3.fromRGB(15, 25, 40)
local CARD      = Color3.fromRGB(25, 45, 65)
local CARD_HI   = Color3.fromRGB(35, 60, 85)
local ACCENT    = Color3.fromRGB(200, 30, 40)
local GOLD      = Color3.fromRGB(255, 255, 255)
local TEXT      = Color3.fromRGB(220, 235, 255)
local DIM       = Color3.fromRGB(130, 160, 190)
local BORDER    = Color3.fromRGB(100, 150, 200)
local BTN_OFF   = Color3.fromRGB(25, 50, 75)

local function corner(obj, r) Instance.new("UICorner", obj).CornerRadius = UDim.new(0, r or 10) end
local function stroke(obj, color, thickness) local s = Instance.new("UIStroke") s.Color = color or BORDER s.Thickness = thickness or 1 s.Parent = obj return s end

local panel = Instance.new("Frame")
panel.Name = "ZernPanel"
panel.Size = UDim2.fromOffset(310, 530)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = BG
panel.BorderSizePixel = 0
panel.ClipsDescendants = true
panel.Parent = mainGui
corner(panel, 16)
stroke(panel, GOLD, 2)

panel.BackgroundTransparency = 1
local bootTween = game:GetService("TweenService"):Create(panel, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {BackgroundTransparency = 0})
panel.Size = UDim2.fromOffset(240, 420)
local sizeTween = game:GetService("TweenService"):Create(panel, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(310, 530)})
bootTween:Play()
sizeTween:Play()

local bgFrame = Instance.new("Frame")
bgFrame.Size = UDim2.new(1, 0, 1, 0)
bgFrame.BackgroundTransparency = 1
bgFrame.ClipsDescendants = true
bgFrame.ZIndex = 1
bgFrame.Parent = panel

local elf1 = Instance.new("TextLabel"); elf1.Size = UDim2.fromOffset(40, 40); elf1.Position = UDim2.fromScale(0.1, 0.7); elf1.BackgroundTransparency = 1; elf1.Text = "🧝‍♂️"; elf1.TextSize = 24; elf1.Rotation = -15; elf1.ZIndex = 1; elf1.Parent = bgFrame
local elf2 = Instance.new("TextLabel"); elf2.Size = UDim2.fromOffset(40, 40); elf2.Position = UDim2.fromScale(0.8, 0.4); elf2.BackgroundTransparency = 1; elf2.Text = "🧝‍♀️"; elf2.TextSize = 24; elf2.Rotation = 15; elf2.ZIndex = 1; elf2.Parent = bgFrame
local elf3 = Instance.new("TextLabel"); elf3.Size = UDim2.fromOffset(40, 40); elf3.Position = UDim2.fromScale(0.4, 0.85); elf3.BackgroundTransparency = 1; elf3.Text = "🧝"; elf3.TextSize = 24; elf3.Rotation = 5; elf3.ZIndex = 1; elf3.Parent = bgFrame
local elf4 = Instance.new("TextLabel"); elf4.Size = UDim2.fromOffset(40, 40); elf4.Position = UDim2.fromScale(0.6, 0.25); elf4.BackgroundTransparency = 1; elf4.Text = "🧝‍♂️"; elf4.TextSize = 24; elf4.Rotation = 20; elf4.ZIndex = 1; elf4.Parent = bgFrame

task.spawn(function()
    while bgFrame.Parent do
        local t = tick()
        elf1.Position = UDim2.new(0.1, 0, 0.7, math.sin(t * 2) * 15)
        elf2.Position = UDim2.new(0.8, 0, 0.4, math.cos(t * 2.2) * 15)
        elf3.Position = UDim2.new(0.4, 0, 0.85, math.sin(t * 1.8) * 12)
        elf4.Position = UDim2.new(0.6, 0, 0.25, math.cos(t * 2.5) * 12)
        task.wait(0.03)
    end
end)

local snowflakes = {}
for i = 1, 20 do
    local snow = Instance.new("TextLabel")
    snow.Size = UDim2.fromOffset(15, 15); snow.BackgroundTransparency = 1; snow.Text = "❄"; snow.TextColor3 = Color3.fromRGB(255, 255, 255)
    snow.TextTransparency = math.random(30, 70) / 100; snow.TextSize = math.random(10, 18)
    snow.Position = UDim2.new(math.random(), 0, math.random() - 1, 0); snow.ZIndex = 1; snow.Parent = bgFrame
    table.insert(snowflakes, {gui = snow, speed = math.random(20, 50) / 1000, xWobble = math.random(1, 5) / 100})
end
game:GetService("RunService").RenderStepped:Connect(function()
    if not panel.Parent then return end
    for _, flake in ipairs(snowflakes) do
        local p = flake.gui.Position
        local newY = p.Y.Scale + flake.speed
        local newX = p.X.Scale + math.sin(tick() * 2 + p.Y.Scale * 10) * flake.xWobble * 0.1
        if newY > 1 then newY = -0.1; newX = math.random() end
        flake.gui.Position = UDim2.new(newX, 0, newY, 0)
    end
end)

local header = Instance.new("Frame")
header.Name = "Header"; header.Size = UDim2.new(1, 0, 0, 55); header.BackgroundColor3 = Color3.fromRGB(25, 60, 100); header.BorderSizePixel = 0; header.ZIndex = 2; header.Parent = panel
corner(header, 16)
local headerFix = Instance.new("Frame")
headerFix.Size = UDim2.new(1, 0, 0, 16); headerFix.Position = UDim2.new(0, 0, 1, -16); headerFix.BackgroundColor3 = Color3.fromRGB(25, 60, 100); headerFix.BorderSizePixel = 0; headerFix.ZIndex = 2; headerFix.Parent = header
local stripe = Instance.new("Frame")
stripe.Size = UDim2.new(1, 0, 0, 3); stripe.Position = UDim2.new(0, 0, 1, -3); stripe.BackgroundColor3 = GOLD; stripe.BorderSizePixel = 0; stripe.ZIndex = 3; stripe.Parent = header

local santaBg = Instance.new("TextLabel")
santaBg.Size = UDim2.fromOffset(40, 40); santaBg.Position = UDim2.new(1, -90, 0, 5); santaBg.BackgroundTransparency = 1; santaBg.Text = "🎅"; santaBg.TextSize = 32; santaBg.TextTransparency = 0.4; santaBg.Rotation = -10; santaBg.ZIndex = 2; santaBg.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -24, 0, 28); title.Position = UDim2.fromOffset(16, 8); title.BackgroundTransparency = 1; title.Text = "❄ ZERN HUB ❄"; title.TextColor3 = GOLD; title.Font = Enum.Font.GothamBlack; title.TextSize = 19; title.TextXAlignment = Enum.TextXAlignment.Left; title.ZIndex = 3; title.Parent = header
local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -24, 0, 14); subtitle.Position = UDim2.fromOffset(16, 34); subtitle.BackgroundTransparency = 1; subtitle.Text = "made by zern  •  Delta/Solara"; subtitle.TextColor3 = Color3.fromRGB(200, 230, 255); subtitle.Font = Enum.Font.Gotham; subtitle.TextSize = 10; subtitle.TextXAlignment = Enum.TextXAlignment.Left; subtitle.ZIndex = 3; subtitle.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(26, 26); closeBtn.Position = UDim2.new(1, -34, 0, 14); closeBtn.BackgroundColor3 = Color3.fromRGB(120, 20, 25); closeBtn.Text = "✕"; closeBtn.TextColor3 = GOLD; closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 14; closeBtn.AutoButtonColor = false; closeBtn.ZIndex = 3; closeBtn.Parent = header
corner(closeBtn, 8)
closeBtn.MouseButton1Click:Connect(function() mainGui.Enabled = false end)

local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"; tabBar.Size = UDim2.new(1, 0, 0, 34); tabBar.Position = UDim2.fromOffset(0, 55); tabBar.BackgroundColor3 = Color3.fromRGB(15, 35, 55); tabBar.BorderSizePixel = 0; tabBar.ZIndex = 2; tabBar.Parent = panel

local tabList = Instance.new("UIListLayout")
tabList.FillDirection = Enum.FillDirection.Horizontal; tabList.Padding = UDim.new(0, 1); tabList.HorizontalAlignment = Enum.HorizontalAlignment.Center; tabList.VerticalAlignment = Enum.VerticalAlignment.Center; tabList.SortOrder = Enum.SortOrder.LayoutOrder; tabList.Parent = tabBar
local tabPad = Instance.new("UIPadding")
tabPad.PaddingLeft = UDim.new(0, 4); tabPad.PaddingRight = UDim.new(0, 4); tabPad.Parent = tabBar

local content = Instance.new("ScrollingFrame")
content.Name = "Content"; content.Size = UDim2.new(1, 0, 1, -89); content.Position = UDim2.fromOffset(0, 89); content.BackgroundTransparency = 1; content.BorderSizePixel = 0; content.ScrollBarThickness = 2; content.ScrollBarImageColor3 = GOLD; content.AutomaticCanvasSize = Enum.AutomaticSize.Y; content.CanvasSize = UDim2.new(0, 0, 0, 0); content.ZIndex = 2; content.Parent = panel
local contentPad = Instance.new("UIPadding")
contentPad.PaddingTop = UDim.new(0, 8); contentPad.PaddingBottom = UDim.new(0, 12); contentPad.PaddingLeft = UDim.new(0, 10); contentPad.PaddingRight = UDim.new(0, 10); contentPad.Parent = content
local contentList = Instance.new("UIListLayout")
contentList.Padding = UDim.new(0, 6); contentList.SortOrder = Enum.SortOrder.LayoutOrder; contentList.Parent = content

local tabs = {}
local activeTab = nil
local tabOrder = 0

local function makeTab(name, icon)
    tabOrder += 1
    local btn = Instance.new("TextButton")
    btn.LayoutOrder = tabOrder; btn.Size = UDim2.new(1/4 - 0.02, 0, 0, 26); btn.BackgroundColor3 = BTN_OFF; btn.Text = icon or name; btn.TextColor3 = DIM; btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.AutoButtonColor = false; btn.ZIndex = 2; btn.Parent = tabBar
    corner(btn, 6)
    local container = Instance.new("Frame")
    container.Name = "Tab_" .. name; container.Size = UDim2.new(1, 0, 0, 0); container.BackgroundTransparency = 1; container.Visible = false; container.ZIndex = 2; container.AutomaticSize = Enum.AutomaticSize.Y; container.Parent = content
    local cList = Instance.new("UIListLayout")
    cList.Padding = UDim.new(0, 6); cList.SortOrder = Enum.SortOrder.LayoutOrder; cList.Parent = container
    local tab = { name = name, button = btn, container = container, order = 0 }
    tabs[name] = tab
    btn.MouseButton1Click:Connect(function()
        for _, t in pairs(tabs) do t.container.Visible = false; t.button.BackgroundColor3 = BTN_OFF; t.button.TextColor3 = DIM end
        tab.container.Visible = true; tab.button.BackgroundColor3 = ACCENT; tab.button.TextColor3 = Color3.fromRGB(255, 255, 255); activeTab = tab
    end)
    return tab
end

local function makeSection(tab, text)
    tab.order = (tab.order or 0) + 1
    local wrapper = Instance.new("Frame")
    wrapper.LayoutOrder = tab.order; wrapper.Size = UDim2.new(1, 0, 0, 32); wrapper.BackgroundColor3 = CARD; wrapper.BorderSizePixel = 0; wrapper.ClipsDescendants = true; wrapper.AutomaticSize = Enum.AutomaticSize.Y; wrapper.ZIndex = 2; wrapper.Parent = tab.container
    corner(wrapper, 8)
    stroke(wrapper, BORDER)
    local wrapperList = Instance.new("UIListLayout")
    wrapperList.SortOrder = Enum.SortOrder.LayoutOrder; wrapperList.Parent = wrapper
    local head = Instance.new("TextButton")
    head.LayoutOrder = 1; head.Size = UDim2.new(1, 0, 0, 32); head.BackgroundTransparency = 1; head.Text = ""; head.AutoButtonColor = false; head.ZIndex = 2; head.Parent = wrapper
    local chevron = Instance.new("TextLabel")
    chevron.Size = UDim2.fromOffset(20, 32); chevron.Position = UDim2.fromOffset(8, 0); chevron.BackgroundTransparency = 1; chevron.Text = "▸"; chevron.TextColor3 = GOLD; chevron.Font = Enum.Font.GothamBold; chevron.TextSize = 14; chevron.ZIndex = 2; chevron.Parent = head
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -36, 0, 32); lbl.Position = UDim2.fromOffset(28, 0); lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.TextColor3 = GOLD; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 2; lbl.Parent = head
    local body = Instance.new("Frame")
    body.LayoutOrder = 2; body.Size = UDim2.new(1, -12, 0, 0); body.Position = UDim2.fromOffset(6, 32); body.BackgroundTransparency = 1; body.ClipsDescendants = true; body.Visible = false; body.AutomaticSize = Enum.AutomaticSize.Y; body.ZIndex = 2; body.Parent = wrapper
    local bodyList = Instance.new("UIListLayout")
    bodyList.Padding = UDim.new(0, 4); bodyList.SortOrder = Enum.SortOrder.LayoutOrder; bodyList.Parent = body
    local bodyPad = Instance.new("UIPadding")
    bodyPad.PaddingBottom = UDim.new(0, 6); bodyPad.Parent = body
    local expanded = false
    head.MouseButton1Click:Connect(function() expanded = not expanded; body.Visible = expanded; if expanded then chevron.Text = "▾" else chevron.Text = "▸" end end)
    return body
end

local function makeRow(parent, name, default, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34); row.BackgroundColor3 = CARD_HI; row.BorderSizePixel = 0; row.ZIndex = 2; row.Parent = parent
    corner(row, 6)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.65, 0, 1, 0); lbl.Position = UDim2.fromOffset(10, 0); lbl.BackgroundTransparency = 1; lbl.Text = name; lbl.TextColor3 = TEXT; lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 2; lbl.Parent = row
    local on = default
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(50, 22); btn.Position = UDim2.new(1, -58, 0.5, -11); btn.BackgroundColor3 = on and ACCENT or BTN_OFF; btn.Text = on and "ON" or "OFF"; btn.TextColor3 = on and Color3.fromRGB(255,255,255) or DIM; btn.Font = Enum.Font.GothamBold; btn.TextSize = 10; btn.AutoButtonColor = false; btn.ZIndex = 2; btn.Parent = row
    corner(btn, 6)
    local function setState(state)
        on = state; btn.Text = on and "ON" or "OFF"; btn.BackgroundColor3 = on and ACCENT or BTN_OFF; btn.TextColor3 = on and Color3.fromRGB(255,255,255) or DIM; callback(on)
    end
    btn.MouseButton1Click:Connect(function() setState(not on) end)
    return { set = setState, get = function() return on end }
end

local function makeInput(parent, name, default, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34); row.BackgroundColor3 = CARD_HI; row.BorderSizePixel = 0; row.ZIndex = 2; row.Parent = parent
    corner(row, 6)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.55, 0, 1, 0); lbl.Position = UDim2.fromOffset(10, 0); lbl.BackgroundTransparency = 1; lbl.Text = name; lbl.TextColor3 = TEXT; lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 2; lbl.Parent = row
    local box = Instance.new("TextBox")
    box.Size = UDim2.fromOffset(70, 22); box.Position = UDim2.new(1, -80, 0.5, -11); box.BackgroundColor3 = Color3.fromRGB(10, 25, 40); box.Text = tostring(default); box.TextColor3 = TEXT; box.Font = Enum.Font.GothamMedium; box.TextSize = 11; box.ClearTextOnFocus = false; box.ZIndex = 2; box.Parent = row
    corner(box, 6)
    stroke(box, BORDER)
    box.FocusLost:Connect(function() local n = tonumber(box.Text) if n then callback(n); box.Text = tostring(n) else box.Text = tostring(default) end end)
end

local function makeKeybind(parent, name, getName)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34); row.BackgroundColor3 = CARD_HI; row.BorderSizePixel = 0; row.ZIndex = 2; row.Parent = parent
    corner(row, 6)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.5, 0, 1, 0); lbl.Position = UDim2.fromOffset(10, 0); lbl.BackgroundTransparency = 1; lbl.Text = name; lbl.TextColor3 = TEXT; lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 2; lbl.Parent = row
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(80, 22); btn.Position = UDim2.new(1, -90, 0.5, -11); btn.BackgroundColor3 = Color3.fromRGB(10, 25, 40); btn.Text = getName(); btn.TextColor3 = GOLD; btn.Font = Enum.Font.GothamBold; btn.TextSize = 10; btn.AutoButtonColor = false; btn.ZIndex = 2; btn.Parent = row
    corner(btn, 6)
    stroke(btn, BORDER)
    return btn
end

local tabLoop    = makeTab("LOOP", "Loop")
local tabHitbox  = makeTab("HITBOX", "Hitbox")
local tabCatch   = makeTab("CATCHING", "Catching")
local tabMisc    = makeTab("MISC", "Misc 🎅")

-- LOOP TAB
local sWalk = makeSection(tabLoop, "🦌 WalkSpeed")
UI.Walk.Toggle = makeRow(sWalk, "WalkSpeed", true, function(v) WALK_SPEED_ENABLED = v if humanoid then humanoid.WalkSpeed = v and CUSTOM_WALKSPEED or DEFAULT_WALKSPEED end end)
UI.Walk.Key = makeKeybind(sWalk, "Toggle Key", function() return tostring(Keys.WalkSpeed.Code):gsub("Enum.KeyCode.", "") end)
makeInput(sWalk, "Speed Value", CUSTOM_WALKSPEED, function(v) CUSTOM_WALKSPEED = v if humanoid and WALK_SPEED_ENABLED then humanoid.WalkSpeed = v end end)

local sCf = makeSection(tabLoop, "⚡ CFrame Speed")
UI.Cf.Toggle = makeRow(sCf, "CFrame Speed", false, function(v) CF_SPEED_ENABLED = v end)
UI.Cf.Key = makeKeybind(sCf, "Toggle Key", function() if Keys.CfSpeed.Kind == "Mouse" then return Keys.CfSpeed.Code == Enum.UserInputType.MouseButton1 and "M1" or "M2" end local n = tostring(Keys.CfSpeed.Code):gsub("Enum.KeyCode.", "") if n == "ButtonR3" then return "R3" end return n end)
makeInput(sCf, "Speed Boost", CF_SPEED_BOOST, function(v) CF_SPEED_BOOST = math.clamp(v, 0, 100) end)

-- HITBOX TAB
local sHit = makeSection(tabHitbox, "❄ Hitbox Expand")
UI.Hit.Toggle = makeRow(sHit, "Hitbox Expand", true, function(v) HITBOX_ENABLED = v if not v then resetHitboxes() end end)
makeInput(sHit, "Hitbox Size", HITBOX_SIZE, function(v) HITBOX_SIZE = math.clamp(v, 1, 15) end)

local sTr = makeSection(tabHitbox, "🥊 Tackle Reach")
UI.Tr.Toggle = makeRow(sTr, "Tackle Reach", true, function(v) TR_ENABLED = v end)
makeInput(sTr, "TR Size", TR_SIZE, function(v) TR_SIZE = math.clamp(v, 1, 20) end)

local sRound = makeSection(tabHitbox, "⛄ Round Hitbox")
UI.Round.Toggle = makeRow(sRound, "Round Hitbox", true, function(v) ROUND_HITBOX_ENABLED = v if v and character then createRoundHitbox(character) else destroyRoundHitbox() end end)
makeInput(sRound, "Round Size", ROUND_HITBOX_SIZE, function(v) ROUND_HITBOX_SIZE = math.clamp(v, 2, 20) updateRoundHitbox() end)

-- CATCHING TAB
local sSticky = makeSection(tabCatch, "🔔 Auto Sticky")
UI.Sticky.Toggle = makeRow(sSticky, "Auto Sticky", false, function(v) AUTO_STICKY_ENABLED = v end)
makeInput(sSticky, "Balance Radius", balanceRadius, function(v) balanceRadius = math.clamp(v, 2, 15) end)
makeInput(sSticky, "Correction Speed", correctionSpeed, function(v) correctionSpeed = math.clamp(v, 0.5, 15) end)
makeInput(sSticky, "Boost Power", BOOST_POWER, function(v) BOOST_POWER = math.clamp(v, 0, 200) end)
makeInput(sSticky, "Y Offset", yOffset, function(v) yOffset = math.clamp(v, -5, 15) end)

local sOg = makeSection(tabCatch, "🧤 OG Catch")
UI.Og.Toggle = makeRow(sOg, "OG Catch", false, function(v) OG_CATCH_ENABLED = v if v then ogCatchStart(); if character then ogCatchBindCharacter(character) end else ogCatchStop() end end)
makeInput(sOg, "Grip Angle", OG_CATCH_ANGLE, function(v) OG_CATCH_ANGLE = math.clamp(v, 0, 180) end)

local sBoost = makeSection(tabCatch, "🚀 Auto Boost")
UI.Boost.Toggle = makeRow(sBoost, "Auto Boost", false, function(v) AUTO_BOOST_ENABLED = v if v and character then autoBoostSetupChar(character) elseif not v then autoBoostClearConnections() end end)
UI.Boost.Key = makeKeybind(sBoost, "Toggle Key", function() if Keys.AutoBoost.Kind == "Mouse" then return Keys.AutoBoost.Code == Enum.UserInputType.MouseButton1 and "M1" or "M2" end local n = tostring(Keys.AutoBoost.Code):gsub("Enum.KeyCode.", "") if n == "ButtonR1" then return "RB" end if n == "ButtonL1" then return "LB" end return n end)
makeInput(sBoost, "Boost Force", AUTO_BOOST_FORCE, function(v) AUTO_BOOST_FORCE = math.clamp(v, 30, 300) end)

local sAbp = makeSection(tabCatch, "🛡 Anti Ball Phase")
UI.Abp.Toggle = makeRow(sAbp, "Anti Ball Phase", false, function(v) ANTI_BALL_PHASE_ENABLED = v if v then antiBallPhaseStart() else antiBallPhaseStop() end end)
makeInput(sAbp, "Detection Radius", ABP_DETECTION_RADIUS, function(v) ABP_DETECTION_RADIUS = math.clamp(v, 5, 200) end)
makeInput(sAbp, "Drop Height", ABP_DROP_HEIGHT, function(v) ABP_DROP_HEIGHT = math.clamp(v, 1, 50) end)

local sAst = makeSection(tabCatch, "🌀 Auto Side-Tech")
UI.Ast.Toggle = makeRow(sAst, "Auto Side-Tech", false, function(v) AUTO_SIDE_TECH_ENABLED = v if not v then astClearSide() end end)
UI.Ast.Key = makeKeybind(sAst, "Toggle Key", function() if Keys.AutoSideTech.Kind == "Mouse" then return Keys.AutoSideTech.Code == Enum.UserInputType.MouseButton1 and "M1" or "M2" end local n = tostring(Keys.AutoSideTech.Code):gsub("Enum.KeyCode.", "") if n == "ButtonR1" then return "RB" end if n == "ButtonL1" then return "LB" end return n end)
makeInput(sAst, "Snap Range", AST_DETECT_RANGE, function(v) AST_DETECT_RANGE = math.clamp(v, 1, 100) end)

local sExt = makeSection(tabCatch, "🎯 Extended Reach")
UI.Ext.Toggle = makeRow(sExt, "Extended Reach", false, function(v) EXT_REACH_ENABLED = v end)
makeInput(sExt, "Reach Distance", EXT_REACH_DISTANCE, function(v) EXT_REACH_DISTANCE = math.clamp(v, 10, 500) end)
makeInput(sExt, "Aggression", EXT_REACH_AGGRESSION, function(v) EXT_REACH_AGGRESSION = math.clamp(v, 1, 10) end)

local sBallTp = makeSection(tabCatch, "🏈 Ball TP")
UI.BallTp.Toggle = makeRow(sBallTp, "Ball TP", false, function(v)
    if v and IS_SOLARA then
        warn("[Zern Hub] Ball TP is disabled on Solara.")
        UI.BallTp.Toggle.set(false)
        return
    end
    if v and not fireTouchInterest then
        warn("[Zern Hub] Ball TP: firetouchinterest unavailable — using CFrame-only mode (may be less reliable).")
    end
    BALL_TP_ENABLED = v
    if v then ballTpStartHitboxHooks() end
end)
makeInput(sBallTp, "Reach", BALL_TP_REACH, function(v) BALL_TP_REACH = math.clamp(v, 1, 100) end)

local sPull = makeSection(tabCatch, "🎁 Pull Vector")
UI.Pull.Toggle = makeRow(sPull, "Pull Vector", true, function(v) PULL_ENABLED = v end)
UI.Pull.Hold = makeKeybind(sPull, "Hold Key", function() if Keys.PullHold.Kind == "Mouse" then return Keys.PullHold.Code == Enum.UserInputType.MouseButton1 and "M1" or "M2" end return tostring(Keys.PullHold.Code):gsub("Enum.KeyCode.", "") end)
UI.Pull.Key = makeKeybind(sPull, "Toggle Key", function() return tostring(Keys.PullToggle.Code):gsub("Enum.KeyCode.", "") end)
makeInput(sPull, "Smoothness", magnetSmoothness, function(v) magnetSmoothness = math.clamp(v, MIN_SMOOTHNESS, MAX_SMOOTHNESS) end)
makeInput(sPull, "Radius", pullRadius, function(v) pullRadius = math.clamp(v, MIN_RADIUS, MAX_RADIUS) end)
makeInput(sPull, "Strength", burstStrength, function(v) burstStrength = math.clamp(v, MIN_BURST, MAX_BURST) end)

-- MISC TAB
local sMisc = makeSection(tabMisc, "🎅 Misc")
local miscLbl = Instance.new("TextLabel")
miscLbl.Size = UDim2.new(1, 0, 0, 26); miscLbl.BackgroundTransparency = 1; miscLbl.Text = "RightShift — hide / show hub"; miscLbl.TextColor3 = DIM; miscLbl.Font = Enum.Font.GothamMedium; miscLbl.TextSize = 11; miscLbl.ZIndex = 2; miscLbl.Parent = sMisc
local miscLbl2 = Instance.new("TextLabel")
miscLbl2.Size = UDim2.new(1, 0, 0, 26); miscLbl2.BackgroundTransparency = 1; miscLbl2.Text = "Drag header to move"; miscLbl2.TextColor3 = DIM; miscLbl2.Font = Enum.Font.GothamMedium; miscLbl2.TextSize = 11; miscLbl2.ZIndex = 2; miscLbl2.Parent = sMisc

local sPre = makeSection(tabMisc, "⚡ Prepacket Latency")
UI.Pre.Toggle = makeRow(sPre, "Prepacket Latency", false, function(v)
    if v and IS_SOLARA then
        warn("[Zern Hub] Prepacket is disabled on Solara due to missing internal hooks.")
        PREPACKET_ENABLED = false
        task.defer(function() UI.Pre.Toggle.set(false) end)
        return
    end
    PREPACKET_ENABLED = v
    if v and IS_DELTA then
        -- Install Delta-specific __namecall hook for throw detection
        prepacketStartDeltaHook()
    end
end)
makeInput(sPre, "Throw Detect Speed", PREPACKET_THROW_DETECT_SPEED, function(v) PREPACKET_THROW_DETECT_SPEED = math.clamp(v, 5, 200) end)
makeInput(sPre, "Interval", PREPACKET_INTERVAL, function(v) PREPACKET_INTERVAL = math.clamp(v, 0.02, 1) end)

-- CONFIG SECTION
local sConfig = makeSection(tabMisc, "💾 Config")
local configStatus = Instance.new("TextLabel")
configStatus.Size = UDim2.new(1, 0, 0, 20); configStatus.BackgroundTransparency = 1; configStatus.Text = writefile and ("Folder: " .. CONFIG_FOLDER) or "File IO not supported."; configStatus.TextColor3 = DIM; configStatus.Font = Enum.Font.Gotham; configStatus.TextSize = 10; configStatus.TextXAlignment = Enum.TextXAlignment.Left; configStatus.ZIndex = 2; configStatus.Parent = sConfig

local configNameBox = Instance.new("TextBox")
configNameBox.Size = UDim2.new(1, 0, 0, 30); configNameBox.BackgroundColor3 = Color3.fromRGB(10, 25, 40); configNameBox.Text = "MyConfig"; configNameBox.PlaceholderText = "Config name..."; configNameBox.PlaceholderColor3 = DIM; configNameBox.TextColor3 = TEXT; configNameBox.Font = Enum.Font.GothamMedium; configNameBox.TextSize = 11; configNameBox.ClearTextOnFocus = false; configNameBox.ZIndex = 2; configNameBox.Parent = sConfig
corner(configNameBox, 6)
stroke(configNameBox, BORDER)

local configSearchBox = Instance.new("TextBox")
configSearchBox.Size = UDim2.new(1, 0, 0, 30); configSearchBox.BackgroundColor3 = Color3.fromRGB(10, 25, 40); configSearchBox.Text = ""; configSearchBox.PlaceholderText = "Search configs..."; configSearchBox.PlaceholderColor3 = DIM; configSearchBox.TextColor3 = TEXT; configSearchBox.Font = Enum.Font.GothamMedium; configSearchBox.TextSize = 11; configSearchBox.ClearTextOnFocus = false; configSearchBox.ZIndex = 2; configSearchBox.Parent = sConfig
corner(configSearchBox, 6)
stroke(configSearchBox, BORDER)

local configScroller = Instance.new("ScrollingFrame")
configScroller.Size = UDim2.new(1, 0, 0, 100); configScroller.BackgroundColor3 = Color3.fromRGB(10, 20, 30); configScroller.BorderSizePixel = 0; configScroller.ScrollBarThickness = 2; configScroller.ScrollBarImageColor3 = GOLD; configScroller.CanvasSize = UDim2.new(0, 0, 0, 0); configScroller.AutomaticCanvasSize = Enum.AutomaticSize.Y; configScroller.ZIndex = 2; configScroller.Parent = sConfig
corner(configScroller, 6)
stroke(configScroller, BORDER)
local configScrollList = Instance.new("UIListLayout")
configScrollList.Padding = UDim.new(0, 4); configScrollList.SortOrder = Enum.SortOrder.LayoutOrder; configScrollList.Parent = configScroller
local configScrollPad = Instance.new("UIPadding")
configScrollPad.PaddingTop = UDim.new(0, 4); configScrollPad.PaddingBottom = UDim.new(0, 4); configScrollPad.PaddingLeft = UDim.new(0, 4); configScrollPad.PaddingRight = UDim.new(0, 4); configScrollPad.Parent = configScroller

local selectedConfig = nil
local configButtons = {}

local function refreshConfigList()
    for _, btn in ipairs(configButtons) do btn:Destroy() end
    table.clear(configButtons)
    selectedConfig = nil
    local filter = string.lower(configSearchBox.Text)
    local list = getConfigList()
    table.sort(list)
    for _, name in ipairs(list) do
        if filter == "" or string.find(string.lower(name), filter, 1, true) then
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 26); btn.BackgroundColor3 = CARD_HI; btn.Text = name; btn.TextColor3 = TEXT; btn.Font = Enum.Font.GothamMedium; btn.TextSize = 11; btn.TextXAlignment = Enum.TextXAlignment.Left; btn.AutoButtonColor = false; btn.ZIndex = 2; btn.Parent = configScroller
            corner(btn, 4)
            local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 8); pad.Parent = btn
            btn.MouseButton1Click:Connect(function()
                selectedConfig = name
                configNameBox.Text = name
                for _, b in ipairs(configButtons) do b.BackgroundColor3 = CARD_HI end
                btn.BackgroundColor3 = ACCENT
                configStatus.Text = "Selected: " .. name
                configStatus.TextColor3 = GOLD
            end)
            table.insert(configButtons, btn)
        end
    end
    if #configButtons == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 26); empty.BackgroundTransparency = 1; empty.Text = "No configs found."; empty.TextColor3 = DIM; empty.Font = Enum.Font.GothamMedium; empty.TextSize = 10; empty.ZIndex = 2; empty.Parent = configScroller
        table.insert(configButtons, empty)
    end
end

configSearchBox:GetPropertyChangedSignal("Text"):Connect(function() refreshConfigList() end)

local function makeConfigButton(text, color, onClick)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30); btn.BackgroundColor3 = color; btn.Text = text; btn.TextColor3 = Color3.fromRGB(255, 255, 255); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.AutoButtonColor = false; btn.ZIndex = 2; btn.Parent = sConfig
    corner(btn, 6)
    btn.MouseButton1Click:Connect(onClick)
end

makeConfigButton("💾  SAVE CONFIG", Color3.fromRGB(40, 120, 70), function()
    local name = configNameBox.Text
    if name == "" then name = "MyConfig" end
    local path = saveConfig(name)
    if path then
        configStatus.Text = "✅ Saved to " .. path
        configStatus.TextColor3 = Color3.fromRGB(120, 230, 150)
        refreshConfigList()
    else
        configStatus.Text = "❌ Failed to save."
        configStatus.TextColor3 = ACCENT
    end
end)

makeConfigButton("📂  LOAD CONFIG", Color3.fromRGB(40, 80, 140), function()
    local name = selectedConfig or configNameBox.Text
    if name == "" then
        configStatus.Text = "❌ No config selected."
        configStatus.TextColor3 = ACCENT
        return
    end
    local ok = loadConfig(name)
    if ok then
        configStatus.Text = "✅ Loaded " .. name
        configStatus.TextColor3 = Color3.fromRGB(120, 230, 150)
    else
        configStatus.Text = "❌ Failed to load " .. name
        configStatus.TextColor3 = ACCENT
    end
end)

makeConfigButton("🗑  DELETE CONFIG", Color3.fromRGB(140, 40, 40), function()
    local name = selectedConfig or configNameBox.Text
    if name == "" then
        configStatus.Text = "❌ No config selected."
        configStatus.TextColor3 = ACCENT
        return
    end
    if deleteConfig(name) then
        configStatus.Text = "✅ Deleted " .. name
        configStatus.TextColor3 = Color3.fromRGB(120, 230, 150)
        refreshConfigList()
    else
        configStatus.Text = "❌ Could not delete."
        configStatus.TextColor3 = ACCENT
    end
end)

makeConfigButton("🔄  REFRESH LIST", Color3.fromRGB(80, 80, 80), function()
    refreshConfigList()
    configStatus.Text = "🔄 Refreshed config list."
    configStatus.TextColor3 = DIM
end)

refreshConfigList()

tabCatch.button.BackgroundColor3 = ACCENT
tabCatch.button.TextColor3 = Color3.fromRGB(255, 255, 255)
tabCatch.container.Visible = true
activeTab = tabCatch

-------------------------------------------------
-- KEYBINDS & INPUT
-------------------------------------------------
local waitingFor = nil
local function getKeyName(bind) if bind.Kind == "Mouse" then if bind.Code == Enum.UserInputType.MouseButton1 then return "M1" end if bind.Code == Enum.UserInputType.MouseButton2 then return "M2" end return "Mouse" end local name = tostring(bind.Code):gsub("Enum.KeyCode.", "") if name == "ButtonR2" then return "R2" end if name == "ButtonL2" then return "L2" end if name == "ButtonL1" then return "LB" end if name == "ButtonR1" then return "RB" end if name == "ButtonR3" then return "R3" end return name end

UI.Pull.Hold.MouseButton1Click:Connect(function() waitingFor = "hold"; UI.Pull.Hold.Text = "..." end)
UI.Pull.Key.MouseButton1Click:Connect(function() waitingFor = "pullToggle"; UI.Pull.Key.Text = "..." end)
UI.Walk.Key.MouseButton1Click:Connect(function() waitingFor = "walkToggle"; UI.Walk.Key.Text = "..." end)
UI.Boost.Key.MouseButton1Click:Connect(function() waitingFor = "autoBoostToggle"; UI.Boost.Key.Text = "..." end)
UI.Ast.Key.MouseButton1Click:Connect(function() waitingFor = "autoSideTechToggle"; UI.Ast.Key.Text = "..." end)
UI.Cf.Key.MouseButton1Click:Connect(function() waitingFor = "cfSpeedToggle"; UI.Cf.Key.Text = "..." end)

local function matches(input, bind) if bind.Kind == "Mouse" then return input.UserInputType == bind.Code end return input.KeyCode == bind.Code end

local dragging, dragStart, startPos
header.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; dragStart = input.Position; startPos = panel.Position end end)
UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end end)
UserInputService.InputChanged:Connect(function(input) if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then local delta = input.Position - dragStart panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y) end end)

UserInputService.InputBegan:Connect(function(input, gp)
    if waitingFor then
        local bind
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then bind = {Kind = "Mouse", Code = input.UserInputType}
        elseif input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode ~= Enum.KeyCode.Escape then bind = {Kind = "Key", Code = input.KeyCode} end
        if bind then
            if waitingFor == "hold" then Keys.PullHold = bind; UI.Pull.Hold.Text = getKeyName(bind)
            elseif waitingFor == "pullToggle" then Keys.PullToggle = bind; UI.Pull.Key.Text = getKeyName(bind)
            elseif waitingFor == "walkToggle" then Keys.WalkSpeed = bind; UI.Walk.Key.Text = getKeyName(bind)
            elseif waitingFor == "autoBoostToggle" then Keys.AutoBoost = bind; UI.Boost.Key.Text = getKeyName(bind)
            elseif waitingFor == "autoSideTechToggle" then Keys.AutoSideTech = bind; UI.Ast.Key.Text = getKeyName(bind)
            elseif waitingFor == "cfSpeedToggle" then Keys.CfSpeed = bind; UI.Cf.Key.Text = getKeyName(bind) end
        end
        waitingFor = nil
        return
    end
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then mainGui.Enabled = not mainGui.Enabled return end
    if matches(input, Keys.PullHold) or input.KeyCode == Enum.KeyCode.ButtonR2 then isPulling = true end
    if matches(input, Keys.PullToggle) then PULL_ENABLED = not PULL_ENABLED UI.Pull.Toggle.set(PULL_ENABLED) end
    if matches(input, Keys.WalkSpeed) then WALK_SPEED_ENABLED = not WALK_SPEED_ENABLED UI.Walk.Toggle.set(WALK_SPEED_ENABLED) if humanoid then humanoid.WalkSpeed = WALK_SPEED_ENABLED and CUSTOM_WALKSPEED or DEFAULT_WALKSPEED end end
    if matches(input, Keys.CfSpeed) then CF_SPEED_ENABLED = not CF_SPEED_ENABLED UI.Cf.Toggle.set(CF_SPEED_ENABLED) end
    if matches(input, Keys.AutoBoost) then AUTO_BOOST_ENABLED = not AUTO_BOOST_ENABLED UI.Boost.Toggle.set(AUTO_BOOST_ENABLED) if AUTO_BOOST_ENABLED then if character then autoBoostSetupChar(character) end else autoBoostClearConnections() end end
    if matches(input, Keys.AutoSideTech) then AUTO_SIDE_TECH_ENABLED = not AUTO_SIDE_TECH_ENABLED UI.Ast.Toggle.set(AUTO_SIDE_TECH_ENABLED) if not AUTO_SIDE_TECH_ENABLED then astClearSide() end end
end)

UserInputService.InputEnded:Connect(function(input) if matches(input, Keys.PullHold) or input.KeyCode == Enum.KeyCode.ButtonR2 then isPulling = false updateAccumulator = 0 end end)
print("Zern Hub loaded successfully.")
end

-- LOGIN GUI
pcall(function() local oldLogin = PlayerGui:FindFirstChild("ZernKeyLogin") if oldLogin then oldLogin:Destroy() end end)
local LoginGui = Instance.new("ScreenGui")
LoginGui.Name = "ZernKeyLogin"
LoginGui.ResetOnSpawn = false
LoginGui.IgnoreGuiInset = true
LoginGui.Parent = PlayerGui
local BG = Color3.fromRGB(15, 25, 40)
local CARD = Color3.fromRGB(25, 45, 65)
local RED = Color3.fromRGB(200, 30, 40)
local WHITE = Color3.fromRGB(255, 255, 255)
local TEXT = Color3.fromRGB(220, 235, 255)
local DIM = Color3.fromRGB(130, 160, 190)
local BORDER = Color3.fromRGB(100, 150, 200)
local function addCorner(obj, radius) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, radius or 10) c.Parent = obj end
local function addStroke(obj, color, thickness) local s = Instance.new("UIStroke") s.Color = color or BORDER s.Thickness = thickness or 1 s.Parent = obj end

local panel = Instance.new("Frame")
panel.Name = "LoginPanel"; panel.Size = UDim2.fromOffset(330, 225); panel.Position = UDim2.fromScale(0.5, 0.5); panel.AnchorPoint = Vector2.new(0.5, 0.5); panel.BackgroundColor3 = BG; panel.BorderSizePixel = 0; panel.ClipsDescendants = true; panel.Parent = LoginGui
addCorner(panel, 14); addStroke(panel, WHITE, 1.5)

local loginBg = Instance.new("Frame")
loginBg.Size = UDim2.new(1, 0, 1, 0); loginBg.BackgroundTransparency = 1; loginBg.ClipsDescendants = true; loginBg.ZIndex = 1; loginBg.Parent = panel

local loginElves = {}
do
    local defs = {
        {Text = "🧝‍♂️", Pos = UDim2.fromScale(0.05, 0.70), Rot = -15},
        {Text = "🧝‍♀️", Pos = UDim2.fromScale(0.85, 0.35), Rot = 15},
        {Text = "🧝",   Pos = UDim2.fromScale(0.35, 0.85), Rot = 5},
        {Text = "🧝‍♂️", Pos = UDim2.fromScale(0.60, 0.20), Rot = 20},
    }
    for _, d in ipairs(defs) do
        local e = Instance.new("TextLabel")
        e.Size = UDim2.fromOffset(36, 36); e.Position = d.Pos; e.BackgroundTransparency = 1
        e.Text = d.Text; e.TextSize = 22; e.Rotation = d.Rot; e.ZIndex = 1; e.Parent = loginBg
        table.insert(loginElves, e)
    end
    task.spawn(function()
        while loginBg.Parent and LoginGui.Parent do
            local t = tick()
            loginElves[1].Position = UDim2.new(0.05, 0, 0.70, math.sin(t * 2.0) * 12)
            loginElves[2].Position = UDim2.new(0.85, 0, 0.35, math.cos(t * 2.2) * 12)
            loginElves[3].Position = UDim2.new(0.35, 0, 0.85, math.sin(t * 1.8) * 10)
            loginElves[4].Position = UDim2.new(0.60, 0, 0.20, math.cos(t * 2.5) * 10)
            task.wait(0.03)
        end
    end)
end

local loginSnow = {}
for _ = 1, 18 do
    local s = Instance.new("TextLabel")
    s.Size = UDim2.fromOffset(14, 14); s.BackgroundTransparency = 1; s.Text = "❄"
    s.TextColor3 = Color3.fromRGB(255, 255, 255); s.TextTransparency = math.random(30, 70) / 100
    s.TextSize = math.random(10, 16)
    s.Position = UDim2.new(math.random(), 0, math.random() - 1, 0); s.ZIndex = 1; s.Parent = loginBg
    table.insert(loginSnow, {gui = s, speed = math.random(20, 50) / 1000, xWobble = math.random(1, 5) / 100})
end
game:GetService("RunService").RenderStepped:Connect(function()
    if not panel.Parent then return end
    for _, flake in ipairs(loginSnow) do
        local p = flake.gui.Position
        local newY = p.Y.Scale + flake.speed
        local newX = p.X.Scale + math.sin(tick() * 2 + p.Y.Scale * 10) * flake.xWobble * 0.1
        if newY > 1 then newY = -0.1; newX = math.random() end
        flake.gui.Position = UDim2.new(newX, 0, newY, 0)
    end
end)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 52); header.BackgroundColor3 = Color3.fromRGB(25, 60, 100); header.BorderSizePixel = 0; header.ZIndex = 3; header.Parent = panel
addCorner(header, 14)
local stripe = Instance.new("Frame")
stripe.Size = UDim2.new(1, 0, 0, 3); stripe.Position = UDim2.new(0, 0, 1, -3); stripe.BackgroundColor3 = WHITE; stripe.BorderSizePixel = 0; stripe.ZIndex = 4; stripe.Parent = header
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -24, 1, 0); title.Position = UDim2.fromOffset(14, 0); title.BackgroundTransparency = 1; title.Text = "❄ ZERN HUB KEY ❄"; title.TextColor3 = WHITE; title.Font = Enum.Font.GothamBlack; title.TextSize = 18; title.TextXAlignment = Enum.TextXAlignment.Left; title.ZIndex = 4; title.Parent = header
local prompt = Instance.new("TextLabel")
prompt.Size = UDim2.new(1, -32, 0, 24); prompt.Position = UDim2.fromOffset(16, 68); prompt.BackgroundTransparency = 1; prompt.Text = "Enter your access key to continue"; prompt.TextColor3 = TEXT; prompt.Font = Enum.Font.GothamMedium; prompt.TextSize = 13; prompt.ZIndex = 2; prompt.Parent = panel
local keyBox = Instance.new("TextBox")
keyBox.Name = "KeyInput"; keyBox.Size = UDim2.new(1, -32, 0, 40); keyBox.Position = UDim2.fromOffset(16, 101); keyBox.BackgroundColor3 = CARD; keyBox.BorderSizePixel = 0; keyBox.Text = ""; keyBox.PlaceholderText = "Enter key..."; keyBox.PlaceholderColor3 = DIM; keyBox.TextColor3 = TEXT; keyBox.Font = Enum.Font.Gotham; keyBox.TextSize = 14; keyBox.ClearTextOnFocus = false; keyBox.TextXAlignment = Enum.TextXAlignment.Center; keyBox.ZIndex = 2; keyBox.Parent = panel
addCorner(keyBox, 9); addStroke(keyBox, BORDER)
local enter = Instance.new("TextButton")
enter.Name = "EnterButton"; enter.Size = UDim2.new(1, -32, 0, 38); enter.Position = UDim2.fromOffset(16, 151); enter.BackgroundColor3 = RED; enter.BorderSizePixel = 0; enter.Text = "UNLOCK HUB"; enter.TextColor3 = Color3.fromRGB(255, 255, 255); enter.Font = Enum.Font.GothamBold; enter.TextSize = 13; enter.AutoButtonColor = true; enter.ZIndex = 2; enter.Parent = panel
addCorner(enter, 9)
local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -32, 0, 20); status.Position = UDim2.fromOffset(16, 192); status.BackgroundTransparency = 1; status.Text = ""; status.TextColor3 = DIM; status.Font = Enum.Font.Gotham; status.TextSize = 11; status.ZIndex = 2; status.Parent = panel
local checking = false

local function playIntro(onComplete)
    local intro = Instance.new("ScreenGui")
    intro.Name = "ZernIntro"
    intro.ResetOnSpawn = false
    intro.IgnoreGuiInset = true
    intro.DisplayOrder = 999
    intro.Parent = PlayerGui

    local IBG     = Color3.fromRGB(15, 25, 40)
    local ICARD   = Color3.fromRGB(25, 45, 65)
    local IDIM    = Color3.fromRGB(130, 160, 190)
    local IBORDER = Color3.fromRGB(100, 150, 200)
    local IACCENT = Color3.fromRGB(200, 30, 40)

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = IBG
    bg.BorderSizePixel = 0
    bg.BackgroundTransparency = 1
    bg.Parent = intro

    local snowLayer = Instance.new("Frame")
    snowLayer.Size = UDim2.fromScale(1, 1)
    snowLayer.BackgroundTransparency = 1
    snowLayer.ClipsDescendants = true
    snowLayer.ZIndex = 2
    snowLayer.Parent = intro

    local snowflakes = {}
    for i = 1, 45 do
        local snow = Instance.new("TextLabel")
        snow.Size = UDim2.fromOffset(16, 16)
        snow.BackgroundTransparency = 1
        snow.Text = "❄"
        snow.TextColor3 = Color3.fromRGB(255, 255, 255)
        snow.TextTransparency = math.random(25, 65) / 100
        snow.TextSize = math.random(10, 22)
        snow.Position = UDim2.new(math.random(), 0, math.random() - 1, 0)
        snow.ZIndex = 3
        snow.Parent = snowLayer
        table.insert(snowflakes, {gui = snow, speed = math.random(18, 55) / 1000, xWobble = math.random(1, 6) / 100})
    end

    local elfDefs = {
        {Text = "🧝‍♂️", Pos = UDim2.fromScale(0.10, 0.25), Rot = -15},
        {Text = "🧝‍♀️", Pos = UDim2.fromScale(0.86, 0.30), Rot = 15},
        {Text = "🧝",   Pos = UDim2.fromScale(0.16, 0.78), Rot = 5},
        {Text = "🧝‍♂️", Pos = UDim2.fromScale(0.80, 0.76), Rot = 20},
        {Text = "🎅",   Pos = UDim2.fromScale(0.50, 0.10), Rot = -8},
    }
    local elves = {}
    for _, d in ipairs(elfDefs) do
        local e = Instance.new("TextLabel")
        e.Size = UDim2.fromOffset(50, 50)
        e.Position = d.Pos
        e.BackgroundTransparency = 1
        e.Text = d.Text
        e.TextSize = 30
        e.Rotation = d.Rot
        e.ZIndex = 4
        e.Parent = intro
        table.insert(elves, e)
    end

    local title = Instance.new("TextLabel")
    title.Size = UDim2.fromScale(1, 0.2)
    title.Position = UDim2.fromScale(0, 0.32)
    title.BackgroundTransparency = 1
    title.Text = "ZERN HUB"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 72
    title.TextTransparency = 1
    title.ZIndex = 5
    title.Parent = intro

    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.fromScale(1, 0.06)
    subtitle.Position = UDim2.fromScale(0, 0.52)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "best hub in the game"
    subtitle.TextColor3 = IDIM
    subtitle.Font = Enum.Font.GothamMedium
    subtitle.TextSize = 20
    subtitle.TextTransparency = 1
    subtitle.ZIndex = 5
    subtitle.Parent = intro

    local barBack = Instance.new("Frame")
    barBack.Size = UDim2.fromOffset(300, 6)
    barBack.AnchorPoint = Vector2.new(0.5, 0.5)
    barBack.Position = UDim2.fromScale(0.5, 0.66)
    barBack.BackgroundColor3 = ICARD
    barBack.BorderSizePixel = 0
    barBack.BackgroundTransparency = 1
    barBack.ZIndex = 5
    barBack.Parent = intro
    local barBackCorner = Instance.new("UICorner")
    barBackCorner.CornerRadius = UDim.new(1, 0)
    barBackCorner.Parent = barBack
    local barBackStroke = Instance.new("UIStroke")
    barBackStroke.Color = IBORDER
    barBackStroke.Thickness = 1
    barBackStroke.Transparency = 1
    barBackStroke.Parent = barBack

    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.fromScale(0, 1)
    barFill.BackgroundColor3 = IACCENT
    barFill.BorderSizePixel = 0
    barFill.ZIndex = 6
    barFill.Parent = barBack
    local barFillCorner = Instance.new("UICorner")
    barFillCorner.CornerRadius = UDim.new(1, 0)
    barFillCorner.Parent = barFill

    local loadText = Instance.new("TextLabel")
    loadText.Size = UDim2.fromScale(1, 0.04)
    loadText.Position = UDim2.fromScale(0, 0.71)
    loadText.BackgroundTransparency = 1
    loadText.Text = "loading..."
    loadText.TextColor3 = IDIM
    loadText.Font = Enum.Font.Gotham
    loadText.TextSize = 13
    loadText.TextTransparency = 1
    loadText.ZIndex = 5
    loadText.Parent = intro

    local TweenService = game:GetService("TweenService")
    local function fade(obj, prop, from, to, time)
        obj[prop] = from
        local tw = TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {[prop] = to})
        tw:Play()
        return tw
    end

    task.spawn(function()
        while intro.Parent do
            for _, flake in ipairs(snowflakes) do
                local p = flake.gui.Position
                local newY = p.Y.Scale + flake.speed
                local newX = p.X.Scale + math.sin(tick() * 2 + p.Y.Scale * 10) * flake.xWobble * 0.1
                if newY > 1 then newY = -0.1; newX = math.random() end
                flake.gui.Position = UDim2.new(newX, 0, newY, 0)
            end
            task.wait(0.03)
        end
    end)

    task.spawn(function()
        while intro.Parent do
            local t = tick()
            for i, e in ipairs(elves) do
                local base = elfDefs[i].Pos
                local offsetY = math.sin(t * 2 + i) * 10
                local offsetX = math.cos(t * 1.5 + i) * 6
                e.Position = UDim2.new(base.X.Scale, base.X.Offset + offsetX, base.Y.Scale, base.Y.Offset + offsetY)
            end
            task.wait(0.03)
        end
    end)

    fade(bg, "BackgroundTransparency", 1, 0, 0.4)
    task.wait(0.3)

    fade(title, "TextTransparency", 1, 0, 0.4)
    title.Size = UDim2.fromScale(0.6, 0.2)
    local titleTween = TweenService:Create(title, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.fromScale(1, 0.2)})
    titleTween:Play()
    task.wait(0.35)

    fade(subtitle, "TextTransparency", 1, 0, 0.4)
    task.wait(0.3)

    fade(barBack, "BackgroundTransparency", 1, 0, 0.2)
    fade(barBackStroke, "Transparency", 1, 0, 0.2)
    fade(loadText, "TextTransparency", 1, 0, 0.2)
    task.wait(0.2)

    local progressTween = TweenService:Create(barFill, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Size = UDim2.fromScale(1, 1)})
    progressTween:Play()
    task.wait(1.7)

    fade(bg, "BackgroundTransparency", 0, 1, 0.45)
    fade(title, "TextTransparency", 0, 1, 0.4)
    fade(subtitle, "TextTransparency", 0, 1, 0.4)
    fade(barBack, "BackgroundTransparency", 0, 1, 0.4)
    fade(barBackStroke, "Transparency", 0, 1, 0.4)
    fade(loadText, "TextTransparency", 0, 1, 0.4)
    for _, e in ipairs(elves) do
        fade(e, "TextTransparency", 0, 1, 0.4)
    end
    task.wait(0.5)

    intro:Destroy()
    if onComplete then onComplete() end
end

local function checkKey()
    if checking then return end
    if keyBox.Text == "zernjumps91" then
        checking = true
        status.Text = "ACCESS GRANTED!"
        status.TextColor3 = WHITE
        enter.Text = "LOADING..."
        task.wait(0.35)
        LoginGui:Destroy()
        playIntro(function()
            StartZernHub()
        end)
    else
        status.Text = "Wrong key. Try again."
        status.TextColor3 = RED
        keyBox.Text = ""
    end
end

enter.MouseButton1Click:Connect(checkKey)
keyBox.FocusLost:Connect(function(enterPressed) if enterPressed then checkKey() end end)
