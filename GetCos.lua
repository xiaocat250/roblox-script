-- ==========================================================
-- Roblox 服装复制脚本
-- @xiaocat250 xiaocat开发，代码可修改，禁止商用贩卖！
-- 触碰他人即可复制别人的饰品、装扮
-- ==========================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

-- 状态变量
local isCopyEnabled = false
local debounce = false
local cooldownTime = 1.5

-- R15 体型参数列表
local scaleNames = {
	"BodyDepthScale", "BodyHeightScale", "BodyWidthScale",
	"HeadScale", "ProportionScale", "BodyTypeScale"
}

-- ==============================
-- 1. UI 界面
-- ==============================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BruteForceCopyUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = localPlayer:WaitForChild("PlayerGui")

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainPanel"
mainFrame.Size = UDim2.new(0, 240, 0, 110)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true 
mainFrame.Selectable = true
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(80, 80, 80)
stroke.Thickness = 2
stroke.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, 0, 0, 30)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "皮肤复制"
titleLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 14
titleLabel.Parent = mainFrame

local toggleButton = Instance.new("TextButton")
toggleButton.Size = UDim2.new(0.9, 0, 0, 40)
toggleButton.AnchorPoint = Vector2.new(0.5, 0)
toggleButton.Position = UDim2.new(0.5, 0, 0, 35)
toggleButton.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
toggleButton.Text = "功能已关闭"
toggleButton.TextColor3 = Color3.new(1, 1, 1)
toggleButton.Font = Enum.Font.GothamBlack
toggleButton.TextSize = 18
toggleButton.Parent = mainFrame
Instance.new("UICorner", toggleButton).CornerRadius = UDim.new(0, 8)

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, 0, 0, 25)
statusLabel.Position = UDim2.new(0, 0, 1, -25)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "等待指令..."
statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.Parent = mainFrame

-- UI 拖动逻辑，我超级细心啃这个拖动哒！保证您的体验！！喵！
local dragging, dragInput, dragStart, startPos
local function update(input)
	local delta = input.Position - dragStart
	mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
end
mainFrame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true; dragStart = input.Position; startPos = mainFrame.Position
		input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
	end
end)
mainFrame.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input) if input == dragInput and dragging then update(input) end end)

toggleButton.MouseButton1Click:Connect(function()
	isCopyEnabled = not isCopyEnabled
	if isCopyEnabled then
		toggleButton.Text = "已开启"
		toggleButton.BackgroundColor3 = Color3.fromRGB(60, 180, 80)
		statusLabel.Text = "准备就绪，操控您的角色触碰别人即可复制"
	else
		toggleButton.Text = "功能已关闭"
		toggleButton.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
		statusLabel.Text = "暂停中"
	end
end)

-- ==============================
-- 2. 我也不知道打啥
-- ==============================
local function stripWelds(obj)
	-- 移除所有物理连接，让系统重新生成
	for _, descendant in pairs(obj:GetDescendants()) do
		if descendant:IsA("Weld") or descendant:IsA("Motor6D") or descendant:IsA("Snap") or descendant:IsA("WeldConstraint") then
			descendant:Destroy()
		end
	end
	
	-- 确保无碰撞，防止物理卡顿喵
	if obj:IsA("BasePart") then
		obj.CanCollide = false
		obj.Massless = true
	end
	for _, part in pairs(obj:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.Massless = true
		end
	end
end

-- ==============================
-- 3. 将他人的饰品移动到自己身上（你咋还在看我！）
-- ==============================

local function copyManually(targetChar)
	local myChar = localPlayer.Character
	if not myChar then return end
	
	local myHum = myChar:FindFirstChild("Humanoid")
	local targetHum = targetChar:FindFirstChild("Humanoid")
	if not myHum or not targetHum then return end

	-- 检查 RigType
	if myHum.RigType ~= targetHum.RigType then
		statusLabel.Text = "❌ 身体结构不匹配！"
		statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
		return
	end
	
	statusLabel.Text = "🔄 正在提取外观..."
	statusLabel.TextColor3 = Color3.fromRGB(255, 255, 100)

	-- 1. 清理自己
	for _, obj in pairs(myChar:GetChildren()) do
		if obj:IsA("Accessory") or obj:IsA("Clothing") or obj:IsA("BodyColors") or obj:IsA("ShirtGraphic") or obj:IsA("CharacterMesh") then
			obj:Destroy()
		end
	end
	if myChar:FindFirstChild("Head") then
		for _, d in pairs(myChar.Head:GetChildren()) do
			if d:IsA("Decal") then d:Destroy() end
		end
	end

	-- 2. 复制普通物品 (衣服、裤子、肤色、饰品)
	for _, obj in pairs(targetChar:GetChildren()) do
		-- 条件
		local shouldClone = false
		if obj:IsA("BodyColors") then shouldClone = true end
		if obj:IsA("Clothing") then shouldClone = true end -- Shirt, Pants
		if obj:IsA("ShirtGraphic") then shouldClone = true end -- T-Shirt
		if obj:IsA("Accessory") then shouldClone = true end -- 帽子、挂件
		
		if shouldClone then
			-- 必须设定Archivable才可以克隆
			obj.Archivable = true 
			local clone = obj:Clone()
			
			if clone then
				if clone:IsA("Accessory") then
					stripWelds(clone)
				end
				clone.Parent = myChar
			end
		end
	end

	-- 3. 复制脸部
	local targetHead = targetChar:FindFirstChild("Head")
	local myHead = myChar:FindFirstChild("Head")
	if targetHead and myHead then
		for _, d in pairs(targetHead:GetChildren()) do
			if d:IsA("Decal") then
				d:Clone().Parent = myHead
			end
		end
	end

	-- 4. 复制体型数值 (用于R15)
	if myHum.RigType == Enum.HumanoidRigType.R15 then
		for _, name in pairs(scaleNames) do
			local val = targetHum:FindFirstChild(name)
			if val and val:IsA("NumberValue") then
				-- 找自己身上的对应数值，没有就创建
				local myVal = myHum:FindFirstChild(name)
				if not myVal then
					myVal = Instance.new("NumberValue")
					myVal.Name = name
					myVal.Parent = myHum
				end
				myVal.Value = val.Value
			end
		end
		-- 强制刷新体型
		myHum:BuildRigFromAttachments()
	end

	statusLabel.Text = "✅复制完成"
	statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
end

-- ==============================
-- 4. 碰撞检测
-- ==============================

local function onTouched(hit)
	if not isCopyEnabled or debounce then return end

	local hitModel = hit.Parent
	local targetPlayer = Players:GetPlayerFromCharacter(hitModel)
	local targetHum = hitModel:FindFirstChild("Humanoid")

	-- 只要有 Humanoid 就能复制 (包括 NPC)
	if targetHum and targetHum.Health > 0 and hitModel ~= localPlayer.Character then
		
		debounce = true
		
		-- 使用手动复制函数
		copyManually(hitModel)
		
		task.wait(cooldownTime)
		debounce = false
		
		if isCopyEnabled then
			statusLabel.Text = "准备就绪"
			statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		end
	end
end

-- ==============================
-- 5. 初始化
-- ==============================

local function setupCharacter(char)
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	if hrp then
		hrp.Touched:Connect(onTouched)
	end
end

if localPlayer.Character then
	setupCharacter(localPlayer.Character)
end

localPlayer.CharacterAdded:Connect(setupCharacter)
