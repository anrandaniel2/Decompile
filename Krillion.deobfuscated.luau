-- Decoded string constants and simplified numeric expressions.
-- Function and selected variable names are descriptive inferences, not recovered originals.
local ReefUI = (function()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	if _G.ReefUI and _G.ReefUI.Unload then
		pcall(_G.ReefUI.Unload)
	end
	local _a = "135318767942242"
	local _b = {
		{ "Warming the water", function() end },
		{ "Growing the coral", function() end },
		{ "Waking the fish", function() end },
		{ "Clearing the view", function() end },
	}
	local function copyToClipboard(_d)
		for _e, _f in ipairs({
			function()
				if typeof(setclipboard) == "function" then
					setclipboard(_d)
					return true
				end
			end,
			function()
				if typeof(toclipboard) == "function" then
					toclipboard(_d)
					return true
				end
			end,
			function()
				if syn and typeof(syn.set_clipboard) == "function" then
					syn.set_clipboard(_d)
					return true
				end
			end,
		}) do
			local _g, _h = pcall(_f)
			if _g and _h then
				return true
			end
		end
		return false
	end
	local tweenService = game:GetService("TweenService")
	local runService = game:GetService("RunService")
	local inputService = game:GetService("UserInputService")
	local playersService = game:GetService("Players")
	local rgb = Color3.fromRGB
	local colors = {
		Abyss = rgb(4, 16, 29),
		Panel = rgb(8, 27, 45),
		Surface = rgb(14, 42, 64),
		Raised = rgb(21, 60, 86),
		Line = rgb(32, 78, 102),
		Lagoon = rgb(19, 111, 138),
		Deep = rgb(8, 49, 78),
		Aqua = rgb(70, 216, 214),
		Coral = rgb(255, 130, 108),
		CoralHi = rgb(255, 156, 136),
		Sand = rgb(255, 209, 138),
		Kelp = rgb(36, 138, 118),
		Foam = rgb(234, 249, 251),
		Mist = rgb(152, 192, 206),
		Ink = rgb(45, 14, 12),
	}
	local regularFont = Enum.Font.BuilderSans
	local mediumFont = Enum.Font.BuilderSansMedium
	local boldFont = Enum.Font.BuilderSansBold
	local function createInstance(_s, _t, _u)
		local _v = Instance.new(_s)
		if _v:IsA("GuiObject") then
			_v.BorderSizePixel = 0
		end
		if _v:IsA("GuiButton") then
			_v.AutoButtonColor = false
		end
		if _v:IsA("TextLabel") or _v:IsA("TextButton") or _v:IsA("TextBox") then
			_v.Font = regularFont
			_v.Text = ""
			_v.TextColor3 = colors.Foam
			_v.TextSize = 15
		end
		for _w, _x in pairs(_t or {}) do
			_v[_w] = _x
		end
		if _u then
			_v.Parent = _u
		end
		return _v
	end
	local function addCorner(_z, _A)
		return createInstance("UICorner", { CornerRadius = UDim.new(0, _A) }, _z)
	end
	local function addRoundCorner(_C)
		return createInstance("UICorner", { CornerRadius = UDim.new(1, 0) }, _C)
	end
	local function addStroke(_E, _F, _H, _I)
		return createInstance(
			"UIStroke",
			{ Color = _F, Thickness = _H or 1, Transparency = _I or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
			_E
		)
	end
	local function playTween(_K, _L, _M, _N, _O)
		local _P =
			tweenService:Create(_K, TweenInfo.new(_L, _N or Enum.EasingStyle.Quint, _O or Enum.EasingDirection.Out), _M)
		_P:Play()
		return _P
	end
	local function createTextLabel(_R, _S, _T, _U, _V, _W, _X, _Y, _Z, _ba)
		local _bb = createInstance("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(_T, _U),
			Size = UDim2.fromOffset(_V, _W),
			Text = _S,
			TextSize = _X,
			Font = _Y or regularFont,
			TextColor3 = _Z or colors.Foam,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, _R)
		for _bc, _bd in pairs(_ba or {}) do
			_bb[_bc] = _bd
		end
		return _bb
	end
	local screenGui = createInstance("ScreenGui", {
		Name = "ReefUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 9999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	pcall(function()
		screenGui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if not screenGui.Parent then
		screenGui.Parent = playersService.LocalPlayer:WaitForChild("PlayerGui")
	end
	local uiAlive, motionEnabled, animationTime = true, true, 0
	local animations, uiConnections = {}, {}
	uiConnections[1] = runService.RenderStepped:Connect(function(_bk)
		if not motionEnabled then
			return
		end
		_bk = math.min(_bk, 0.1)
		animationTime = animationTime + _bk
		for _bl, _bm in pairs(animations) do
			if _bm.Visible then
				_bl(animationTime, _bk)
			end
		end
	end)
	local function registerAnimation(_bo, _bp, _bq)
		animations[_bq] = _bp
		_bo.Destroying:Connect(function()
			animations[_bq] = nil
		end)
		_bq(animationTime, 0)
	end
	local onClose
	local function unloadUI()
		if not uiAlive then
			return
		end
		uiAlive = false
		if onClose then
			task.spawn(onClose)
		end
		for _bt, _bu in ipairs(uiConnections) do
			_bu:Disconnect()
		end
		table.clear(animations)
		screenGui:Destroy()
		_G.ReefUI = nil
	end
	_G.ReefUI = { Unload = unloadUI }
	local function createBubbles(_bw, _bx, _by)
		for _bz = 1, _by do
			local _bA = math.random(4, 12)
			local _bB = createInstance("Frame", {
				Size = UDim2.fromOffset(_bA, _bA),
				BackgroundColor3 = colors.Foam,
				BackgroundTransparency = 0.88,
				AnchorPoint = Vector2.new(0.5, 0.5),
			}, _bw)
			addRoundCorner(_bB)
			addStroke(_bB, colors.Foam, 1, 0.6)
			local _bC, _bD, _bE = math.random(), math.random() * 7, 0.05 + math.random() * 0.08
			local _bF = math.random() * 1.1
			registerAnimation(_bB, _bx, function(_bG, _bH)
				_bF = _bF - _bE * _bH
				if _bF < -0.1 then
					_bF = 1.1
					_bC = math.random()
				end
				_bB.Position = UDim2.new(_bC, math.sin(_bG * 1.4 + _bD) * 8, _bF, 0)
			end)
		end
	end
	local function createWaves(_bJ, _bK, _bL, _bM, _bN, _bO, _bP, _bQ, _bR)
		local _bS = 5
		local _bT = {}
		for _bU = 0, math.ceil(_bL / _bS) - 1 do
			_bT[#_bT + 1] = createInstance("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, _bU * _bS, 1, 0),
				BackgroundColor3 = _bM,
				ZIndex = _bR,
				Size = UDim2.fromOffset(_bS, _bN),
			}, _bJ)
		end
		registerAnimation(_bT[1], _bK, function(_bV)
			for _bW, _bX in ipairs(_bT) do
				local _bY = _bN
					+ math.sin(_bW * _bQ + _bV * _bP) * _bO
					+ math.sin(_bW * _bQ * 0.43 - _bV * _bP * 0.7) * _bO * 0.5
				_bX.Size = UDim2.fromOffset(_bS, _bY)
			end
		end)
	end
	local function createKelp(_ca, _cb, _cc, _cd, _ce, _cf, _cg, _ch)
		local _ci = {}
		for _cj = 1, _ce do
			local _ck = createInstance("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(math.max(3, 8 - _cj * 0.7), _cf + 4),
				BackgroundColor3 = _cg,
				ZIndex = 3,
			}, _ca)
			addRoundCorner(_ck)
			_ci[_cj] = _ck
		end
		registerAnimation(_ci[1], _cb, function(_cl)
			local _cm, _cn = _cc, _cd
			for _co, _cp in ipairs(_ci) do
				local _cq = math.sin(_cl * 1.1 + _ch + _co * 0.5) * (3 + _co * 2.6)
				local _cr = math.rad(_cq)
				local _cs, _ct = math.sin(_cr) * _cf, -math.cos(_cr) * _cf
				_cp.Position = UDim2.fromOffset(_cm + _cs / 2, _cn + _ct / 2)
				_cp.Rotation = _cq
				_cm, _cn = _cm + _cs, _cn + _ct
			end
		end)
	end
	local function createCoral(_cv, _cw, _cx, _cy, _cz)
		local function createCoralBranch(_cB, _cC, _cD, _cE, _cF, _cG)
			local _cH = math.rad(_cD)
			local _cI, _cJ = _cB + math.sin(_cH) * _cE, _cC - math.cos(_cH) * _cE
			local _cK = createInstance("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset((_cB + _cI) / 2, (_cC + _cJ) / 2),
				Size = UDim2.fromOffset(_cF, _cE + _cF),
				Rotation = _cD,
				BackgroundColor3 = _cz,
				ZIndex = 4,
			}, _cv)
			addRoundCorner(_cK)
			if _cG > 0 then
				createCoralBranch(_cI, _cJ, _cD - 30, _cE * 0.72, _cF * 0.8, _cG - 1)
				createCoralBranch(_cI, _cJ, _cD + 26, _cE * 0.66, _cF * 0.8, _cG - 1)
			end
		end
		createCoralBranch(_cw, _cx, 0, _cy, _cy * 0.3, 2)
	end
	local function createFish(_cM, _cN, _cO, _cP, _cQ, _cR, _cS, _cT)
		local _cU = createInstance(
			"Frame",
			{ BackgroundTransparency = 1, Size = UDim2.fromOffset(32 * _cT, 14 * _cT), ZIndex = 2 },
			_cM
		)
		local _cV = createInstance("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(9 * _cT, 9 * _cT),
			BackgroundColor3 = _cR,
			Rotation = 45,
		}, _cU)
		addCorner(_cV, 2)
		local _cW = createInstance(
			"Frame",
			{ Size = UDim2.fromOffset(24 * _cT, 13 * _cT), BackgroundColor3 = _cR, ZIndex = 2 },
			_cU
		)
		addRoundCorner(_cW)
		local _cX = createInstance("Frame", {
			Size = UDim2.new(0, 3 * _cT, 1, 0),
			Position = UDim2.new(0.5, -_cT, 0, 0),
			BackgroundColor3 = colors.Foam,
			BackgroundTransparency = 0.25,
			ZIndex = 3,
		}, _cW)
		addRoundCorner(_cX)
		local _cY = createInstance(
			"Frame",
			{ Size = UDim2.fromOffset(3 * _cT, 3 * _cT), BackgroundColor3 = colors.Abyss, ZIndex = 4 },
			_cW
		)
		addRoundCorner(_cY)
		local _cZ = _cQ > 0 and 1 or -1
		_cW.Position = UDim2.fromOffset(_cZ > 0 and 8 * _cT or 0, 0)
		_cY.Position = _cZ > 0 and UDim2.new(0.8, -_cT, 0.3, 0) or UDim2.new(0.2, -_cT, 0.3, 0)
		local _da, _db = _cO + 100, _cS * (_cO + 100)
		registerAnimation(_cU, _cN, function(_dc, _dd)
			_db = (_db + _cQ * _dd) % _da
			_cU.Position = UDim2.fromOffset(_db - 50, _cP + math.sin(_dc * 1.6 + _cS * 9) * 5)
			local _de = math.sin(_dc * 9 + _cS * 5) * 1.5 * _cT
			_cV.Position = UDim2.fromOffset(_cZ > 0 and 5 * _cT or 27 * _cT, 6.5 * _cT + _de)
		end)
	end
	local function createOceanScene(_dg, _dh, _di, _dj, _dk)
		local _dl = createInstance(
			"Frame",
			{ Size = UDim2.fromOffset(_di, _dj), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true },
			_dg
		)
		createInstance(
			"UIGradient",
			{ Rotation = 90, Color = ColorSequence.new(_dk.top or colors.Lagoon, _dk.bottom or colors.Deep) },
			_dl
		)
		for _dm = 1, _dk.rays or 0 do
			local _dn = createInstance("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new((_dm - 0.4) / _dk.rays, 0, 0, -30),
				Size = UDim2.fromOffset(16 + _dm * 6 % 22, _dj * 1.1),
				Rotation = 16,
				BackgroundColor3 = colors.Foam,
			}, _dl)
			createInstance("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }, _dn)
			registerAnimation(_dn, _dh, function(_do)
				_dn.BackgroundTransparency = 0.89 + math.sin(_do * 0.8 + _dm * 1.7) * 0.06
			end)
		end
		createBubbles(_dl, _dh, _dk.bubbles or 8)
		for _dp, _dq in ipairs(_dk.fish or {}) do
			createFish(_dl, _dh, _di, _dq[1], _dq[2], _dq[3], _dq[4], _dq[5])
		end
		for _dr, _ds in ipairs(_dk.kelp or {}) do
			createKelp(_dl, _dh, _ds[1], _dj, _ds[2], _ds[3], _ds[4], _ds[1])
		end
		for _dt, _du in ipairs(_dk.coral or {}) do
			createCoral(_dl, _du[1], _dj - (_du[4] or 0), _du[2], _du[3])
		end
		if _dk.floor then
			createWaves(_dl, _dh, _di, _dk.floorBack or colors.Deep, _dk.floor + 7, 4, 1.1, 0.13, 5)
			createWaves(_dl, _dh, _di, _dk.floorColor or colors.Panel, _dk.floor, 4, -1.5, 0.11, 6)
		end
		return _dl
	end
	local ripplesEnabled, notificationsEnabled, windowTransparency = true, true, 0
	local function showRipple(_dz, _dA)
		if not ripplesEnabled then
			return
		end
		local _dB = Vector2.new(0.5, 0.5)
		if
			_dA
			and (_dA.UserInputType == Enum.UserInputType.MouseButton1 or _dA.UserInputType == Enum.UserInputType.Touch)
		then
			local _dC = Vector2.new(_dA.Position.X, _dA.Position.Y) - _dz.AbsolutePosition
			_dB =
				Vector2.new(math.clamp(_dC.X / _dz.AbsoluteSize.X, 0, 1), math.clamp(_dC.Y / _dz.AbsoluteSize.Y, 0, 1))
		end
		local _dD =
			createInstance("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, _dz)
		local _dE = _dz:FindFirstChildOfClass("UICorner")
		if _dE then
			_dE:Clone().Parent = _dD
		end
		local _dF = createInstance("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(_dB.X, _dB.Y),
			Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = colors.Foam,
			BackgroundTransparency = 0.65,
		}, _dD)
		addRoundCorner(_dF)
		local _dG = math.max(_dz.AbsoluteSize.X, _dz.AbsoluteSize.Y) * 2.4
		playTween(_dF, 0.6, { Size = UDim2.fromOffset(_dG, _dG), BackgroundTransparency = 1 })
		task.delay(0.6, function()
			_dD:Destroy()
		end)
	end
	local function createButton(_dI, _dJ, _dK, _dL, _dM, _dN, _dO, _dP)
		local _dQ, _dR, _dS = colors.Surface, colors.Raised, colors.Foam
		if _dO == "primary" then
			_dQ, _dR, _dS = colors.Coral, colors.CoralHi, colors.Ink
		end
		local _dT = createInstance("TextButton", {
			Position = UDim2.fromOffset(_dK, _dL),
			Size = UDim2.fromOffset(_dM, _dN),
			BackgroundColor3 = _dQ,
			Text = _dJ,
			TextColor3 = _dS,
			TextSize = 16,
			Font = boldFont,
		}, _dI)
		addCorner(_dT, 10)
		if _dO ~= "primary" then
			addStroke(_dT, colors.Line, 1, 0.4)
		end
		_dT.MouseEnter:Connect(function()
			playTween(_dT, 0.2, { BackgroundColor3 = _dR })
		end)
		_dT.MouseLeave:Connect(function()
			playTween(_dT, 0.25, { BackgroundColor3 = _dQ })
		end)
		_dT.Activated:Connect(function(_dU)
			showRipple(_dT, _dU)
			_dP(_dT)
		end)
		return _dT
	end
	local function createWindowShell(_dW, _dX, _dY)
		local _dZ = createInstance("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(_dX, _dY),
			BackgroundTransparency = 1,
		}, _dW)
		local _ea = createInstance("UIScale", {}, _dZ)
		local _eb = createInstance("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 34),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, _dZ)
		local _ec = createInstance("UIScale", { Scale = 0.9 }, _eb)
		local _ed = createInstance(
			"CanvasGroup",
			{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = colors.Panel, GroupTransparency = 1, Active = true },
			_eb
		)
		addCorner(_ed, 18)
		local _ee =
			createInstance("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, _eb)
		addCorner(_ee, 18)
		local _ef = addStroke(_ee, Color3.new(1, 1, 1), 1.6, 1)
		local _eg = createInstance("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, colors.Line),
				ColorSequenceKeypoint.new(0.5, colors.Aqua),
				ColorSequenceKeypoint.new(1, colors.Line),
			}),
		}, _ef)
		registerAnimation(_ee, _dZ, function(_eh)
			_eg.Rotation = _eh * 30 % 360
		end)
		local function updateWindowScale()
			local _ej = screenGui.AbsoluteSize
			if _ej.X > 0 then
				_ea.Scale = math.clamp(math.min((_ej.X - 24) / _dX, (_ej.Y - 24) / _dY), 0.35, 1)
			end
		end
		updateWindowScale()
		local _ek = screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateWindowScale)
		_dZ.Destroying:Connect(function()
			_ek:Disconnect()
		end)
		local _el = { holder = _dZ, inner = _eb, body = _ed, edge = _ef }
		function _el.open()
			_dZ.Visible = true
			playTween(_ed, 0.35, { GroupTransparency = _dW == screenGui and windowTransparency or 0 })
			playTween(_ef, 0.5, { Transparency = 0.25 })
			playTween(_ec, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
			playTween(_eb, 0.5, { Position = UDim2.fromScale(0.5, 0.5) })
		end
		function _el.hide(_em)
			playTween(_ed, 0.22, { GroupTransparency = 1 })
			playTween(_ef, 0.18, { Transparency = 1 })
			playTween(_ec, 0.25, { Scale = 0.92 })
			playTween(
				_eb,
				0.25,
				{ Position = UDim2.new(0.5, 0, 0.5, 26) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.delay(0.28, function()
				if uiAlive then
					_em()
				end
			end)
		end
		return _el
	end
	local function createIconButton(_eo, _ep, _eq, _er, _es)
		local _et = createButton(_eo, _ep, _eq, _er, 32, 32, "ghost", _es)
		_et.TextSize = 18
		return _et
	end
	local _eu = createInstance("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -20),
		Size = UDim2.fromOffset(300, 400),
		BackgroundTransparency = 1,
		ZIndex = 100,
	}, screenGui)
	createInstance(
		"UIListLayout",
		{ VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder },
		_eu
	)
	local _ev = 0
	local function showNotification(_ex, _ey, _ez)
		if not uiAlive or not notificationsEnabled then
			return
		end
		_ez = _ez or 3
		_ev = _ev + 1
		local _eA = createInstance(
			"Frame",
			{ Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, LayoutOrder = _ev },
			_eu
		)
		local _eB = createInstance("CanvasGroup", {
			Size = UDim2.fromOffset(300, 68),
			Position = UDim2.fromOffset(60, 0),
			BackgroundColor3 = colors.Surface,
			GroupTransparency = 1,
		}, _eA)
		addCorner(_eB, 12)
		createBubbles(_eB, _eB, 4)
		createTextLabel(_eB, _ex, 18, 11, 266, 20, 15, boldFont)
		createTextLabel(_eB, _ey, 18, 32, 266, 20, 14, regularFont, colors.Mist)
		local _eC = createInstance("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 3),
			BackgroundColor3 = colors.Aqua,
		}, _eB)
		playTween(_eA, 0.3, { Size = UDim2.new(1, 0, 0, 78) })
		playTween(_eB, 0.45, { Position = UDim2.fromOffset(0, 0), GroupTransparency = 0 })
		playTween(_eC, _ez, { Size = UDim2.new(0, 0, 0, 3) }, Enum.EasingStyle.Linear)
		task.delay(_ez, function()
			if not _eA.Parent then
				return
			end
			playTween(
				_eB,
				0.3,
				{ Position = UDim2.fromOffset(60, 0), GroupTransparency = 1 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.wait(0.28)
			playTween(_eA, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
			task.wait(0.26)
			_eA:Destroy()
		end)
	end
	local function showDialog(_eE)
		local _eF = createInstance(
			"TextButton",
			{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = colors.Abyss, BackgroundTransparency = 1, ZIndex = 50 },
			screenGui
		)
		createBubbles(_eF, _eF, 14)
		local _eG = _eE.height
		local _eH = createWindowShell(_eF, 440, _eG)
		createOceanScene(_eH.body, _eH.holder, 440, 74, {
			rays = 4,
			bubbles = 6,
			floor = 12,
			fish = { { 24, 34, colors.Coral, 0.3, 0.9 }, { 40, -22, colors.Sand, 0.7, 0.7 } },
		})
		createTextLabel(_eH.body, _eE.title, 24, 84, 392, 30, 21, boldFont)
		createTextLabel(
			_eH.body,
			_eE.text,
			24,
			120,
			392,
			_eG - 200,
			15,
			regularFont,
			colors.Mist,
			{ TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top }
		)
		local _eI = false
		local function closeDialog(_eK)
			if _eI then
				return
			end
			_eI = true
			playTween(_eF, 0.28, { BackgroundTransparency = 1 })
			_eH.hide(function()
				_eF:Destroy()
				if _eK then
					_eK()
				end
			end)
		end
		createButton(_eH.body, _eE.primary, 24, _eG - 66, 218, 44, "primary", function(_eL)
			if not _eI then
				_eE.onPrimary(_eL, closeDialog)
			end
		end)
		createButton(_eH.body, _eE.secondary, 254, _eG - 66, 162, 44, "ghost", function()
			closeDialog()
		end)
		playTween(_eF, 0.35, { BackgroundTransparency = 0.4 })
		_eH.open()
	end
	local accentColor, accentListeners = colors.Aqua, {}
	local function onAccentChanged(_eP)
		accentListeners[#accentListeners + 1] = _eP
		_eP(accentColor, 0)
	end
	local function setAccent(_eR)
		accentColor = _eR
		for _eS, _eT in ipairs(accentListeners) do
			_eT(_eR, 0.3)
		end
	end
	local function showLoadingScreen(_eV, _eW, _eX, _eY)
		local _eZ = createInstance(
			"Frame",
			{ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true, ZIndex = 200 },
			screenGui
		)
		local _fa = createInstance("NumberValue", { Value = 0 }, _eZ)
		local _fb, _fc = 64, {}
		for _fd = 1, _fb do
			local _fe = createInstance("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale((_fd - 1) / _fb, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
			}, _eZ)
			createInstance("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, rgb(19, 104, 132)),
					ColorSequenceKeypoint.new(0.45, rgb(7, 46, 74)),
					ColorSequenceKeypoint.new(1, rgb(3, 14, 26)),
				}),
			}, _fe)
			_fc[_fd] = _fe
		end
		local function updateLoadingWaves()
			local _fg = os.clock()
			for _fh, _fi in ipairs(_fc) do
				local _fj = (math.sin(_fh * 0.22 + _fg * 2) + math.sin(_fh * 0.09 - _fg * 1.3)) * 13
				_fi.Size = UDim2.new(1 / _fb, 1, _fa.Value * 1.12, _fa.Value > 0.005 and _fj or 0)
			end
		end
		local _fk = createInstance(
			"CanvasGroup",
			{ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 5 },
			_eZ
		)
		createBubbles(_fk, _eZ, 34)
		for _fl = 1, 3 do
			local _fm = (_fl - 0.5) / 3
			local _fn = createInstance("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(_fm, 0, 0, -60),
				Size = UDim2.new(0, 50 + _fl * 26, 0.9, 0),
				Rotation = 14,
				BackgroundColor3 = colors.Foam,
				BackgroundTransparency = 0.92,
			}, _fk)
			createInstance("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }, _fn)
			registerAnimation(_fn, _eZ, function(_fo)
				_fn.BackgroundTransparency = 0.93 + math.sin(_fo * 0.7 + _fl * 2) * 0.04
			end)
		end
		local _fp, _fq = 440, 110
		local _fr = createInstance("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(_fp, 270),
			BackgroundTransparency = 1,
		}, _fk)
		local _fs = createInstance("UIScale", {}, _fr)
		_fs.Scale = math.clamp((screenGui.AbsoluteSize.X - 40) / _fp, 0.4, 1)
		local _ft = createInstance("Frame", { Size = UDim2.fromOffset(_fp, 80), BackgroundTransparency = 1 }, _fr)
		createFish(_ft, _eZ, _fp, 20, 52, colors.Coral, 0.2, 1.2)
		createFish(_ft, _eZ, _fp, 44, -38, colors.Sand, 0.7, 0.9)
		createFish(_ft, _eZ, _fp, 62, 30, rgb(120, 200, 255), 0.9, 0.7)
		local _fu = createInstance(
			"Frame",
			{ Position = UDim2.fromOffset(0, 70), Size = UDim2.fromOffset(_fp, _fq), BackgroundTransparency = 1 },
			_fr
		)
		local function createLoadingTitle(_fw, _fx, _fy, _fz)
			return createInstance("TextLabel", {
				Position = _fx,
				Size = UDim2.fromOffset(_fp, _fq),
				BackgroundTransparency = 1,
				Text = _eV,
				TextScaled = true,
				Font = boldFont,
				TextColor3 = _fy,
				TextTransparency = _fz,
			}, _fw)
		end
		createLoadingTitle(_fu, UDim2.new(), colors.Foam, 0.82)
		local _fA, _fB = 5, {}
		for _fC = 0, _fp - _fA, _fA do
			local _fD = createInstance("Frame", { BackgroundTransparency = 1, ClipsDescendants = true }, _fu)
			local _fE = createLoadingTitle(_fD, UDim2.new(), colors.Foam, 0)
			createInstance("UIGradient", { Rotation = 90, Color = ColorSequence.new(colors.Aqua, colors.Foam) }, _fE)
			_fB[#_fB + 1] = { clip = _fD, text = _fE, x = _fC }
		end
		local _fF = createInstance("NumberValue", { Value = 0 }, _eZ)
		local _fG = createTextLabel(
			_fr,
			"",
			0,
			190,
			_fp,
			22,
			16,
			mediumFont,
			colors.Mist,
			{ TextXAlignment = Enum.TextXAlignment.Center }
		)
		local _fH = createInstance("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(_fp / 2, 224),
			Size = UDim2.fromOffset(240, 4),
			BackgroundColor3 = colors.Foam,
			BackgroundTransparency = 0.85,
		}, _fr)
		addRoundCorner(_fH)
		local _fI = createInstance("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = colors.Aqua }, _fH)
		addRoundCorner(_fI)
		local function updateLoadingProgress()
			local _fK = os.clock()
			for _fL, _fM in ipairs(_fB) do
				local _fN = math.sin(_fL * 0.17 + _fK * 3.2) * 5 * math.min(1, (1 - _fF.Value) * 8)
				local _fO = math.clamp(math.floor(_fq - _fF.Value * _fq + _fN + 0.5), 0, _fq)
				_fM.clip.Position = UDim2.fromOffset(_fM.x, _fO)
				_fM.clip.Size = UDim2.fromOffset(_fA, _fq - _fO)
				_fM.text.Position = UDim2.fromOffset(-_fM.x, -_fO)
			end
			_fI.Size = UDim2.fromScale(_fF.Value, 1)
		end
		local _fP = runService.RenderStepped:Connect(function()
			updateLoadingWaves()
			updateLoadingProgress()
		end)
		_eZ.Destroying:Connect(function()
			_fP:Disconnect()
		end)
		updateLoadingWaves()
		updateLoadingProgress()
		task.spawn(function()
			playTween(_fa, 0.9, { Value = 1 }, Enum.EasingStyle.Sine)
			task.wait(0.55)
			playTween(_fk, 0.5, { GroupTransparency = 0 })
			task.wait(0.4)
			for _fQ, _fR in ipairs(_eW) do
				if not uiAlive then
					return
				end
				_fG.Text = _fR[1]
				local _fS = os.clock()
				local _fT, _fU = pcall(_fR[2])
				if not _fT then
					warn("[ReefUI] " .. _fR[1] .. " " .. tostring(_fU))
				end
				playTween(_fF, 0.55, { Value = _fQ / #_eW }, Enum.EasingStyle.Sine)
				task.wait(math.max(0, 0.55 - (os.clock() - _fS)))
			end
			if not uiAlive then
				return
			end
			_fG.Text = _eX
			task.wait(0.6)
			if not uiAlive then
				return
			end
			playTween(_fk, 0.35, { GroupTransparency = 1 })
			task.wait(0.2)
			playTween(_fa, 0.9, { Value = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			task.wait(0.45)
			if not uiAlive then
				return
			end
			_eY()
			task.wait(0.5)
			_eZ:Destroy()
		end)
	end
	local uiLibrary = { Copy = copyToClipboard, Colors = colors }
	local _fW = false
	function uiLibrary:CreateWindow(_fX)
		assert(not _fW, "ReefUI supports one window per load")
		_fW = true
		_fX = _fX or {}
		local _fY = _fX.Title or "ReefHub"
		local _fZ = _fX.Icon or _a
		if tonumber(_fZ) then
			_fZ = "rbxthumb://type=Asset&id=" .. _fZ .. "&w=420&h=420"
		end
		local _ga, _gb = _fX.ToggleKey or Enum.KeyCode.RightControl, false
		onClose = _fX.OnClose
		local _gc, _gd, _ge, _gf = 760, 490, 172, 64
		local _gg = _gc - _ge
		local _gh = createWindowShell(screenGui, _gc, _gd)
		local _gi, _gj = _gh.body, _gh.holder
		_gj.Visible = false
		local _gk = createInstance(
			"Frame",
			{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 0 },
			_gi
		)
		createInstance(
			"UIGradient",
			{ Rotation = 115, Color = ColorSequence.new(rgb(11, 43, 64), rgb(4, 17, 30)) },
			_gk
		)
		createBubbles(_gi, _gj, 9)
		local _gl = createInstance(
			"Frame",
			{ Size = UDim2.new(0, _ge, 1, 0), BackgroundColor3 = colors.Abyss, BackgroundTransparency = 0.45 },
			_gi
		)
		local _gm = createInstance("ImageLabel", {
			Position = UDim2.fromOffset(18, 16),
			Size = UDim2.fromOffset(36, 36),
			BackgroundTransparency = 1,
			Image = _fZ,
			ScaleType = Enum.ScaleType.Fit,
		}, _gl)
		addCorner(_gm, 10)
		createTextLabel(_gl, _fY, 64, 12, 102, 24, 20, boldFont)
		local _gn = createTextLabel(
			_gl,
			_fX.Subtitle or "",
			64,
			35,
			102,
			18,
			14,
			mediumFont,
			accentColor,
			{ TextScaled = true }
		)
		createInstance("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 8 }, _gn)
		onAccentChanged(function(_go, _gp)
			playTween(_gn, _gp, { TextColor3 = _go })
		end)
		local _gq = playersService.LocalPlayer
		local _gr = createInstance("ImageLabel", {
			Position = UDim2.new(0, 18, 1, -52),
			Size = UDim2.fromOffset(34, 34),
			BackgroundColor3 = colors.Raised,
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. _gq.UserId .. "&w=150&h=150",
		}, _gl)
		addRoundCorner(_gr)
		createTextLabel(_gl, _gq.DisplayName, 62, _gd - 52, 102, 34, 14, mediumFont, colors.Mist)
		local _gs = createInstance("Frame", {
			Position = UDim2.fromOffset(_ge, 0),
			Size = UDim2.fromOffset(_gg, _gf),
			BackgroundTransparency = 1,
			Active = true,
		}, _gi)
		local _gt = createTextLabel(_gs, "", 24, 16, 180, 32, 22, boldFont)
		local _gu = createInstance("TextBox", {
			Position = UDim2.fromOffset(_gg - 284, 16),
			Size = UDim2.fromOffset(184, 32),
			BackgroundColor3 = colors.Abyss,
			BackgroundTransparency = 0.35,
			PlaceholderText = "Search options",
			PlaceholderColor3 = rgb(118, 156, 172),
			ClearTextOnFocus = false,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, _gs)
		addCorner(_gu, 10)
		createInstance("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, _gu)
		local function bindDrag(_gw, _gx, _gy, _gz)
			local _gA
			_gw.InputBegan:Connect(function(_gB)
				if
					_gB.UserInputType == Enum.UserInputType.MouseButton1
					or _gB.UserInputType == Enum.UserInputType.Touch
				then
					_gA = _gB
					_gx(_gB.Position)
				end
			end)
			uiConnections[#uiConnections + 1] = inputService.InputChanged:Connect(function(_gC)
				if not _gA then
					return
				end
				if
					_gC == _gA
					or (
						_gC.UserInputType == Enum.UserInputType.MouseMovement
						and _gA.UserInputType == Enum.UserInputType.MouseButton1
					)
				then
					_gy(_gC.Position)
				end
			end)
			uiConnections[#uiConnections + 1] = inputService.InputEnded:Connect(function(_gD)
				if
					_gA
					and (
						_gD == _gA
						or (
							_gD.UserInputType == Enum.UserInputType.MouseButton1
							and _gA.UserInputType == _gD.UserInputType
						)
					)
				then
					_gA = nil
					if _gz then
						_gz()
					end
				end
			end)
		end
		local _gE, _gF
		bindDrag(_gs, function(_gG)
			_gE, _gF = _gG, _gj.Position
		end, function(_gH)
			local _gI = _gH - _gE
			_gj.Position = UDim2.new(_gF.X.Scale, _gF.X.Offset + _gI.X, _gF.Y.Scale, _gF.Y.Offset + _gI.Y)
		end)
		local _gJ = createInstance("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(84, 84),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 20,
		}, screenGui)
		local _gK = createInstance("UIScale", { Scale = 0.01 }, _gJ)
		local _gL, _gM = UDim2.new(0, 74, 0.5, 0), false
		_gJ.Position = _gL
		local function createMinimizedCircle(_gO, _gP, _gQ)
			local _gR = createInstance("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(_gO, _gO),
			}, _gQ or _gJ)
			for _gS, _gT in pairs(_gP) do
				_gR[_gS] = _gT
			end
			addRoundCorner(_gR)
			return _gR
		end
		for _gU = 0, 1 do
			local _gV = createMinimizedCircle(84, { BackgroundTransparency = 1 })
			local _gW = addStroke(_gV, colors.Aqua, 2, 1)
			onAccentChanged(function(_gX)
				_gW.Color = _gX
			end)
			registerAnimation(_gV, _gJ, function(_gY)
				local _gZ = (_gY * 0.45 + _gU * 0.5) % 1
				_gV.Size = UDim2.fromOffset(80 + _gZ * 52, 80 + _gZ * 52)
				_gW.Transparency = 0.25 + _gZ * 0.75
			end)
		end
		local _ha = createMinimizedCircle(98, { BackgroundTransparency = 0.78 })
		onAccentChanged(function(_hb, _hc)
			playTween(_ha, _hc, { BackgroundColor3 = _hb })
		end)
		registerAnimation(_ha, _gJ, function(_hd)
			_ha.BackgroundTransparency = 0.78 + math.sin(_hd * 2.2) * 0.08
		end)
		local _he = createInstance(
			"CanvasGroup",
			{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = colors.Deep, ZIndex = 2 },
			_gJ
		)
		addRoundCorner(_he)
		createOceanScene(_he, _gJ, 84, 84, {
			top = rgb(64, 190, 205),
			bottom = rgb(8, 58, 92),
			rays = 2,
			bubbles = 5,
			floor = 16,
			floorBack = rgb(16, 98, 128),
			floorColor = rgb(9, 62, 92),
		})
		local _hf = createInstance("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(54, 54),
			BackgroundTransparency = 1,
			Image = _fZ,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 3,
		}, _gJ)
		addRoundCorner(_hf)
		registerAnimation(_hf, _gJ, function(_hg)
			local _hh = 54 + math.sin(_hg * 2) * 2
			_hf.Size = UDim2.fromOffset(_hh, _hh)
		end)
		local _hi = createMinimizedCircle(84, { BackgroundTransparency = 1, ZIndex = 4 })
		local _hj = addStroke(_hi, Color3.new(1, 1, 1), 3.5, 0)
		local _hk = createInstance("UIGradient", {}, _hj)
		onAccentChanged(function(_hl)
			_hk.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, _hl),
				ColorSequenceKeypoint.new(0.5, colors.Foam),
				ColorSequenceKeypoint.new(1, _hl),
			})
		end)
		registerAnimation(_hi, _gJ, function(_hm)
			_hk.Rotation = _hm * 80 % 360
		end)
		local _hn = createInstance("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 10),
			Size = UDim2.fromOffset(84, 24),
			BackgroundColor3 = colors.Abyss,
			BackgroundTransparency = 0.1,
			Text = _fY,
			TextSize = 14,
			Font = boldFont,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 4,
		}, _gJ)
		addRoundCorner(_hn)
		local _ho = createInstance(
			"TextButton",
			{ Size = UDim2.new(1, 0, 1, 34), BackgroundTransparency = 1, ZIndex = 10 },
			_gJ
		)
		_ho.MouseEnter:Connect(function()
			if _gJ.Visible and not _gj.Visible then
				playTween(_gK, 0.25, { Scale = 1.12 }, Enum.EasingStyle.Back)
			end
		end)
		_ho.MouseLeave:Connect(function()
			if _gJ.Visible and not _gj.Visible then
				playTween(_gK, 0.25, { Scale = 1 })
			end
		end)
		registerAnimation(_ho, _gJ, function(_hp)
			if not _gM then
				_gJ.Position = _gL + UDim2.fromOffset(0, math.sin(_hp * 1.7) * 6)
			end
		end)
		local _hq, _hr, _hs
		bindDrag(_ho, function(_ht)
			_hq, _hs, _gM = _ht, false, true
			_hr = _gJ.AbsolutePosition + _gJ.AbsoluteSize / 2 - screenGui.AbsolutePosition
		end, function(_hu)
			local _hv, _hw = _hu.X - _hq.X, _hu.Y - _hq.Y
			if math.abs(_hv) + math.abs(_hw) > 8 then
				_hs = true
			end
			if _hs then
				local _hx = screenGui.AbsoluteSize
				_gL = UDim2.fromOffset(
					math.clamp(_hr.X + _hv, 60, math.max(60, _hx.X - 60)),
					math.clamp(_hr.Y + _hw, 60, math.max(60, _hx.Y - 90))
				)
				_gJ.Position = _gL
			end
		end, function()
			_gM = false
		end)
		local _hy, _hz = false, false
		local function setWindowVisible(_hB)
			if _hz or not _hy or _hB == _gj.Visible then
				return
			end
			_hz = true
			if _hB then
				playTween(_gK, 0.2, { Scale = 0.01 }, Enum.EasingStyle.Quad)
				_gh.open()
				task.delay(0.5, function()
					_gJ.Visible = false
					_hz = false
				end)
			else
				_gh.hide(function()
					_gj.Visible = false
					_gJ.Visible = true
					playTween(_gK, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
					_hz = false
				end)
			end
		end
		local function closeWindow()
			if _hz then
				return
			end
			_hz = true
			_gh.hide(unloadUI)
		end
		local function confirmClose()
			showDialog({
				title = "Close " .. _fY .. "?",
				height = 230,
				text = "This closes " .. _fY .. " until you run it again.",
				primary = "Close",
				secondary = "Stay",
				onPrimary = function(_hE, _hF)
					_hF(closeWindow)
				end,
			})
		end
		_ho.Activated:Connect(function()
			if not _hs then
				setWindowVisible(true)
			end
		end)
		createIconButton(_gs, "\226\128\147", _gg - 88, 16, function()
			setWindowVisible(false)
		end)
		createIconButton(_gs, "\195\151", _gg - 48, 16, confirmClose)
		local _hG, _hH, _hI = {}, {}, nil
		local _hJ = createInstance("Frame", {
			Position = UDim2.fromOffset(12, 78),
			Size = UDim2.fromOffset(_ge - 24, 36),
			BackgroundTransparency = 0.82,
		}, _gl)
		addCorner(_hJ, 10)
		onAccentChanged(function(_hK, _hL)
			playTween(_hJ, _hL, { BackgroundColor3 = _hK })
		end)
		local function selectTab(_hN)
			if _hI == _hN then
				return
			end
			_hI = _hN
			_gt.Text = _hN
			for _hO, _hP in pairs(_hG) do
				_hP.scroll.Visible = _hO == _hN
				playTween(_hP.button, 0.2, { TextColor3 = _hO == _hN and colors.Foam or colors.Mist })
			end
			local _hQ = _hG[_hN].scroll
			_hQ.Position = UDim2.fromOffset(_ge, _gf + 22)
			playTween(_hQ, 0.45, { Position = UDim2.fromOffset(_ge, _gf) })
			playTween(_hJ, 0.4, { Position = UDim2.fromOffset(12, _hG[_hN].y) }, Enum.EasingStyle.Back)
		end
		local _hR = {}
		_hR.__index = _hR
		local _hS = 0
		local function createTab(_hU, _hV)
			local _hW = _hV and _gd - 106 or 78 + _hS * 42
			if not _hV then
				_hS = _hS + 1
			end
			local _hX = createInstance("TextButton", {
				Position = UDim2.fromOffset(12, _hW),
				Size = UDim2.fromOffset(_ge - 24, 36),
				BackgroundTransparency = 1,
				Text = _hU,
				TextSize = 15,
				Font = mediumFont,
				TextColor3 = colors.Mist,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
			}, _gl)
			createInstance("UIPadding", { PaddingLeft = UDim.new(0, 14) }, _hX)
			local _hY = createInstance("ScrollingFrame", {
				Position = UDim2.fromOffset(_ge, _gf),
				Size = UDim2.fromOffset(_gg, _gd - _gf),
				BackgroundTransparency = 1,
				ScrollBarThickness = 3,
				Visible = false,
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollingDirection = Enum.ScrollingDirection.Y,
			}, _gi)
			onAccentChanged(function(_hZ)
				_hY.ScrollBarImageColor3 = _hZ
			end)
			createInstance("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, _hY)
			createInstance("UIPadding", {
				PaddingLeft = UDim.new(0, 24),
				PaddingRight = UDim.new(0, 24),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 24),
			}, _hY)
			local _ia = setmetatable({ scroll = _hY, button = _hX, y = _hW, order = 0, rows = {} }, _hR)
			_hG[_hU] = _ia
			if _hV or _hH[#_hH] ~= "Settings" then
				_hH[#_hH + 1] = _hU
			else
				table.insert(_hH, #_hH, _hU)
			end
			_hX.Activated:Connect(function()
				selectTab(_hU)
			end)
			if not _hI then
				selectTab(_hU)
			end
			return _ia
		end
		local _ib, _ic = _gg - 48, 58
		function _hR:place(_id)
			self.order = self.order + 1
			_id.LayoutOrder = self.order
			_id.Parent = self.scroll
			return _id
		end
		function _hR:Section(_ie)
			local _if = createTextLabel(
				nil,
				_ie,
				0,
				0,
				_ib,
				28,
				14,
				boldFont,
				accentColor,
				{ TextYAlignment = Enum.TextYAlignment.Bottom }
			)
			onAccentChanged(function(_ig, _ih)
				playTween(_if, _ih, { TextColor3 = _ig })
			end)
			self.rows[#self.rows + 1] = { frame = self:place(_if), header = true }
		end
		function _hR:row(_ii, _ij)
			local _ik = createInstance("TextButton", {
				Size = UDim2.fromOffset(_ib, _ij or _ic),
				BackgroundColor3 = colors.Surface,
				BackgroundTransparency = 0.3,
				ClipsDescendants = true,
			})
			addCorner(_ik, 12)
			createTextLabel(_ik, _ii.Name, 18, _ii.Desc and 10 or 18, _ib - 230, 22, 16, boldFont)
			if _ii.Desc then
				createTextLabel(_ik, _ii.Desc, 18, 31, _ib - 230, 18, 14, regularFont, colors.Mist)
			end
			_ik.MouseEnter:Connect(function()
				playTween(_ik, 0.2, { BackgroundColor3 = colors.Raised })
			end)
			_ik.MouseLeave:Connect(function()
				playTween(_ik, 0.25, { BackgroundColor3 = colors.Surface })
			end)
			self.rows[#self.rows + 1] = { frame = _ik, text = (_ii.Name .. " " .. (_ii.Desc or "")):lower() }
			return self:place(_ik)
		end
		function _hR:Toggle(_il)
			local _im = self:row(_il)
			local _in = _il.Default == true
			local _io = createInstance("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -18, 0, _ic / 2),
				Size = UDim2.fromOffset(44, 24),
				BackgroundColor3 = colors.Abyss,
			}, _im)
			addRoundCorner(_io)
			local _ip = createInstance(
				"Frame",
				{ AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = colors.Foam },
				_io
			)
			addRoundCorner(_ip)
			local function updateToggleAppearance(_ir)
				playTween(_io, _ir, { BackgroundColor3 = _in and accentColor or colors.Abyss })
				playTween(_ip, _ir * 1.4, {
					Position = _in and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
					Size = UDim2.fromOffset(18, 18),
				}, Enum.EasingStyle.Back)
			end
			onAccentChanged(function(_is, _it)
				updateToggleAppearance(_it)
			end)
			local _iu = {}
			function _iu.Set(_iv)
				if _iv == _in then
					return
				end
				_in = _iv
				updateToggleAppearance(0.25)
				if _il.Callback then
					task.spawn(_il.Callback, _in)
				end
			end
			function _iu.Get()
				return _in
			end
			_im.Activated:Connect(function(_iw)
				showRipple(_im, _iw)
				_iu.Set(not _in)
			end)
			return _iu
		end
		function _hR:Slider(_ix)
			local _iy = self:row(_ix, 74)
			local _iz, _iA, _iB = _ix.Min or 0, _ix.Max or 100, _ix.Step or 1
			local _iC = _ix.Default or _iz
			local _iD = createTextLabel(
				_iy,
				"",
				_ib - 118,
				10,
				100,
				22,
				15,
				boldFont,
				accentColor,
				{ TextXAlignment = Enum.TextXAlignment.Right }
			)
			local _iE = createInstance("Frame", {
				Position = UDim2.fromOffset(18, 56),
				Size = UDim2.fromOffset(_ib - 36, 5),
				BackgroundColor3 = colors.Abyss,
			}, _iy)
			addRoundCorner(_iE)
			local _iF = createInstance("Frame", {}, _iE)
			addRoundCorner(_iF)
			local _iG = createInstance(
				"Frame",
				{ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = colors.Foam },
				_iE
			)
			addRoundCorner(_iG)
			onAccentChanged(function(_iH, _iI)
				playTween(_iF, _iI, { BackgroundColor3 = _iH })
				playTween(_iD, _iI, { TextColor3 = _iH })
			end)
			local _iJ = {}
			function _iJ.Set(_iK, _iL)
				_iK = math.clamp(_iz + math.floor((_iK - _iz) / _iB + 0.5) * _iB, _iz, _iA)
				local _iM = (_iK - _iz) / (_iA - _iz)
				_iD.Text = string.format("%g", _iK) .. (_ix.Suffix or "")
				playTween(_iF, 0.12, { Size = UDim2.fromScale(_iM, 1) })
				playTween(_iG, 0.12, { Position = UDim2.fromScale(_iM, 0.5) })
				local _iN = _iK ~= _iC
				_iC = _iK
				if _iN and not _iL and _ix.Callback then
					task.spawn(_ix.Callback, _iK)
				end
			end
			local _iO = createInstance("Frame", {
				Position = UDim2.fromOffset(10, 46),
				Size = UDim2.fromOffset(_ib - 20, 26),
				BackgroundTransparency = 1,
				Active = true,
				ZIndex = 3,
			}, _iy)
			local function updateSliderFromPosition(_iQ)
				_iJ.Set(_iz + math.clamp((_iQ.X - _iE.AbsolutePosition.X) / _iE.AbsoluteSize.X, 0, 1) * (_iA - _iz))
			end
			bindDrag(
				_iO,
				function(_iR)
					self.scroll.ScrollingEnabled = false
					playTween(_iG, 0.15, { Size = UDim2.fromOffset(18, 18) })
					updateSliderFromPosition(_iR)
				end,
				updateSliderFromPosition,
				function()
					self.scroll.ScrollingEnabled = true
					playTween(_iG, 0.2, { Size = UDim2.fromOffset(14, 14) })
				end
			)
			_iJ.Set(_iC, true)
			return _iJ
		end
		local function createValueLabel(_iT, _iU, _iV)
			local _iW = createInstance("TextLabel", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -18, 0, _ic / 2),
				Size = UDim2.fromOffset(_iV, 30),
				BackgroundColor3 = colors.Abyss,
				BackgroundTransparency = 0.2,
				Text = _iU,
				TextSize = 14,
				Font = mediumFont,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, _iT)
			addCorner(_iW, 9)
			return _iW
		end
		function _hR:Dropdown(_iX)
			local _iY = self:row(_iX)
			local _iZ, _ja = _iX.Default or _iX.Options[1], false
			local _jb = createValueLabel(_iY, _iZ .. "  +", 150)
			local _jc = {}
			local function updateDropdownAppearance()
				_jb.Text = _iZ .. (_ja and "  \226\128\147" or "  +")
				for _je, _jf in ipairs(_jc) do
					_jf.TextColor3 = _jf.Name == _iZ and accentColor or colors.Mist
				end
			end
			local function setDropdownExpanded(_jh)
				_ja = _jh
				updateDropdownAppearance()
				playTween(_iY, 0.35, { Size = UDim2.fromOffset(_ib, _jh and _ic + #_jc * 34 + 10 or _ic) })
			end
			for _ji, _jj in ipairs(_iX.Options) do
				local _jk = createInstance("TextButton", {
					Name = _jj,
					Position = UDim2.fromOffset(12, _ic + (_ji - 1) * 34),
					Size = UDim2.fromOffset(_ib - 24, 32),
					BackgroundColor3 = colors.Abyss,
					BackgroundTransparency = 0.55,
					Text = _jj,
					TextSize = 14,
					Font = mediumFont,
					Active = true,
				}, _iY)
				addCorner(_jk, 8)
				_jc[_ji] = _jk
				_jk.Activated:Connect(function()
					_iZ = _jj
					setDropdownExpanded(false)
					if _iX.Callback then
						task.spawn(_iX.Callback, _jj)
					end
				end)
			end
			onAccentChanged(updateDropdownAppearance)
			_iY.Activated:Connect(function()
				setDropdownExpanded(not _ja)
			end)
			local _jl = {}
			function _jl.Get()
				return _iZ
			end
			function _jl.Set(_jm)
				_iZ = _jm
				updateDropdownAppearance()
				if _iX.Callback then
					task.spawn(_iX.Callback, _jm)
				end
			end
			return _jl
		end
		local _jn = false
		function _hR:Keybind(_jo)
			local _jp = self:row(_jo)
			local _jq, _jr = _jo.Default, false
			local _js = createValueLabel(_jp, _jq.Name, 120)
			_jp.Activated:Connect(function(_jt)
				if _jn then
					return
				end
				showRipple(_jp, _jt)
				_jn, _jr = true, true
				_js.Text = "Press a key..."
			end)
			uiConnections[#uiConnections + 1] = inputService.InputBegan:Connect(function(_ju, _jv)
				if _ju.UserInputType ~= Enum.UserInputType.Keyboard then
					return
				end
				if _jr then
					if _ju.KeyCode ~= Enum.KeyCode.Escape then
						_jq = _ju.KeyCode
					end
					_js.Text = _jq.Name
					_jr = false
					task.defer(function()
						_jn = false
					end)
				elseif not _jv and not _jn and _ju.KeyCode == _jq and _jo.Callback then
					_jo.Callback()
				end
			end)
			return {
				Get = function()
					return _jq
				end,
			}
		end
		function _hR:Input(_jw)
			local _jx = self:row(_jw)
			local _jy = createInstance("TextBox", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -18, 0, _ic / 2),
				Size = UDim2.fromOffset(180, 32),
				BackgroundColor3 = colors.Abyss,
				BackgroundTransparency = 0.2,
				PlaceholderText = _jw.Placeholder or "Type here",
				PlaceholderColor3 = rgb(118, 156, 172),
				ClearTextOnFocus = false,
				TextSize = 14,
			}, _jx)
			addCorner(_jy, 9)
			local _jz = addStroke(_jy, accentColor, 1.2, 1)
			onAccentChanged(function(_jA)
				_jz.Color = _jA
			end)
			_jy.Focused:Connect(function()
				playTween(_jz, 0.2, { Transparency = 0 })
			end)
			_jy.FocusLost:Connect(function(_jB)
				playTween(_jz, 0.2, { Transparency = 1 })
				if _jB and _jw.Callback then
					_jw.Callback(_jy.Text)
				end
			end)
			local _jC = {}
			function _jC.Get()
				return _jy.Text
			end
			function _jC.Set(_jD)
				_jy.Text = _jD
			end
			return _jC
		end
		function _hR:Button(_jE)
			local _jF = self:row(_jE)
			local _jG = createValueLabel(_jF, _jE.Action or "Run", 96)
			onAccentChanged(function(_jH, _jI)
				playTween(_jG, _jI, { TextColor3 = _jH })
			end)
			_jF.Activated:Connect(function(_jJ)
				showRipple(_jF, _jJ)
				_jE.Callback()
			end)
			local _jK, _jL = self.rows[#self.rows], _jF:FindFirstChildOfClass("TextLabel")
			local _jM = {}
			function _jM.SetName(_jN)
				_jL.Text = _jN
				_jK.text = (_jN .. " " .. (_jE.Desc or "")):lower()
			end
			function _jM.SetVisible(_jO)
				_jK.hidden = not _jO
				_jF.Visible = _jO
			end
			return _jM
		end
		function _hR:Status(_jP)
			local _jQ = createInstance(
				"Frame",
				{ Size = UDim2.fromOffset(_ib, 88), BackgroundColor3 = colors.Surface, BackgroundTransparency = 0.3 }
			)
			addCorner(_jQ, 12)
			local _jR =
				createTextLabel(_jQ, _jP.Name, 18, 10, _ib - 36, 44, 18, boldFont, colors.Foam, { TextWrapped = true })
			local _jS = createTextLabel(_jQ, _jP.Desc or "", 18, 58, _ib - 36, 20, 15, mediumFont, colors.Mist)
			self.rows[#self.rows + 1] = { frame = self:place(_jQ), text = _jP.Name:lower() }
			return {
				SetName = function(_jT)
					_jR.Text = _jT
				end,
				SetDesc = function(_jU, _jV)
					_jS.Text = _jU
					_jS.TextColor3 = _jV or colors.Mist
				end,
			}
		end
		function _hR:Swatches(_jW)
			local _jX = self:row(_jW)
			for _jY, _jZ in ipairs(_jW.Colors) do
				local _ka = createInstance("TextButton", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(1, -30 - (#_jW.Colors - _jY) * 34, 0, _ic / 2),
					Size = UDim2.fromOffset(22, 22),
					BackgroundColor3 = _jZ,
				}, _jX)
				addRoundCorner(_ka)
				local _kb = addStroke(_ka, colors.Foam, 2, 1)
				onAccentChanged(function(_kc, _kd)
					playTween(_kb, _kd, { Transparency = _kc == _jZ and 0 or 1 })
				end)
				_ka.Activated:Connect(function()
					_jW.Callback(_jZ)
				end)
			end
		end
		_gu:GetPropertyChangedSignal("Text"):Connect(function()
			local _ke = _gu.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
			local _kf, _kg
			for _kh, _ki in ipairs(_hH) do
				local _kj = _hG[_ki]
				if _kj then
					for _kk, _kl in ipairs(_kj.rows) do
						if _kl.header then
							_kl.frame.Visible = _ke == ""
						else
							local _km = not _kl.hidden and (_ke == "" or _kl.text:find(_ke, 1, true) ~= nil)
							_kl.frame.Visible = _km
							if _km and _ke ~= "" then
								_kf = _kf or _ki
								if _ki == _hI then
									_kg = true
								end
							end
						end
					end
				end
			end
			if _kf and not _kg then
				selectTab(_kf)
			end
		end)
		function _hR:Label(_kn)
			local _ko = createTextLabel(
				nil,
				_kn,
				0,
				0,
				_ib,
				0,
				15,
				regularFont,
				colors.Mist,
				{ TextWrapped = true, TextTruncate = Enum.TextTruncate.None, AutomaticSize = Enum.AutomaticSize.Y }
			)
			self.rows[#self.rows + 1] = { frame = self:place(_ko), text = _kn:lower() }
			return {
				Set = function(_kp)
					_ko.Text = _kp
				end,
			}
		end
		function _hR:Banner(_kq)
			local _kr = self:place(
				createInstance("CanvasGroup", { Size = UDim2.fromOffset(_ib, 160), BackgroundColor3 = colors.Deep })
			)
			addCorner(_kr, 16)
			createOceanScene(_kr, _gj, _ib, 160, {
				rays = 6,
				bubbles = 12,
				floor = 14,
				floorBack = rgb(12, 62, 86),
				floorColor = rgb(9, 40, 60),
				fish = {
					{ 42, 28, colors.Coral, 0.2, 1.1 },
					{ 96, -20, colors.Sand, 0.75, 0.9 },
					{ 70, 16, rgb(120, 200, 255), 0.5, 0.7 },
				},
				kelp = {
					{ _ib - 40, 6, 16, colors.Kelp },
					{ _ib - 62, 4, 14, rgb(28, 112, 104) },
					{ _ib - 190, 5, 14, colors.Kelp },
				},
				coral = { { _ib - 110, 25, colors.Coral, 10 }, { _ib - 148, 15, colors.Sand, 10 } },
			})
			createTextLabel(_kr, _kq.Title or _fY, 24, 38, 320, 34, 26, boldFont, colors.Foam, { ZIndex = 10 })
			createTextLabel(_kr, _kq.Text or "", 24, 72, 320, 22, 16, regularFont, colors.Foam, { ZIndex = 10 })
		end
		function _hR:LiveStats()
			local _ks =
				self:place(createInstance("Frame", { Size = UDim2.fromOffset(_ib, 72), BackgroundTransparency = 1 }))
			local _kt, _ku = {}, math.floor((_ib - 16) / 3)
			for _kv, _kw in ipairs({ "FPS", "Ping", "Session" }) do
				local _kx = createInstance("Frame", {
					Position = UDim2.fromOffset((_kv - 1) * (_ku + 8), 0),
					Size = UDim2.fromOffset(_ku, 72),
					BackgroundColor3 = colors.Surface,
					BackgroundTransparency = 0.3,
				}, _ks)
				addCorner(_kx, 12)
				createTextLabel(_kx, _kw, 18, 12, 100, 18, 14, regularFont, colors.Mist)
				_kt[_kv] = createTextLabel(_kx, "-", 18, 31, _ku - 30, 30, 23, boldFont)
			end
			local _ky, _kz = 0, os.clock()
			uiConnections[#uiConnections + 1] = runService.RenderStepped:Connect(function()
				_ky = _ky + 1
			end)
			task.spawn(function()
				local _kA = os.clock()
				while uiAlive do
					task.wait(1)
					if not uiAlive then
						return
					end
					local _kB = os.clock()
					_kt[1].Text = tostring(math.floor(_ky / (_kB - _kA) + 0.5))
					_ky, _kA = 0, _kB
					local _kC, _kD = pcall(function()
						return _gq:GetNetworkPing()
					end)
					_kt[2].Text = _kC and string.format("%d ms", math.floor(_kD * 1000)) or "-"
					local _kE = math.floor(_kB - _kz)
					_kt[3].Text = string.format("%d:%02d", math.floor(_kE / 60), _kE % 60)
				end
			end)
		end
		local _kF = {}
		function _kF:CreateTab(_kG)
			if _kG == "Home" or _kG == "Settings" then
				return _hG[_kG]
			end
			assert(not _hG[_kG], "A tab named " .. tostring(_kG) .. " already exists")
			return createTab(_kG)
		end
		function _kF:SelectTab(_kH)
			selectTab(_kH)
		end
		function _kF:Notify(_kI)
			showNotification(_kI.Title or _fY, _kI.Text or "", _kI.Duration)
		end
		function _kF:Popup(_kJ)
			showDialog({
				title = _kJ.Title or _fY,
				text = _kJ.Text or "",
				height = _kJ.Height or 250,
				primary = _kJ.Confirm or "OK",
				secondary = _kJ.Cancel or "Cancel",
				onPrimary = function(_kK, _kL)
					_kL(_kJ.Callback)
				end,
			})
		end
		function _kF:SetAccent(_kM)
			setAccent(_kM)
		end
		function _kF:SetMotion(_kN)
			motionEnabled = _kN
		end
		function _kF:SetRipples(_kO)
			ripplesEnabled = _kO
		end
		function _kF:SetNotifications(_kP)
			notificationsEnabled = _kP
		end
		function _kF:SetOpacity(_kQ)
			windowTransparency = 1 - math.clamp(_kQ, 0, 1)
			_gi.GroupTransparency = windowTransparency
		end
		function _kF:Show()
			setWindowVisible(true)
		end
		function _kF:Hide()
			setWindowVisible(false)
		end
		function _kF:Toggle()
			setWindowVisible(not _gj.Visible)
		end
		function _kF:Destroy()
			unloadUI()
		end
		function _kF:ShowLoading(_kR)
			if _hz or not _hy then
				return
			end
			_kR = _kR or {}
			_hz = true
			local function startLoading()
				_gj.Visible = false
				showLoadingScreen(_kR.Title or _fY, _kR.Steps or _b, _kR.Finish or "Welcome to the reef", function()
					_hz = false
					_gJ.Visible = false
					_gh.open()
				end)
			end
			if _gj.Visible then
				_gh.hide(startLoading)
			else
				startLoading()
			end
		end
		local function createSettingsTab()
			local _kU = createTab("Settings", true)
			_kU:Section("Look")
			_kU:Swatches({
				Name = "Accent Color",
				Desc = "Used on switches, sliders and tabs",
				Callback = setAccent,
				Colors = { colors.Aqua, rgb(92, 170, 255), rgb(120, 226, 160), colors.Sand, colors.Coral },
			})
			_kU:Slider({
				Name = "Window Opacity",
				Desc = "Lower to see the game behind",
				Min = 50,
				Max = 100,
				Default = 100,
				Suffix = "%",
				Callback = function(_kV)
					_kF:SetOpacity(_kV / 100)
				end,
			})
			_kU:Toggle({
				Name = "Ocean Motion",
				Desc = "Fish, bubbles and waves",
				Default = true,
				Callback = function(_kW)
					motionEnabled = _kW
				end,
			})
			_kU:Toggle({
				Name = "Click Ripples",
				Desc = "Water ripple when you press things",
				Default = true,
				Callback = function(_kX)
					ripplesEnabled = _kX
				end,
			})
			_kU:Section("Session")
			_kU:Toggle({
				Name = "Notifications",
				Desc = "Show messages in the corner",
				Default = true,
				Callback = function(_kY)
					notificationsEnabled = _kY
				end,
			})
			_kU:Keybind({
				Name = "Show or Hide",
				Desc = "Opens and minimizes the window",
				Default = _ga,
				Callback = function()
					_kF:Toggle()
				end,
			})
			_kU:Button({ Name = "Close", Desc = "Closes the whole UI", Action = "Close", Callback = confirmClose })
			_gb = true
			return _kU
		end
		uiConnections[#uiConnections + 1] = inputService.InputBegan:Connect(function(_kZ, _la)
			if not _la and not _gb and not _jn and _kZ.KeyCode == _ga then
				_kF:Toggle()
			end
		end)
		local _lb = createTab("Home")
		_lb:Banner({ Title = "Welcome, " .. _gq.DisplayName, Text = _fX.Subtitle or "" })
		_lb:LiveStats()
		_lb:Label("Made by ReefHub")
		_kF.Home = _lb
		_kF.Settings = createSettingsTab()
		if _fX.Accent then
			setAccent(_fX.Accent)
		end
		local function openInitialWindow()
			_hy = true
			_gh.open()
		end
		if _fX.Loading == false then
			task.defer(function()
				if uiAlive then
					openInitialWindow()
				end
			end)
		else
			local _ld = type(_fX.Loading) == "table" and _fX.Loading or {}
			showLoadingScreen(_ld.Title or _fY, _ld.Steps or _b, _ld.Finish or "Welcome to the reef", openInitialWindow)
		end
		return _kF
	end
	return uiLibrary
end)()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local localPlayer = Players.LocalPlayer
local answeringPhases = { StartingRound = true, Answering = true }
if getgenv and getgenv().__krillionHelperFree and getgenv().__krillionHelperFree.cleanup then
	pcall(getgenv().__krillionHelperFree.cleanup)
end
local savedAnswers = {
	["Name a 3D shape."] = { "Prism", "triangular prism", "rhombic dodecahedron" },
	["Name a baby animal name, like 'kitten' or 'cub'."] = { "Cygnet", "eyas", "puggle" },
	["Name a band."] = { "Nurse with Wound", "The Shaggs", "Comus" },
	["Name a basketball player."] = { "Zaid Abdul-Aziz", "Granville Waiters", "Alfonso Ford" },
	["Name a beach anywhere in the world."] = { "Praia de Mo\195\167ambique", "Playa de Gulpiyuri", "Tusan Beach" },
	["Name a berry."] = { "Lingonberry", "Cloudberry", "Tayberry" },
	["Name a bird of prey."] = { "Hook-billed Kite", "Jerdon's Baza", "Barred Honey Buzzard" },
	["Name a bird that cannot fly."] = { "Inaccessible Island rail", "New Caledonian rail", "Zapata rail" },
	["Name a bird."] = { "Rufous Scrub-bird", "Noisy Scrub-bird", "Kagu" },
	["Name a board game or card game."] = { "Gloomhaven", "Twilight Struggle", "Terra Mystica" },
	["Name a bone in the human body."] = { "Lacrimal", "lacrimal bone", "pisiform bone" },
	["Name a boxer or UFC fighter."] = { "Randy Couture", "Demetrious Johnson", "Harry Greb" },
	["Name a boy band or girl group."] = { "The Wanted", "Danity Kane", "V Factory" },
	["Name a brand of chips or crisps."] = { "Tayto", "Brannigans", "Kolios" },
	["Name a brand of shoes."] = { "Mephisto", "Kotofey", "Opananken" },
	["Name a brand of soft drink."] = { "Moxie", "Vimto", "Inca Kola" },
	["Name a breakfast cereal."] = { "Kellogg's Mueslix", "Quisp", "Team Flakes" },
	["Name a breakfast food."] = { "Kishke", "Nopales con huevos", "Murtabak" },
	["Name a breed of cat."] = { "Kurilian Bobtail", "Sokoke", "Serengeti" },
	["Name a breed of horse."] = { "Bashkir Curly", "Sable Island Horse", "Sorral" },
	["Name a bridge anywhere in the world."] = { "Puente de Alc\195\161ntara", "Keshwa Chaca", "Bosphorus Bridge" },
	["Name a capital city in Africa."] = { "Mbabane", "Lilongwe", "Bangui" },
	["Name a capital city in Asia."] = { "Dili", "Ngerulmud", "Thimphu" },
	["Name a capital city in Europe."] = { "Podgorica", "Vaduz", "Chi\200\153in\196\131u" },
	["Name a capital city in the Americas."] = { "Saint John's", "Belmopan", "Roseau" },
	["Name a capital city that starts with A."] = { "Asmara", "Ayoun el Atrous", "Aweil" },
	["Name a capital city that starts with B."] = { "Bissau", "Bangui", "Banjul" },
	["Name a capital city that starts with M."] = { "Majuro", "Moroni", "Melekeok" },
	["Name a capital city that starts with S."] = { "Sanaa", "Suva", "Sana'a" },
	["Name a capital city that starts with T."] = { "Thimphu", "Tarawa", "Tashkent" },
	["Name a car brand."] = { "Bristol", "Wiesmann", "Dartz" },
	["Name a car model (not just the brand)."] = { "Bristol Blenheim", "Zimmer Quicksilver", "Monteverdi Hai 650 F1" },
	["Name a card game."] = { "Elevens", "Nerts", "Schnapsen" },
	["Name a cartoon character."] = { "Krazy Kat", "Bimbo", "Porky Pine" },
	["Name a character from a book."] = { "Puddleglum", "Gorbo", "Bellwether" },
	["Name a character from The Simpsons."] = { "Bleeding Gums Murphy", "Dr. Marvin Monroe", "Lurleen Lumpkin" },
	["Name a chemical compound."] = { "Fluoride", "Darmstadtium hexafluoride", "Berkelium(III) iodide" },
	["Name a chemical element that starts with C."] = { "Copernicium", "Caesium", "Cadmium" },
	["Name a chemical element that starts with N."] = { "Nihonium", "Neodymium", "Praseodymium" },
	["Name a chemical element that starts with P."] = { "Praseodymium", "Protactinium", "Promethium" },
	["Name a chemical element that starts with S."] = { "Seaborgium", "Samarium", "Scandium" },
	["Name a chemical element."] = { "Tennessine", "Oganesson", "Astatine" },
	["Name a children's book."] = { "The Keeping Quilt", "The Talking Eggs", "Mufaro's Beautiful Daughters" },
	["Name a Chinese dish."] = { "Fuqi Feipian", "Ciba", "Buddha jumps over wall" },
	["Name a chocolate bar."] = { "Cherry Ripe", "Fry's Turkish Delight", "Milky Way Midnight" },
	["Name a Christmas movie."] = { "Rockefeller Center Christmas Tree", "The Christmas Tree", "Christmas Evil" },
	["Name a citrus fruit."] = { "Yuzu", "bergamot", "finger lime" },
	["Name a city in Africa."] = { "Bujumbura", "Antananarivo", "Ouagadougou" },
	["Name a city in Brazil."] = { "Itabira", "Brusque", "Parintins" },
	["Name a city in California, Texas or Florida."] = { "Calipatria", "Ochopee", "Sanderson" },
	["Name a city in China."] = { "Dongfang", "Qionghai", "Wuzhishan" },
	["Name a city in Europe that isn't a capital."] = { "Narva", "Tiraspol", "Ruse" },
	["Name a city in Germany."] = { "Lauf an der Pegnitz", "Sulzbach-Rosenberg", "V\195\182hringen" },
	["Name a city in India."] = { "Motihari", "Nongstoin", "Zunheboto" },
	["Name a city in Japan."] = { "Y\197\171bari", "Yubari", "Akiota" },
	["Name a city in Mexico."] = { "Tlaxiaco", "Xalapa", "Comit\195\161n" },
	["Name a city in the United States."] = { "Chugwater", "Zap", "Bazine" },
	["Name a city or town in France."] = { "Villeneuve-d'Ascq", "Saint-Jean-Pied-de-Port", "Firminy" },
	["Name a city or town in Italy."] = { "Trivento", "Bagnasco", "Vastogirardi" },
	["Name a city or town in Spain."] = { "Alaejos", "Buitrago del Lozoya", "Cangas de On\195\173s" },
	["Name a city that has hosted the Olympic Games."] = { "Garmisch-Partenkirchen", "Cortina d'Ampezzo", "Sapporo" },
	["Name a city tourists love to visit."] = { "Tirana", "Sarajevo", "Ulaanbaatar" },
	["Name a city with over a million people."] = { "Mogadishu", "Kinshasa", "Faisalabad" },
	["Name a classical composer."] = {
		"Nikolai Roslavets",
		"Joseph Martin Kraus",
		"Mieczys\197\130aw Kar\197\130owicz",
	},
	["Name a clothing brand."] = { "Cactus Plant Flea Market", "Kapital", "Visvim" },
	["Name a coastal city."] = { "Ushuaia", "Tuktoyaktuk", "Dikson" },
	["Name a cocktail or mocktail."] = { "Ti' Punch", "The Stinger", "Bumbo" },
	["Name a collective noun for animals, like 'a pride of lions'."] = {
		"A parliament of owls",
		"a murder of crows",
		"a smack of jellyfish",
	},
	["Name a colour that starts with P."] = { "Puce", "Persimmon", "Pewter" },
	["Name a colour."] = { "Falu red", "Xanadu", "Gamboge" },
	["Name a colourful bird."] = { "Gurney's pitta", "Rufous-headed Hornbill", "Fuertes's Parrot" },
	["Name a compliment you could give someone."] = {
		"You're elegant",
		"You have a kind spleen",
		"Your philtrum is elegant",
	},
	["Name a constellation of the zodiac."] = { "Cancer", "Capricornus", "Scorpius" },
	["Name a constellation."] = { "Mensa", "Reticulum", "Norma" },
	["Name a country in Africa."] = {
		"Sao Tome and Principe",
		"S\195\163o Tom\195\169 and Pr\195\173ncipe",
		"Eswatini",
	},
	["Name a country in Asia."] = { "Brunei", "Timor-Leste", "Bhutan" },
	["Name a country in Europe."] = { "Vatican City", "San Marino", "Liechtenstein" },
	["Name a country in North or Central America (including the Caribbean)."] = { "Mexico", "Cuba", "Canada" },
	["Name a country in Oceania."] = { "Nauru", "Tuvalu", "Palau" },
	["Name a country in South America."] = { "Guyana", "Trinidad and Tobago", "Panama" },
	["Name a country music singer."] = { "Ken Mellons", "Dude Mowrey", "Kevin Sharp" },
	["Name a country that borders China."] = { "Bhutan", "Laos", "Tajikistan" },
	["Name a country that has played in the FIFA World Cup."] = { "Indonesia", "Dutch East Indies", "Zaire" },
	["Name a country that starts with A."] = { "Antigua and Barbuda", "Afghanistan", "Azerbaijan" },
	["Name a country that starts with B."] = { "Belize", "Bhutan", "Brunei" },
	["Name a country that starts with C."] = { "Cabo Verde", "C\195\180te d'Ivoire", "Central African Republic" },
	["Name a country that starts with G."] = { "Guinea-Bissau", "Gambia", "Grenada" },
	["Name a country that starts with I."] = { "Ivory Coast", "Isle of Man", "Indonesia" },
	["Name a country that starts with L."] = { "Lithuania", "Libya", "Lebanon" },
	["Name a country that starts with M."] = { "Marshall Islands", "Montserrat", "Micronesia" },
	["Name a country that starts with N."] = { "Nauru", "Nagorno-Karabakh", "Niue" },
	["Name a country that starts with P."] = { "Palestine", "Pitcairn Islands", "Papua New Guinea" },
	["Name a country that starts with S."] = {
		"Sao Tome and Principe",
		"Saint Kitts and Nevis",
		"Saint Vincent and the Grenadines",
	},
	["Name a country that starts with T."] = { "Togo", "Tuvalu", "Turkmenistan" },
	["Name a country with a Mediterranean coastline."] = { "Montenegro", "Bosnia and Herzegovina", "Slovenia" },
	["Name a country."] = { "Nauru", "Niue", "Tuvalu" },
	["Name a creature that lives in the sea."] = { "Vampire squid", "Barreleye", "Dumbo octopus" },
	["Name a cricket player or team."] = {
		"Kenya National Cricket Team",
		"Netherlands national cricket team",
		"Rashid Khan",
	},
	["Name a currency."] = { "Kip", "Ngultrum", "Lilangeni" },
	["Name a dance or dance style."] = { "Schuhplattler", "Bikutsi", "Khon" },
	["Name a DC character."] = { "The Joker", "Batman", "Harley Quinn" },
	["Name a DC superhero."] = { "Batman", "Wonder Woman", "Superman" },
	["Name a desert."] = { "Lut", "Dasht-e Lut", "Atacama" },
	["Name a dessert."] = { "Mochi ice cream", "spotted dick", "funeral potatoes" },
	["Name a dinosaur."] = { "Xiaotingia", "Epidendrosaurus", "Xixianykus" },
	["Name a dish made mainly from potatoes."] = { "Kugelis", "R\195\182sti", "Colcannon" },
	["Name a Disney character."] = { "Koda", "Orville", "Vixey" },
	["Name a DJ or electronic music producer."] = { "Donato Dozzy", "Rrose", "Vladislav Delay" },
	["Name a dog breed that starts with B."] = { "Broholmer", "Blue Lacy", "Briquet Griffon Vendeen" },
	["Name a dog breed."] = { "Otterhound", "Chinook", "Dandie Dinmont Terrier" },
	["Name a fairy tale."] = { "The Tinderbox", "The Snow Queen", "The Juniper Tree" },
	["Name a famous actor or actress."] = { "Uta Hagen", "Theodore Bikel", "Fay Bainter" },
	["Name a famous album."] = { "Trout Mask Replica", "Metal Machine Music", "Philosophy of the World" },
	["Name a famous animal character from a movie, show or book."] = { "Babe", "Baloo", "Shere Khan" },
	["Name a famous athlete."] = { "Milo of Croton", "Charlotte Cooper", "Alfredo Di St\195\169fano" },
	["Name a famous author."] = { "ET Hoffmann", "E. T. A. Hoffmann", "Kobo Abe" },
	["Name a famous bay, gulf or harbour."] = { "Golfo de Fonseca", "Bay of Bothnia", "Gulf of Carpentaria" },
	["Name a famous canyon, gorge or valley."] = { "Waimea Canyon", "Fish River Canyon", "Colca Canyon" },
	["Name a famous castle or palace."] = { "Pena Palace", "Alcazar of Segovia", "Bran Castle" },
	["Name a famous cave or cave system."] = { "Krubera Cave", "Lechuguilla Cave", "Sistema Cheve" },
	["Name a famous drummer."] = { "Pete Sandoval", "Dave Lombardo", "Bill Ward" },
	["Name a famous explorer."] = { "Ibn Battuta", "Zheng He", "Pytheas" },
	["Name a famous forest or rainforest."] = {
		"Daintree Rainforest",
		"Valdivian temperate forest",
		"Taiheiyo evergreen forest",
	},
	["Name a famous guitarist."] = { "Sonny Sharrock", "Derek Bailey", "Fred Frith" },
	["Name a famous historical battle."] = { "Battle of Dien Bien Phu", "Battle of Adwa", "Battle of Talas" },
	["Name a famous inventor."] = { "Charles Babbage", "Nicolaus Otto", "George Stephenson" },
	["Name a famous landmark."] = { "Tianjin Mountains", "Socotra Dragon Trees", "Tianzi Mountains" },
	["Name a famous mountain."] = { "Gangkhar Puensum", "K2", "Aconcagua" },
	["Name a famous museum."] = { "Museo Larco", "Kunsthistorisches Museum", "Museo Nacional de Antropolog\195\173a" },
	["Name a famous novel."] = { "The Sot-Weed Factor", "Oblomov", "The Mabinogion" },
	["Name a famous painter."] = { "Kobayashi Kiyochika", "Ivan Aivazovsky", "Kuzma Petrov-Vodkin" },
	["Name a famous painting."] = { "The Raft of the Medusa", "Nighthawks", "The Persistence of Memory" },
	["Name a famous person from ancient history."] = { "Bagoas", "Ctesias", "Onesicritus" },
	["Name a famous pirate, real or fictional."] = { "Bartholomew Roberts", "Edward Low", "Henry Every" },
	["Name a famous real robot or AI."] = { "Shakey", "WABOT-1", "Unimate" },
	["Name a famous scientist."] = { "Fritz Zwicky", "Lise Meitner", "Chien-Shiung Wu" },
	["Name a famous streamer or YouTuber."] = { "Vinesauce Vinny", "Criken", "Sips" },
	["Name a famous street anywhere in the world."] = { "Rue de la Bouteillerie", "Haji Lane", "Carrer del Bisbe" },
	["Name a famous TV family."] = { "The Douglases", "The Clampetts", "The Seavers" },
	["Name a famous weapon or item from a video game."] = { "Lancer", "Cerebral Bore", "Dubstep Gun" },
	["Name a farm animal."] = { "Zebu", "Mule", "Water buffalo" },
	["Name a fast food chain."] = { "Jollibee", "Mos Burger", "Lotteria" },
	["Name a fighting game character."] = { "Rila", "Ryoko", "Bao" },
	["Name a fish people eat."] = { "Sablefish", "Wolffish", "Burbot" },
	["Name a fish."] = { "Coelacanth", "Viperfish", "Snailfish" },
	["Name a flower."] = { "Sarcodes sanguinea", "Wurmbea dioica", "Lachenalia viridiflora" },
	["Name a food that tastes sour."] = { "Kashk", "Kokum", "Bilimbi" },
	["Name a football (soccer) club."] = { "FC Andorra", "Vejle BK", "FC Santa Coloma" },
	["Name a football (soccer) player."] = { "Mirlind Daku", "Bakery Jatta", "Almen Abdi" },
	["Name a Formula 1 driver."] = { "Roberto Merhi", "Michael Bartels", "Giedo van der Garde" },
	["Name a Fortnite skin, weapon or location."] = { "Spire Assassin", "Brilliant Bomber", "The Device" },
	["Name a French dish."] = { "Baeckeoffe", "Pounti", "Millas" },
	["Name a fruit that starts with P."] = { "Pequi", "Pulasan", "Plinia" },
	["Name a fruit."] = { "Jabuticaba", "Pulasan", "Safou" },
	["Name a galaxy, nebula or star cluster."] = { "I Zwicky 18", "Andromeda Galaxy", "Andromeda I" },
	["Name a game in The Legend of Zelda series."] = {
		"Tingle's Rosy Rupeeland",
		"Freshly-Picked Tingle's Rosy Rupeeland",
		"Link's Crossbow Training",
	},
	["Name a game series made by Nintendo."] = { "Pok\195\169mon", "Super Mario Bros", "Super Mario" },
	["Name a gemstone."] = { "Poudretteite", "Jeremejevite", "Serendibite" },
	["Name a god or goddess from mythology."] = { "Tumatauenga", "Tu Matauenga", "Ai Tupua" },
	["Name a golfer."] = { "Bobby Locke", "Horton Smith", "Tommy Armour" },
	["Name a Greek god or goddess."] = { "Achlys", "Melinoe", "Iapetus" },
	["Name a green vegetable."] = { "Romanesco", "Luffa", "Kohlrabi" },
	["Name a gym exercise."] = { "Zercher squat", "Jefferson curl", "Sots press" },
	["Name a Harry Potter character."] = { "Millicent Bulstrode", "Eloise Midgen", "Wilhelmina Grubbly-Plank" },
	["Name a herb or spice."] = { "Zedoary", "Grains of Selim", "Kokum" },
	["Name a herb."] = { "Epazote", "Salad burnet", "Lovage" },
	["Name a hero or monster from Greek mythology."] = { "Eurytion", "Agrius", "Hippolytus" },
	["Name a hobby."] = { "Slinky collecting", "Zymurgy", "Letterboxing" },
	["Name a holiday or festival."] = { "Up Helly Aa", "Mummering", "Las Fallas" },
	["Name a horror movie."] = { "The Curse of Frankenstein", "The Black Cat", "The Masque of the Red Death" },
	["Name a horror video game."] = { "Kuon", "Rule of Rose", "Call of Cthulhu Dark Corners" },
	["Name a hot drink."] = { "Tea", "Sassafras tea", "Pine needle tea" },
	["Name a household appliance."] = { "Cider press", "Pasta drying rack", "Radiator humidifier" },
	["Name a household chore."] = { "Reaming gutters", "Cleaning the gutters", "Darning socks" },
	["Name a houseplant."] = { "Hoya linearis", "Epidendrum sect. Sarcophylla", "Sarcophylla" },
	["Name a James Bond film."] = { "Never Say Never Again", "Casino Royale 1967", "On Her Majesty's Secret Service" },
	["Name a Japanese dish."] = { "Kiritanpo", "Inobuta nabemono", "Karasumi" },
	["Name a job kids dream of having."] = { "Lighthouse keeper", "Paleontologist", "Foley Artist" },
	["Name a job that comes with a uniform."] = { "Lighthouse keeper", "crossing guard", "beefeater" },
	["Name a job that starts with C."] = { "Chionophile", "Chandler", "Colporteur" },
	["Name a job that starts with P."] = { "Pettifogger", "Piscatrix", "Percher" },
	["Name a job that starts with S."] = { "Shoe maker", "Scabbler", "Snagger" },
	["Name a job."] = { "Knocker-up", "Lector", "Gong farmer" },
	["Name a K-pop group."] = { "MONT", "M.O.N.T", "MustB" },
	["Name a kids' TV show."] = { "Tutenstein", "Pecola", "The Big Comfy Couch" },
	["Name a king or queen from history."] = { "Ariarathes V", "Rhodogune of Parthia", "Eadwig" },
	["Name a lake anywhere in the world."] = { "Disappointment Lake", "Lake Disappointment", "Don Juan Pond" },
	["Name a lake."] = { "Lake Khanka", "Lake Toba", "Lake Turkana" },
	["Name a landlocked country."] = { "Vatican City", "San Marino", "Lesotho" },
	["Name a language that starts with S."] = { "Svan language", "Svan", "Selkup" },
	["Name a language."] = { "Saterland Frisian", "Icelandic Sign Language", "Ainu" },
	["Name a legendary figure or folk hero."] = { "Kullervo", "Baba Yaga", "Anansi" },
	["Name a love song."] = { "Ivy", "Valentine", "The Book of Love" },
	["Name a mammal."] = { "Sumatran Rhinoceros", "Hirola", "Amami rabbit" },
	["Name a Mario character."] = { "Toadette", "Waluigi", "Rosalina" },
	["Name a marsupial."] = { "Numbat", "Dibbler", "Kowari" },
	["Name a martial art or combat sport."] = { "Bajutsu", "Taekkyeon", "Vovinam" },
	["Name a Marvel character."] = { "Willie Lumpkin", "Ch'od", "Zzzax" },
	["Name a Marvel movie."] = { "Howard the Duck", "The Punisher", "Captain America" },
	["Name a Marvel superhero."] = { "3-D Man", "Jack of Hearts", "Woodgod" },
	["Name a metallic element."] = { "Copper", "Iron", "Gold" },
	["Name a Mexican dish."] = { "Tlacoyo", "Tlacoyos", "Pozol" },
	["Name a Minecraft biome."] = { "Deep Dark", "Mushroom Fields", "Eroded Badlands" },
	["Name a Minecraft block or item."] = { "Dragon egg", "Barrier Block", "Debug Stick" },
	["Name a Minecraft mob."] = { "Killer Bunny", "Illusioner", "Giant" },
	["Name a mobile game."] = { "Ridiculous Fishing", "Sneaky Sasquatch", "Device 6" },
	["Name a moon in our solar system."] = { "Daphnis", "S/2004 N 1", "Telesto" },
	["Name a moon of Jupiter or Saturn."] = { "Bebhionn", "Aegir", "Hyrrokkin" },
	["Name a mountain range."] = { "Sierra de la Macarena", "Kunlun", "Great Karasberg" },
	["Name a movie genre."] = { "Mumblecore", "Mumblegore", "Densetsu" },
	["Name a movie released before 1980."] = { "The Golem", "Mafioso", "The Saphead" },
	["Name a movie that won the Oscar for Best Picture."] = { "The Broadway Melody", "Cimarron", "Cavalcade" },
	["Name a movie villain."] = { "Pearl", "Krug", "Warlock" },
	["Name a movie with an animal as the main character."] = {
		"The Cat from Outer Space",
		"Rooster Cogburn",
		"The Adventure of Milo and Otis",
	},
	["Name a muscle in the human body."] = { "Stapedius", "Sartorius", "Levator palpebrae superioris" },
	["Name a music festival."] = { "Tanglewood", "Sziget", "Roskilde" },
	["Name a music genre."] = { "Lowercase", "Wizard rock", "Zeuhl" },
	["Name a musical instrument."] = { "Basset horn", "Ondes Martenot", "Serpent" },
	["Name a mythical creature."] = { "Tarasque", "Bakunawa", "Ahuizotl" },
	["Name a national capital city."] = { "Sri Jayawardenepura Kotte", "Yamoussoukro", "Ngerulmud" },
	["Name a national park."] = {
		"Kosterhavet National Park",
		"Sarek National Park",
		"Vatnaj\195\182kull National Park",
	},
	["Name a Netflix original series."] = { "Maniac", "The Innocents", "Collateral" },
	["Name a Nintendo character."] = { "Tamago", "Tamagon", "Sukapon" },
	["Name a Nintendo console."] = { "Game & Watch", "Pokemon Mini", "Virtual Boy" },
	["Name a Nintendo Switch game."] = { "Norn9: Var Commons", "World's End Club", "Gnosia" },
	["Name a nocturnal animal."] = { "Kakapo", "Aye-aye", "Solendon" },
	["Name a non-alcoholic drink."] = { "Tepache", "Shrub", "Switchel" },
	["Name a Norse god or goddess."] = { "Mimir", "Nott", "Forseti" },
	["Name a nursery rhyme."] = { "The Death and Burial of Cock Robin", "The Queen of Hearts", "The Man in the Moon" },
	["Name a part of a cell."] = { "Glyoxysome", "Weibel-Palade body", "Kinetochore" },
	["Name a part of the human body."] = { "Arachnoid mater", "glomus jugulare", "habenula" },
	["Name a part or organ of the human body."] = { "Islets of Langerhans", "Haversian canal", "Arachnoid mater" },
	["Name a party game or playground game."] = { "Sardines", "Killer", "Mafia" },
	["Name a percussion instrument."] = { "Vibraslap", "Waterphone", "G\195\188iro" },
	["Name a philosopher."] = { "Caius Musonius Rufus", "Gaius Musonius Rufus", "Wang Chong" },
	["Name a phone app."] = { "Bump", "Yo", "Secret" },
	["Name a phone brand."] = { "Vertu", "Doogee", "Ulefone" },
	["Name a piece of furniture."] = { "Prie-dieu", "chatelaine", "schrank" },
	["Name a piece of sports equipment."] = { "Flippers", "Flipper", "Gillie brogues" },
	["Name a Pixar character."] = { "Buttercup", "Jellylemons", "Dot" },
	["Name a Pixar movie."] = { "Lava", "Tokyo Mater", "Dancing with the Stars" },
	["Name a pizza topping."] = { "Corn", "Fiddlehead ferns", "Canned corn" },
	["Name a place in New Zealand (town, city or suburb)."] = { "Whakapapa Village", "Waitangi", "Nightcaps" },
	["Name a place people go on holiday."] = { "Tristan da Cunha", "Svalbard", "Pitcairn Islands" },
	["Name a play by Shakespeare."] = { "King John", "Henry VIII", "Timon of Athens" },
	["Name a Pok\195\169mon that starts with C."] = { "Corsola", "Crustle", "Carnivine" },
	["Name a Pok\195\169mon that starts with G."] = { "Gholdengo", "Grafaiai", "Glimmora" },
	["Name a Pok\195\169mon that starts with M."] = { "Mewtwo", "Magikarp", "Machamp" },
	["Name a Pok\195\169mon that starts with P."] = { "Poliwag", "Patrat", "Pikipek" },
	["Name a Pok\195\169mon that starts with S."] = { "Seel", "Swalot", "Stonjourner" },
	["Name a Pok\195\169mon type."] = { "Stellar", "???", "Shadow" },
	["Name a Pok\195\169mon."] = { "Charizard", "Bulbasaur", "Pikachu" },
	["Name a popular name for a pet dog."] = { "Fenton", "Sybil", "Pippin" },
	["Name a position in any team sport."] = {
		"Dragon boat sweep",
		"Wheelchair rugby point guard",
		"Kabaddi corner defender",
	},
	["Name a prehistoric creature."] = { "Opabinia", "Hallucigenia", "Anomalocaris" },
	["Name a prime minister from any country."] = { "Kriangsak Chamanan", "Kyriakos Mitsotakis", "Muhammad Morsi" },
	["Name a professional sports league."] = {
		"Kontinental Hockey League",
		"Liga MX Femenil",
		"ASEAN Basketball League",
	},
	["Name a programming language."] = { "Mercury", "Idris", "ATS" },
	["Name a racing video game."] = { "Motor Toon Grand Prix 2", "Rally Cross 2", "Power Shovel" },
	["Name a rapper."] = { "Silkk the Shoker", "Silkk the Shocker", "J-Rocc" },
	["Name a reality TV show."] = { "The Great Pottery Throwdown", "The Great Pottery Throw Down", "Forged in Fire" },
	["Name a red fruit."] = { "Ackee", "Tamarillo", "Mombin" },
	["Name a religion or belief system."] = { "Yazidism", "Mandaeism", "Samaritanism" },
	["Name a reptile or amphibian."] = { "Kihansi Spray Toad", "Boulenger's caecilian", "Gharial" },
	["Name a restaurant chain."] = { "Cluck-U Chicken", "The Varsity", "Skyline Chili" },
	["Name a river."] = { "Ksar El Kebir", "Murgab River", "Murgab" },
	["Name a Roblox experience (game)."] = { "The Intrepid", "Sailing Adventures", "Guts and Blackpowder" },
	["Name a robot from a movie or TV show."] = { "Illegal Alien", "Tik-Tok", "H.E.L.P.eR." },
	["Name a role-playing video game."] = { "Aleshar: World of Ice", "The Magic Candle", "Dark Sun: Shattered Lands" },
	["Name a Roman god or goddess."] = { "Cacus", "Cardea", "Robigus" },
	["Name a root vegetable."] = { "Scorzonera", "Hamburg parsley", "Tigernut" },
	["Name a rugby team, club or national."] = { "Griqualand West", "Tasman", "Bath Queens" },
	["Name a sauce or condiment."] = { "Garlic aioli", "Black garlic aioli", "Mushroom ketchup" },
	["Name a school subject."] = { "Sorbian studies", "Kalmyk language", "Patristics" },
	["Name a shade of blue."] = { "Zaffre", "Falu blue", "Smalt" },
	["Name a shade of green."] = { "Xanadu", "Feldgrau", "Hooker's Green" },
	["Name a shade of red."] = { "Falu red", "Cinnabar", "Puce" },
	["Name a shape."] = {
		"Gyroelongated Square Bipyramid",
		"Metabidiminished icosahedron",
		"Triangular hebesphenorotunda",
	},
	["Name a shooter video game."] = { "Redneck Rampage", "Zero Tolerance", "Kileak: The DNA Imperative" },
	["Name a sitcom."] = { "The Charmings", "Mr. Rhodes", "The Torkelsons" },
	["Name a skateboarding trick."] = { "No Comply 360 Shove-It", "Laser Flip", "Varial Heelflip" },
	["Name a skill you can learn."] = { "N\195\165lebinding", "Nalbinding", "Pysanky" },
	["Name a skyscraper."] = { "Lakhta Center", "Makkah Royal Clock Tower", "Ping An Finance Center" },
	["Name a social media app."] = { "Vero", "CloutHub", "Gapo" },
	["Name a solo singer."] = { "Klaus Nomi", "Sainkho Namtchylak", "Diamanda Gal\195\161s" },
	["Name a song by a rapper."] = {
		"Slick Rick - Behind Bars",
		"Kool Moe Dee - Wild Wild West",
		"Masta Ace - Sittin' on Chrome",
	},
	["Name a song by The Beatles."] = { "Dig It", "Wild Honey Pie", "Revolution 9" },
	["Name a song from a Disney movie."] = { "Heffalumps and Woozles", "The Bells of Notre Dame", "Savages" },
	["Name a song from the 1980s."] = { "Beat Box", "Shark Walk", "Dirty Water Ocean" },
	["Name a song that's been a number one hit."] = { "Mule Skinner Blues", "Bongo Bong", "Chantilly Lace" },
	["Name a song with a colour in its title."] = { "Chartreuse", "Flaming Red", "Tangerine" },
	["Name a Sonic the Hedgehog character."] = { "Ray the Flying Squirrel", "Mighty the Armadillo", "Honey the Cat" },
	["Name a soup."] = { "Sopa de Mondongo", "Cullen skink", "Callaloo" },
	["Name a source of energy."] = { "Tidal lagoon", "Blue energy", "Osmotic power" },
	["Name a space mission or spacecraft."] = { "Deep Space 1", "Hayabusa2", "New Horizons" },
	["Name a spicy food."] = { "Siling labuyo", "Piri piri", "Gochugaru" },
	["Name a SpongeBob SquarePants character."] = { "Scooter", "Mable", "Harold SquarePants" },
	["Name a sport played with a ball."] = { "Jokgu", "Buzkashi", "Kin-Ball" },
	["Name a sport played with a racket, bat or stick."] = { "Jokari", "Stoolball", "Pes\195\164pallo" },
	["Name a sport that starts with B."] = { "Buzkashi", "Bandy", "Bossaball" },
	["Name a sport that uses a ball."] = { "Buzkashi", "Jokgu", "Bossaball" },
	["Name a sport."] = { "Buzkashi", "Jai alai", "Sepak takraw" },
	["Name a sports stadium."] = { "Estadio Municipal de Butarque", "Stade Francis-Le Ble", "Estadio El Alcoraz" },
	["Name a sports video game."] = { "Backbreaker", "Rugby League 3", "Fox Sports College Hoops 99" },
	["Name a stage musical."] = { "The Capeman", "Wonderful Town", "The Fix" },
	["Name a star other than the Sun."] = { "Gliese 710", "Methuselah Star", "Tabby's Star" },
	["Name a Star Wars character."] = { "Wedge Antilles", "Theron Nett", "Daultay Dofine" },
	["Name a streaming service or TV channel."] = { "CuriosityStream", "Nebula", "MHz Choice" },
	["Name a street food from anywhere in the world."] = { "Kokore\195\167", "Murtabak", "Bhel puri" },
	["Name a string instrument."] = { "Baryton", "Tromba marina", "Arpeggione" },
	["Name a style or type of pizza."] = { "Pizza Capricciosa", "Pizza quattro formaggi", "Pizza bianca" },
	["Name a suburb or neighbourhood of a big city."] = { "Bombo", "Nkolbisson", "Gogoladzeebi" },
	["Name a superhero movie."] = { "The Amazing Bulk", "The Pumaman", "Condorman" },
	["Name a superhero that starts with S."] = { "Spawn", "Steel", "Savage Dragon" },
	["Name a superhero."] = { "Brother Power the Geek", "Arm Fall Off Boy", "Matter-Eater Lad" },
	["Name a supermarket chain."] = { "Piggly Wiggly", "Wegmans", "H-E-B" },
	["Name a superpower."] = { "Retrocognition", "Temporal Stasis", "Omnilinguism" },
	["Name a superstition."] = { "Klazomancy", "Alectryomancy", "Myomancy" },
	["Name a sweet or candy."] = { "Turr\195\179n de Jijona", "Pasteli", "Kuih wajik" },
	["Name a Taylor Swift song."] = { "Sweeter Than Fiction", "Ronan", "Only The Young" },
	["Name a team sport."] = { "Kabaddi", "Sepak takraw", "Bandy" },
	["Name a tech company."] = { "Shenzhen Mindray", "Rigetti Computing", "Gorilla Glass" },
	["Name a tennis player."] = { "Nicolas Massu", "Ramesh Krishnan", "Younes El Aynaoui" },
	["Name a Thai dish."] = { "Gaeng Kradang", "Khao Yam Pak Tai", "Nam Phrik Maeng Da" },
	["Name a theme park or amusement park."] = { "Bakken", "Tivoli Gardens", "Bonbon Land" },
	["Name a tool that starts with S."] = { "Spokeshave", "sleever", "sickle" },
	["Name a tool."] = { "Spokeshave", "burnisher", "scrimshaw awl" },
	["Name a town or city in Australia."] = { "Eulo", "Windorah", "Mallacoota" },
	["Name a town or city in Canada."] = { "Kugluktuk", "Tsiigehtchic", "Bella Bella" },
	["Name a town or city in the United Kingdom."] = { "Newtown St Boswells", "Machynlleth", "Kirton in Lindsey" },
	["Name a toy."] = { "Squirmles", "Wooly Willy", "Slinky Dog" },
	["Name a tropical fruit."] = { "Bacuri", "Mamey sapote", "Soursop" },
	["Name a type of bread."] = { "Kalpudding", "Pumpernickel rye", "Pain de mie" },
	["Name a type of cake."] = { "Buccellato", "Lamington", "Kue Lapis" },
	["Name a type of cheese."] = { "Banon cheese", "Banon", "Humboldt Fog" },
	["Name a type of cloud."] = { "Cataractagenitus", "Homomutatus", "Homogenitus" },
	["Name a type of coffee drink."] = { "C\195\160 Ph\195\170 Mu\225\187\145i", "Eiskaffee", "Bica" },
	["Name a type of cookie or biscuit."] = { "Koulourakia", "Abernethy biscuit", "Garibaldi biscuit" },
	["Name a type of footwear."] = { "Tabi Boots", "Waders", "Espadrilles" },
	["Name a type of mushroom or fungus."] = { "Xylaria polymorpha", "Tremella fuciformis", "Clathrus archeri" },
	["Name a type of natural disaster."] = { "Limnic eruption", "lahar", "j\195\182kulhlaup" },
	["Name a type of noodle or noodle dish."] = { "Fideos", "Kelp noodles", "Sotanghon" },
	["Name a type of nut."] = { "Water caltrop", "cyperus esculentus", "sacha inchi" },
	["Name a type of pasta."] = { "Fregola", "Fregula", "Pillus" },
	["Name a type of pie."] = { "Shoofly pie", "Chess pie", "Buko pie" },
	["Name a type of rock or mineral."] = { "Poudretteite", "Glass", "Painite" },
	["Name a type of salad."] = { "Ugandan kachumbari", "Finnish rosolli", "Sundal" },
	["Name a type of sandwich."] = { "Gatsby", "Bauru", "Horseshoe" },
	["Name a type of shark."] = { "Megamouth shark", "Cookiecutter shark", "Greenland shark" },
	["Name a type of sushi or sushi ingredient."] = { "Pickled ginger", "Gari", "Kampyo" },
	["Name a type of tea."] = { "Lishan Oolong", "Kukicha", "Genmaicha" },
	["Name a type of tree."] = { "Linden", "Piggyback basswood", "Wollemi pine" },
	["Name a type of weather."] = { "Derecho", "Haboob", "Graupel" },
	["Name a type of whale or dolphin."] = { "Vaquita", "Hector's dolphin", "Baiji" },
	["Name a unit of measurement."] = { "Svedberg unit", "svedberg", "jansky" },
	["Name a US president."] = { "Chester A. Arthur", "Benjamin Harrison", "Rutherford B. Hayes" },
	["Name a US state that starts with M."] = { "Maryland", "Missouri", "Mississippi" },
	["Name a US state that starts with N."] = { "New Hampshire", "North Dakota", "New Mexico" },
	["Name a US state."] = { "Michigan", "Vermont", "Wyoming" },
	["Name a vegetable that starts with C."] = { "Chayote", "Celeriac", "Cardoon" },
	["Name a vegetable."] = { "Lotus root", "Tinda", "Salsify" },
	["Name a vehicle that flies."] = { "Bristol Belvedere", "Fairey Rotodyne", "Horten Ho 229" },
	["Name a vehicle that starts with S."] = { "Sulky", "Scow", "Sampan" },
	["Name a vehicle that travels on water."] = { "Dhow", "Coracle", "Bateau" },
	["Name a vehicle."] = { "Bombardier Iltis", "M35 deuce", "Kubelwagen" },
	["Name a venomous animal."] = { "Irukandji jellyfish", "Greater weever", "Gila monster" },
	["Name a video game character."] = { "Ryo Hazuki", "Kazuma Kiryu", "Abe" },
	["Name a video game company."] = { "Falcom", "Nihon Falcom", "Compile Heart" },
	["Name a video game console."] = { "Bally Astrocade", "Casio PV-1000", "Epoch Super Cassette Vision" },
	["Name a video game that starts with C."] = { "Culdcept", "Cubivore", "Crimson Shroud" },
	["Name a video game that starts with M."] = { "Mystery Dungeon: Shiren", "Majin Tensei", "Metal Walker" },
	["Name a video game that starts with P."] = { "Plok!", "Panic!", "Puggsy" },
	["Name a video game that starts with S."] = { "Spacewar!", "Sea Wolf", "Sinistar" },
	["Name a video game villain."] = { "Belome", "Kefka", "Dark Fact" },
	["Name a video game."] = { "Moonbase Commander", "E.V.O.: Search for Eden", "Kileak: The DNA Imperative" },
	["Name a volcano."] = { "Mount Erebus", "Ol Doinyo Lengai", "Socorro" },
	["Name a water sport."] = { "Underwater hockey", "Buzkashi", "Octopush" },
	["Name a waterfall."] = { "Barehipani Falls", "Nohkalikai Falls", "Dudhsagar Falls" },
	["Name a website."] = { "Neopets", "Bluesky Social", "Rate Your Music" },
	["Name a wind or brass instrument."] = { "Serpent", "ophicleide", "sarrusophone" },
	["Name a winter sport."] = { "Bandy", "Skijoring", "Wok racing" },
	["Name a word that rhymes with 'bee'."] = { "Banshee", "Peewee", "Chablis" },
	["Name a word that rhymes with 'cat'."] = { "Bat", "squat", "plait" },
	["Name a word that rhymes with 'day'."] = { "Sourdough", "Seguidilla", "faraway" },
	["Name a word with more than 12 letters."] = {
		"Institutionalization",
		"counterrevolutionaries",
		"uncharacteristically",
	},
	["Name a world leader, past or present."] = {
		"Khertek Anchimaa-Toka",
		"S\195\188khbaataryn Yanjmaa",
		"Sylvanus Olympio",
	},
	["Name a yoga pose."] = { "Tortoise pose", "Maksikanagasana", "Kurmasana" },
	["Name an airport."] = { "Chubu Centrair", "Nursultan Nazarbayev", "Blaise Diagne" },
	["Name an ancient civilisation or empire."] = { "Kushan Empire", "Mitanni", "Champa" },
	["Name an ancient wonder or ancient site."] = { "Sacsayhuam\195\161n", "Great Zimbabwe", "Nazca Lines" },
	["Name an animal native to Africa."] = { "Aardwolf", "Dugong", "Riverine rabbit" },
	["Name an animal people keep as a pet."] = { "Pac-Man frog", "Pacman frog", "Axolotl" },
	["Name an animal that hibernates."] = { "Edible dormouse", "Ussuri brown bear", "Daurian ground squirrel" },
	["Name an animal that lives in Australia."] = {
		"Kroombit Tinker Frog",
		"Northern Hairy-nosed Wombat",
		"Leadbeater's Possum",
	},
	["Name an animal that lives in or around a pond."] = { "Water strider", "Pond skater", "Whirligig beetle" },
	["Name an animal that lives in the jungle or rainforest."] = { "K\196\129k\196\129p\197\141", "Kakapo", "Saola" },
	["Name an animal that lives somewhere icy or polar."] = {
		"Alaskozetes antarcticus",
		"Gymnodactylus araneoides",
		"Nanuqsaurus",
	},
	["Name an animal that starts with B."] = { "Binturong", "Bettong", "Bilby" },
	["Name an animal that starts with C."] = { "Caecilian", "coati", "cuscus" },
	["Name an animal that starts with G."] = { "Guereza", "Genet", "Grison" },
	["Name an animal that starts with H."] = { "Hoatzin", "Hyrax", "Hagfish" },
	["Name an animal that starts with M."] = { "Mulgara", "Monito del monte", "Matschie's tree kangaroo" },
	["Name an animal that starts with P."] = { "Pudu", "Pronghorn", "Paca" },
	["Name an animal that starts with R."] = { "Rhynchocyon petersi", "Romerolagus diazi", "Rhinoderma darwinii" },
	["Name an animal that starts with S."] = { "Solenodon", "Saola", "Solenopsis" },
	["Name an animal that starts with T."] = { "Tuatara", "Tarsier", "Tenrec" },
	["Name an animal that starts with W."] = { "Woylie", "Wobbegong", "Wallaroo" },
	["Name an animal with horns or antlers."] = { "Saiga", "Saiga antelope", "Gerenuk" },
	["Name an animal with spots."] = { "Quoll", "Saiga antelope", "Serval" },
	["Name an animal with stripes."] = { "Lowland Streaked Tenrec", "Bongo", "Numbat" },
	["Name an animal you'd see at a zoo."] = { "Saiga Antelope", "Gerenuks", "Okapi" },
	["Name an animal."] = { "Dhole", "Kha-nyou", "Saola" },
	["Name an animated movie."] = { "The Thief and the Cobbler", "Gandahar", "Allegro Non Troppo" },
	["Name an animated TV series."] = { "The Critic", "The Maxx", "Spawn" },
	["Name an anime series."] = { "Kaiba", "Kemonozume", "Yurei Deco" },
	["Name an astronaut."] = { "Vance Brand", "Rusty Schweickart", "Karol Bobko" },
	["Name an Egyptian god or goddess."] = { "Menhit", "Iunit", "Hedetet" },
	["Name an element that's a gas at room temperature."] = { "Radon", "Copernicium", "Flerovium" },
	["Name an emoji."] = { "Laughing face \240\159\152\130", "Red heart", "Party popper" },
	["Name an emperor or empress."] = { "Tewodros II", "Zenobia", "John VI Kantakouzenos" },
	["Name an excuse for being late."] = { "Waiting on a drawbridge", "Traffic", "Cattle on the line" },
	["Name an extinct animal that isn't a dinosaur."] = { "Psephurus gladius", "Thylacine", "Dodo" },
	["Name an ice cream flavour."] = { "Tamarind ice cream", "Tamarind", "Soursop" },
	["Name an illness or disease."] = { "Buruli ulcer", "Kuru", "Batten disease" },
	["Name an Indian dish."] = { "Chhena Poda", "Khar", "Misa Mach Poora" },
	["Name an insect or arachnid."] = { "Megalopyge opercularis", "Acanthaspis petax", "Grylloblatta campodeiformis" },
	["Name an insect that can fly."] = { "Steppe cicada", "Cicada", "Pine hoverfly" },
	["Name an instrument with keys."] = { "Glasschord", "clavicytherium", "tangent piano" },
	["Name an invention from before 1800."] = {
		"Writing",
		"G\195\182kt\195\188rk Khaganate runic alphabet",
		"Jacquard loom punch card",
	},
	["Name an invention from the last 200 years."] = { "Cloud chamber", "Dobson spectrophotometer", "Zeeman slower" },
	["Name an island nation."] = { "Sao Tome and Principe", "Kiribati", "Comoros" },
	["Name an island."] = { "Tristan da Cunha", "Surtsey", "Rockall" },
	["Name an Italian dish."] = { "Pizzoccheri", "Fregula", "Cicoria e fave" },
	["Name an item of clothing that starts with S."] = { "Snood", "Spats", "Surplice" },
	["Name an item of clothing."] = { "Spats", "Chaps", "Breeches" },
	["Name an NBA team."] = { "New Orleans Pelicans", "Charlotte Hornets", "Memphis Grizzlies" },
	["Name an NFL team."] = { "Jacksonville Jaguars", "Jaguars", "Cardinals" },
	["Name an ocean or sea."] = { "Sargasso Sea", "Weddell Sea", "Bellingshausen Sea" },
	["Name an Olympic champion."] = { "Nedo Nadi", "Alfr\195\169d Haj\195\179s", "Carl Schuhmann" },
	["Name an Olympic sport."] = { "Trampoline", "Modern pentathlon", "Skeleton" },
	["Name one of the original 151 Pok\195\169mon."] = { "Parasect", "Seaking", "Fearow" },
	["Name something from the time of the dinosaurs."] = { "Leptictidium", "Dinilysia", "Kronosaurus" },
	["Name something hot."] = { "Friction welding sparks", "Kiln-fired brick", "Tandoor clay oven" },
	["Name something in a kitchen that starts with S."] = { "Spurtle", "Splayd", "Salamander" },
	["Name something in our solar system."] = { "Psyche", "Iapetus", "Chariklo" },
	["Name something made of glass."] = { "Fresnel lens", "Glass harmonica", "Murano paperweight" },
	["Name something made of metal."] = { "Sink strainer", "Grundtal rail", "Curtain grommet" },
	["Name something made of wood."] = { "Lignum vitae mallet", "Bakelite-handled butter knife", "Boxwood chess pawn" },
	["Name something people are afraid of."] = { "Auroraphobia", "ARACHIBUTYROPHOBIA", "Xanthophobia" },
	["Name something people do on the weekend."] = { "Geocaching", "Jingi-kai shrine procession", "Bocce league" },
	["Name something sharp."] = { "Trapezoid blade scalpel", "Microtome knife", "Osteotome chisel" },
	["Name something soft."] = { "Chamois", "Silk batting", "Mohair throw" },
	["Name something sticky."] = { "Tragacanth gum", "Birdlime", "Liquidambar styraciflua" },
	["Name something that fits in your pocket."] = {
		"Gutenberg Bible leaf",
		"Vacheron Constantin Kallista",
		"Faberg\195\169 egg pendant",
	},
	["Name something that grows in a garden."] = { "Salsify", "Scorzonera", "Oca" },
	["Name something that needs electricity."] = {
		"Kirlian photography",
		"Kirlian photography rig",
		"Bee counter hive sensor",
	},
	["Name something that runs on batteries."] = { "Pacemaker", "Hearing aid", "Electric nose hair trimmer" },
	["Name something that's cold."] = { "Yakutsk", "Baffin Bay", "Gelisol" },
	["Name something that's green."] = { "Verdigris patina", "Celadon glaze", "Chartreuse liqueur" },
	["Name something that's red."] = { "Red eyed tree frog", "Red-eyed tree frog", "Red panda" },
	["Name something that's round."] = { "Squash ball", "Fulcrum pin", "Escutcheon" },
	["Name something that's very loud."] = { "Chinook helicopter rotor", "Mk 19 grenade launcher", "Saturn V launch" },
	["Name something that's yellow."] = { "Chaenomeles fruit", "Xanthoria parietina", "Berberis sawfly" },
	["Name something with wheels."] = { "Dumpster", "Rolling stepladder", "Piano dolly" },
	["Name something you think of in summer."] = { "Perseid Meteor Shower", "sunbrella", "citronella torch" },
	["Name something you think of in winter."] = { "Ice scraper", "Snow chains", "Thermal underwear" },
	["Name something you wear on your head."] = { "Tzitzit", "tam o'shanter", "zucchetto" },
	["Name something you'd bring to the beach."] = { "Kelp", "frisbee", "boogie board" },
	["Name something you'd buy at a bakery."] = { "Lardy cake", "Pumpernickel crumb", "Barmbrack" },
	["Name something you'd buy at the supermarket."] = { "Cassava flour", "pickled quail eggs", "salsify root" },
	["Name something you'd cook on a barbecue."] = { "Kokoretsi", "Whole porcupine", "Beaver tail" },
	["Name something you'd find in a bathroom."] = { "Bidet sprayer", "Soap dish", "Toothbrush holder" },
	["Name something you'd find in a bedroom."] = { "Cedar chest", "monkey fist knot", "bed skirt" },
	["Name something you'd find in a classroom."] = { "Opaque projector", "Bunsen burner", "Chalkboard eraser" },
	["Name something you'd find in a fridge."] = { "Makgeolli", "Bottarga", "Asafoetida" },
	["Name something you'd find in a garage."] = { "Tap and Die Set", "miter box", "brake bleeder kit" },
	["Name something you'd find in a hospital."] = { "Sphygmomanometer", "Pneumatic tube carrier", "Sharps container" },
	["Name something you'd find in a kitchen."] = { "Cherry pitter", "Splatter screen", "Bench scraper" },
	["Name something you'd find in a school bag."] = { "Protractor", "geometry compass", "spiral notebook" },
	["Name something you'd find in a school lunchbox."] = {
		"Kipper paste sandwich",
		"Branston pickle sandwich",
		"Marmite sandwich",
	},
	["Name something you'd find in a science lab."] = { "Coomassie stain", "Pasteur pipette", "Bunsen burner hose" },
	["Name something you'd find in an office."] = { "Burnisher", "Dymo tape embosser", "Ko-Rec-Type" },
	["Name something you'd see at a birthday party."] = {
		"Pabst Blue Ribbon pi\195\177ata",
		"Pi\195\177ata",
		"Kazoo orchestra",
	},
	["Name something you'd see at a wedding."] = { "Unity candle snuffer", "Chuppah poles", "Pew clips" },
	["Name something you'd see at Christmas."] = { "Krampuslauf mask", "chrismon ornament", "Pickle ornament" },
	["Name something you'd see at Halloween."] = {
		"Samhain bonfire",
		"turnip jack-o'-lantern",
		"bobbing for apples tub",
	},
	["Name something you'd see in space."] = { "Tabby's Star", "Oort Cloud", "Magnetar SGR 1806-20" },
	["Name something you'd take camping."] = { "Camp oven", "Dutch oven", "Pocket chainsaw" },
}
local running = true
local connections = {}
local requestRemote, partyPrompt
local livePromptEnabled, autoAnswerEnabled, fillOnlyEnabled, autoDescendEnabled = true, false, false, false
local answerDelay = 1
local showAnswerButtons, randomDelayEnabled, manualAnswerRunning = true, false, false
local displayedPromptKey, displayedAnswers
local completedPromptKey, attemptPromptKey, answerIndex = nil, nil, 1
local answerTaskRunning, descendTaskRunning = false, false
local window = ReefUI:CreateWindow({
	Title = "ReefHub",
	Subtitle = "Krillion",
	Icon = "135318767942242",
	ToggleKey = Enum.KeyCode.RightShift,
	Loading = {
		Title = "ReefHub",
		Finish = "Welcome to the reef",
		Steps = {
			{ "Warming the water", function() end },
			{ "Waking the krill", function() end },
			{ "Clearing the view", function() end },
		},
	},
	OnClose = function()
		running = false
		autoAnswerEnabled, autoDescendEnabled = false, false
		for _lD, _lE in ipairs(connections) do
			_lE:Disconnect()
		end
	end,
})
local answersTab = window:CreateTab("Answers")
local status = answersTab:Status({ Name = "Waiting for a prompt...", Desc = "Idle" })
local function setStatus(_lJ, _lK)
	status.SetDesc(_lJ, _lK)
end
local successColor, errorColor, warningColor =
	Color3.fromRGB(122, 226, 160), Color3.fromRGB(255, 140, 120), ReefUI.Colors.Sand
local function trim(_lP)
	return (tostring(_lP):gsub("^%s+", ""):gsub("%s+$", ""))
end
local function normalizePrompt(_lR)
	local _lS = string.lower(trim(_lR))
	_lS = _lS:gsub("%s+", " ")
	_lS = _lS:gsub("[%p]+$", "")
	return _lS
end
local normalizedAnswers = {}
for _lU, _lV in pairs(savedAnswers) do
	normalizedAnswers[normalizePrompt(_lU)] = _lV
end
local function findAnswers(_lX)
	local _lY = normalizedAnswers[normalizePrompt(_lX)]
	if _lY and #_lY > 0 then
		return _lY
	end
	return nil
end
local function isVisible(_ma)
	local _mb = _ma
	while _mb do
		if _mb:IsA("GuiObject") and not _mb.Visible then
			return false
		end
		if _mb:IsA("LayerCollector") and not _mb.Enabled then
			return false
		end
		_mb = _mb.Parent
	end
	return true
end
local function findMatchGui()
	local _md = localPlayer:FindFirstChild("PlayerGui")
	local _me = _md and _md:FindFirstChild("KrillionUI")
	local _mf = _me and _me:FindFirstChild("Canvas")
	return _mf and _mf:FindFirstChild("Match")
end
local function findAnswerInput()
	local _mh = findMatchGui()
	if not _mh then
		return nil
	end
	for _mi, _mj in ipairs(_mh:GetDescendants()) do
		if _mj:IsA("TextBox") and _mj.TextEditable and isVisible(_mj) then
			return _mj
		end
	end
	return nil
end
local function getButtonText(_ml)
	if _ml.Text ~= "" then
		return _ml.Text
	end
	for _mm, _mn in ipairs(_ml:GetDescendants()) do
		if _mn:IsA("TextLabel") and _mn.Text ~= "" then
			return _mn.Text
		end
	end
	return ""
end
local function findDescendButton()
	local _mp = findMatchGui()
	if not _mp then
		return nil
	end
	for _mq, _mr in ipairs(_mp:GetDescendants()) do
		if _mr:IsA("TextButton") and isVisible(_mr) and not _mr:GetAttribute("Disabled") then
			local _ms = string.upper(getButtonText(_mr))
			if _ms:find("DESCEND", 1, true) or _ms:find("PLAY AGAIN", 1, true) or _ms:find("DIVE AGAIN", 1, true) then
				return _mr
			end
		end
	end
	return nil
end
local function activateButton(_mu)
	if typeof(firesignal) == "function" then
		return (pcall(firesignal, _mu.Activated))
	elseif typeof(getconnections) == "function" then
		return (
			pcall(function()
				for _mv, _mw in ipairs(getconnections(_mu.Activated)) do
					_mw:Fire()
				end
			end)
		)
	end
	return false
end
local function findPromptInGui()
	local _my = findMatchGui()
	if not _my then
		return nil
	end
	for _mz, _mA in ipairs(_my:GetDescendants()) do
		if _mA:IsA("TextLabel") and _mA:GetAttribute("PxSize") == 40 and isVisible(_mA) then
			local _mB = trim(_mA.Text)
			if _mB ~= "" and _mB ~= "\226\128\166" then
				return { text = _mB }
			end
		end
	end
	return nil
end
local function updatePartyState(_mD)
	partyPrompt = nil
	if type(_mD) ~= "table" then
		return
	end
	local _mE = _mD.match
	if type(_mE) ~= "table" or type(_mE.question) ~= "table" then
		return
	end
	partyPrompt = {
		round = _mE.round,
		text = tostring(_mE.question.text or ""),
		answering = answeringPhases[_mD.phase] == true,
		mine = _mE.mine,
	}
end
local function getCurrentPrompt()
	if partyPrompt and partyPrompt.answering and trim(partyPrompt.text) ~= "" then
		return partyPrompt
	end
	return findPromptInGui()
end
local function getPromptKey(_mH)
	return tostring(_mH.round or "") .. "|" .. normalizePrompt(_mH.text)
end
answersTab:Section("Answers")
local answerButtons, visibleAnswers = {}, {}
local maxAnswers = 3
for _mL, _mM in pairs(savedAnswers) do
	maxAnswers = math.max(maxAnswers, #_mM)
end
for _mN = 1, maxAnswers do
	answerButtons[_mN] = answersTab:Button({
		Name = "-",
		Desc = "Click to put it in the answer box",
		Action = "Fill",
		Callback = function()
			local _mO = visibleAnswers[_mN]
			if not _mO then
				return
			end
			local _mP = findAnswerInput()
			if not _mP then
				setStatus("Answer box not found", errorColor)
				return
			end
			_mP.Text = _mO
			setStatus("Filled: " .. _mO, successColor)
		end,
	})
	answerButtons[_mN].SetVisible(false)
end
local function updateAnswerButtons(_mR)
	visibleAnswers = showAnswerButtons and _mR or {}
	for _mS, _mT in ipairs(answerButtons) do
		if visibleAnswers[_mS] then
			_mT.SetName(visibleAnswers[_mS])
		end
		_mT.SetVisible(visibleAnswers[_mS] ~= nil)
	end
end
local function refreshPromptDisplay(_mV)
	local _mW = getCurrentPrompt()
	if not _mW then
		if displayedPromptKey or _mV then
			displayedPromptKey, displayedAnswers = nil, nil
			status.SetName("Waiting for a prompt...")
			updateAnswerButtons(nil)
			setStatus("Idle")
		end
		return
	end
	local _mX = getPromptKey(_mW)
	if _mX == displayedPromptKey and not _mV then
		return
	end
	displayedPromptKey = _mX
	displayedAnswers = findAnswers(_mW.text)
	status.SetName(_mW.text)
	updateAnswerButtons(displayedAnswers)
	if displayedAnswers then
		setStatus(#displayedAnswers .. " answers found", successColor)
	else
		setStatus("No saved answer for this prompt", errorColor)
	end
end
local function submitAnswer(_mZ, _na)
	if not requestRemote then
		return nil, "Not connected to the game yet"
	end
	local _nb, _nc = pcall(function()
		return requestRemote:InvokeServer("SubmitAnswer", { round = _mZ, answer = _na })
	end)
	if not _nb then
		return nil, "Network error, trying again"
	end
	if type(_nc) ~= "table" then
		return nil, "Unexpected reply, trying again"
	end
	return _nc
end
local retryableErrors = { "not in a dive", "reach the server", "signal", "network", "timed out", "try again later" }
local function isRetryableError(_nf)
	local _ng = string.lower(tostring(_nf or ""))
	for _nh, _ni in ipairs(retryableErrors) do
		if _ng:find(_ni, 1, true) then
			return true
		end
	end
	return false
end
local function shouldContinueAnswering(_nk)
	local _nl = getCurrentPrompt()
	return running
		and (autoAnswerEnabled or manualAnswerRunning)
		and _nl ~= nil
		and not _nl.mine
		and getPromptKey(_nl) == _nk
end
local function tryAnswers(_nn, _no)
	local _np = findAnswers(_nn.text)
	if not _np then
		return
	end
	if attemptPromptKey ~= _no then
		attemptPromptKey, answerIndex = _no, 1
	end
	if not manualAnswerRunning then
		task.wait(answerDelay + (randomDelayEnabled and math.random() * 2 or 0))
	end
	while shouldContinueAnswering(_no) and answerIndex <= #_np do
		local _nq = findAnswerInput()
		if not _nq then
			return
		end
		local _nr = _np[answerIndex]
		_nq.Text = _nr
		if fillOnlyEnabled then
			completedPromptKey = _no
			setStatus("Filled: " .. _nr, successColor)
			return
		end
		if _nn.round == nil then
			setStatus("Waiting for match data...", warningColor)
			return
		end
		setStatus(("Trying %d of %d: %s"):format(answerIndex, #_np, _nr), warningColor)
		local _ns, _nt = submitAnswer(_nn.round, _nr)
		if not _ns then
			setStatus(_nt, errorColor)
			task.wait(1.5)
			return
		end
		if _ns.ok then
			completedPromptKey = _no
			setStatus("Landed: " .. _nr, successColor)
			return
		elseif isRetryableError(_ns.error) then
			setStatus("Waiting for the game...", warningColor)
			task.wait(1.5)
		else
			answerIndex = answerIndex + 1
			task.wait(1 + math.random())
		end
	end
	if answerIndex > #_np then
		completedPromptKey = _no
		setStatus("Out of answers for this prompt", errorColor)
	end
end
local function startAutoAnswer(_nv)
	if (not autoAnswerEnabled and not _nv) or answerTaskRunning then
		return
	end
	local _nw = getCurrentPrompt()
	if not _nw or _nw.mine then
		return
	end
	local _nx = getPromptKey(_nw)
	if (completedPromptKey == _nx and not _nv) or not findAnswerInput() then
		return
	end
	answerTaskRunning = true
	manualAnswerRunning = _nv == true
	task.spawn(function()
		local _ny, _nz = pcall(tryAnswers, _nw, _nx)
		answerTaskRunning, manualAnswerRunning = false, false
		if not _ny then
			warn("[ReefHub] " .. tostring(_nz))
			setStatus("Auto Answer hit an error, see console", errorColor)
		end
	end)
end
local function startAutoDescend(_nB)
	if (not autoDescendEnabled and not _nB) or descendTaskRunning then
		return
	end
	local _nC = findDescendButton()
	if not _nC then
		return
	end
	descendTaskRunning = true
	task.spawn(function()
		if activateButton(_nC) then
			setStatus("Pressed: " .. getButtonText(_nC), successColor)
		else
			setStatus("Your executor can't press buttons", errorColor)
		end
		task.wait(1)
		descendTaskRunning = false
	end)
end
local featuresTab = window:CreateTab("Features")
local function notifyToggle(_nF, _nG)
	window:Notify({ Title = _nF, Text = _nG and "Turned on" or "Turned off", Duration = 2 })
end
featuresTab:Section("Automation")
local autoAnswerToggle = featuresTab:Toggle({
	Name = "Auto Answer",
	Desc = "Fills and submits the saved answers",
	Callback = function(_nH)
		autoAnswerEnabled = _nH
		completedPromptKey, attemptPromptKey, answerIndex = nil, nil, 1
		notifyToggle("Auto Answer", _nH)
		if _nH then
			startAutoAnswer()
		end
	end,
})
local fillOnlyToggle = featuresTab:Toggle({
	Name = "Fill Only",
	Desc = "Auto Answer types it, you submit it",
	Callback = function(_nJ)
		fillOnlyEnabled = _nJ
		completedPromptKey = nil
		notifyToggle("Fill Only", _nJ)
	end,
})
local autoDescendToggle = featuresTab:Toggle({
	Name = "Auto Descend",
	Desc = "Presses Descend and Play Again",
	Callback = function(_nL)
		autoDescendEnabled = _nL
		notifyToggle("Auto Descend", _nL)
		if _nL then
			startAutoDescend()
		end
	end,
})
featuresTab:Slider({
	Name = "Answer Delay",
	Desc = "Wait before answering",
	Min = 0,
	Max = 10,
	Step = 0.5,
	Default = 1,
	Suffix = "s",
	Callback = function(_nN)
		answerDelay = _nN
	end,
})
featuresTab:Toggle({
	Name = "Random Delay",
	Desc = "Adds up to 2 extra seconds",
	Callback = function(_nO)
		randomDelayEnabled = _nO
		notifyToggle("Random Delay", _nO)
	end,
})
featuresTab:Section("Do It Once")
featuresTab:Button({
	Name = "Answer Now",
	Desc = "Answers the current prompt",
	Action = "Answer",
	Callback = function()
		local _nP = getCurrentPrompt()
		if not _nP then
			setStatus("No prompt to answer", errorColor)
		elseif _nP.mine then
			setStatus("You already answered this prompt", warningColor)
		elseif not findAnswers(_nP.text) then
			setStatus("No saved answer for this prompt", errorColor)
		elseif not findAnswerInput() then
			setStatus("Answer box not found", errorColor)
		elseif answerTaskRunning then
			setStatus("Already answering", warningColor)
		else
			attemptPromptKey = nil
			startAutoAnswer(true)
		end
		window:SelectTab("Answers")
	end,
})
featuresTab:Button({
	Name = "Descend Now",
	Desc = "Presses Descend or Play Again",
	Action = "Descend",
	Callback = function()
		if findDescendButton() then
			startAutoDescend(true)
		else
			window:Notify({ Title = "Descend", Text = "That button isn't on screen", Duration = 2 })
		end
	end,
})
featuresTab:Button({
	Name = "Copy Top Answer",
	Desc = "Copies the first saved answer",
	Action = "Copy",
	Callback = function()
		local _nQ = getCurrentPrompt()
		local _nR = _nQ and findAnswers(_nQ.text)
		local _nS = not _nR and "No saved answer" or ReefUI.Copy(_nR[1]) and "Copied: " .. _nR[1] or "Could not copy"
		window:Notify({ Title = "Answer", Text = _nS, Duration = 2 })
	end,
})
featuresTab:Section("Display")
featuresTab:Toggle({
	Name = "Auto Refresh",
	Desc = "Updates when the prompt changes",
	Default = true,
	Callback = function(_nT)
		livePromptEnabled = _nT
		notifyToggle("Auto Refresh", _nT)
		if _nT then
			refreshPromptDisplay(true)
		end
	end,
})
featuresTab:Toggle({
	Name = "Show Answers",
	Desc = "Lists the answers on the Answers tab",
	Default = true,
	Callback = function(_nU)
		showAnswerButtons = _nU
		notifyToggle("Show Answers", _nU)
		refreshPromptDisplay(true)
	end,
})
featuresTab:Button({
	Name = "Refresh Answers",
	Desc = "Checks the current prompt now",
	Action = "Refresh",
	Callback = function()
		refreshPromptDisplay(true)
	end,
})
featuresTab:Section("Hotkeys")
featuresTab:Keybind({
	Name = "Auto Answer Key",
	Desc = "Turns Auto Answer on or off",
	Default = Enum.KeyCode.F6,
	Callback = function()
		autoAnswerToggle.Set(not autoAnswerToggle.Get())
	end,
})
featuresTab:Keybind({
	Name = "Auto Descend Key",
	Desc = "Turns Auto Descend on or off",
	Default = Enum.KeyCode.F7,
	Callback = function()
		autoDescendToggle.Set(not autoDescendToggle.Get())
	end,
})
featuresTab:Button({
	Name = "Turn Everything Off",
	Desc = "Stops all automation",
	Action = "Stop",
	Callback = function()
		manualAnswerRunning = false
		autoAnswerToggle.Set(false)
		fillOnlyToggle.Set(false)
		autoDescendToggle.Set(false)
		setStatus("All automation is off", warningColor)
	end,
})
local function updateAutomation()
	if livePromptEnabled then
		refreshPromptDisplay(false)
	end
	startAutoAnswer()
	startAutoDescend()
end
task.spawn(function()
	while running do
		local _nW, _nX = pcall(updateAutomation)
		if not _nW then
			warn("[ReefHub] " .. tostring(_nX))
		end
		task.wait(0.5)
	end
end)
task.spawn(function()
	local _nY = ReplicatedStorage:WaitForChild("Krillion", 20)
	local _nZ = _nY and _nY:WaitForChild("Remotes", 10)
	local _oa = _nZ and _nZ:WaitForChild("Request", 10)
	local _ob = _nZ and _nZ:WaitForChild("PartyState", 10)
	if not running then
		return
	end
	if not _oa or not _ob then
		setStatus("Krillion wasn't found in this game", errorColor)
		window:Notify({ Title = "ReefHub", Text = "Join Krillion to use this script", Duration = 6 })
		return
	end
	requestRemote = _oa
	connections[#connections + 1] = _ob.OnClientEvent:Connect(function(_oc)
		updatePartyState(_oc)
		updateAutomation()
	end)
	local _od, _oe = pcall(function()
		return _oa:InvokeServer("GetState")
	end)
	if running and _od and type(_oe) == "table" and type(_oe.party) == "table" and not partyPrompt then
		updatePartyState(_oe.party)
		updateAutomation()
	end
end)
