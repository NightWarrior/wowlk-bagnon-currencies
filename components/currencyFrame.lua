--[[
	currencyFrame.lua
		Currency display component for Bagnon bags
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
if not Bagnon then 
	print("Bagnon_Currencies: Bagnon not found in currencyFrame")
	return 
end

if not Bagnon.Classy then
	print("Bagnon_Currencies: Bagnon.Classy not found in currencyFrame")
	return
end

-- Disable debug in this file
local DebugPrint = function() end

local CurrencyFrame = Bagnon.Classy:New('Frame')
CurrencyFrame:Hide()
Bagnon.CurrencyFrame = CurrencyFrame
Bagnon.CurrencyFrameRegistry = Bagnon.CurrencyFrameRegistry or {}

local ICON_SIZE = 16
local ICON_GAP = 4
local MAX_CURRENCIES = 3
local CONTENT_Y_OFFSET = -4
local TEXT_Y_OFFSET = 0
local ICON_Y_OFFSET = 0
local GROUP_PADDING_X = 3
local PLACEHOLDER_Y_OFFSET = -4

-- WotLK 3.3.5a currency icon mapping (same as in currencySelector)
local function GetCurrencyIcon(currencyName)
	local icons = {
		["Emblem of Frost"] = [[Interface\Icons\Inv_misc_frostemblem_01]],
		["Emblem of Triumph"] = [[Interface\Icons\Spell_holy_summonchampion]],
		["Emblem of Conquest"] = [[Interface\Icons\Spell_holy_championsgrace]],
		["Emblem of Valor"] = [[Interface\Icons\Spell_holy_proclaimchampion_02]],
		["Emblem of Heroism"] = [[Interface\Icons\Spell_holy_proclaimchampion]],
		["Arena Points"] = [[Interface\PVPFrame\PVP-ArenaPoints-Icon]],
		["Stone Keeper's Shard"] = [[Interface\Icons\INV_Misc_PlatnumDisks]],
		["Wintergrasp Mark of Honor"] = [[Interface\Icons\INV_Jewelry_Ring_66]],
		["Champion's Seal"] = [[Interface\Icons\Ability_Paladin_ArtofWar]],
		["Venture Coin"] = [[Interface\Icons\INV_Misc_Coin_01]],
	}
	
	-- Handle faction-specific icons
	if currencyName == "Honor Points" then
		local faction = UnitFactionGroup("player")
		if faction == "Alliance" then
			return [[Interface\PVPFrame\PVP-Currency-Alliance]]
		else
			return [[Interface\PVPFrame\PVP-Currency-Horde]]
		end
	end
	
	return icons[currencyName] or [[Interface\Icons\INV_Misc_QuestionMark]]
end

--[[ Constructor ]]--

function CurrencyFrame:New(frameID, parent)
	local f = self:Bind(CreateFrame('Frame', 'BagnonCurrencyFrame' .. self:GetNextID(), parent))
	f:SetFrameID(frameID)
	f:SetHeight(20)
	for _, frame in ipairs(Bagnon.CurrencyFrameRegistry) do
		if frame and frame.GetFrameID and frame:GetFrameID() == frameID then
			frame:Hide()
		end
	end
	table.insert(Bagnon.CurrencyFrameRegistry, f)
	
	-- Create clickable button overlay
	f.button = f:CreateClickButton()
	
	f:SetScript('OnShow', f.OnShow)
	f:SetScript('OnHide', f.OnHide)
	f:SetScript('OnEvent', f.OnEvent)
	
	f:RegisterMessage('PLAYER_UPDATE')
	f:RegisterEvent('CURRENCY_DISPLAY_UPDATE')
	f:RegisterEvent('PLAYER_ENTERING_WORLD')
	
	return f
end

function CurrencyFrame:CreateClickButton()
	local b = CreateFrame('Button', nil, self)
	b:SetAllPoints(self)
	b:SetFrameLevel(self:GetFrameLevel() + 1)
	b:RegisterForClicks('LeftButtonUp')
	
	b:SetScript('OnClick', function(self)
		self:GetParent():OnClick()
	end)
	
	b:SetScript('OnEnter', function(self)
		self:GetParent():OnEnter()
	end)
	
	b:SetScript('OnLeave', function(self)
		self:GetParent():OnLeave()
	end)
	
	return b
end

do
	local id = 0
	function CurrencyFrame:GetNextID()
		local nextID = id + 1
		id = nextID
		return nextID
	end
end

--[[ Events ]]--

function CurrencyFrame:PLAYER_UPDATE(msg, frameID)
	if self:GetFrameID() == frameID then
		self:UpdateDisplay()
	end
end

function CurrencyFrame:OnEvent(event, ...)
	if event == 'CURRENCY_DISPLAY_UPDATE' or event == 'PLAYER_ENTERING_WORLD' then
		self:UpdateDisplay()
	end
end

function CurrencyFrame:OnShow()
	self:UpdateEverything()
end

function CurrencyFrame:OnHide()
	self:UpdateEvents()
end

function CurrencyFrame:OnClick()
	DebugPrint("Currency frame clicked")
	
	-- Toggle currency selector
	if not Bagnon.CurrencySelector then
		DEFAULT_CHAT_FRAME:AddMessage("Error: Bagnon.CurrencySelector not loaded", 1, 0, 0)
		return
	end
	
	if not self.selector then
		DebugPrint("Creating new selector")
		self.selector = Bagnon.CurrencySelector:New(self)
	end
	
	if self.selector:IsShown() then
		DebugPrint("Hiding selector")
		self.selector:Hide()
	else
		DebugPrint("Showing selector")
		self.selector:Show()
	end
end

function CurrencyFrame:OnEnter()
	GameTooltip:SetOwner(self, 'ANCHOR_TOP')
	GameTooltip:SetText('Click to select currencies', 1, 1, 1)
	GameTooltip:Show()
end

function CurrencyFrame:OnLeave()
	if GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
end

--[[ Update Methods ]]--

function CurrencyFrame:UpdateEverything()
	self:UpdateEvents()
	self:UpdateDisplay()
end

function CurrencyFrame:UpdateEvents()
	self:UnregisterAllMessages()
	self:UnregisterAllEvents()
	
	if self:IsVisible() then
		self:RegisterMessage('PLAYER_UPDATE')
		self:RegisterEvent('CURRENCY_DISPLAY_UPDATE')
	end
end

function CurrencyFrame:ResetRenderRoot()
	if self.renderRoot then
		self.renderRoot:Hide()
		self.renderRoot:SetParent(nil)
		self.renderRoot = nil
	end

	for _, child in ipairs({self:GetChildren()}) do
		if child ~= self.button and child ~= self.selector then
			child:Hide()
			child:SetParent(nil)
		end
	end

	self.renderRoot = CreateFrame('Frame', nil, self)
	self.renderRoot:SetAllPoints(self)
end

function CurrencyFrame:UpdateDisplay()
	if not self:IsVisible() then return end
	
	local selectedCurrencies = {}
	if Bagnon.Currencies then
		selectedCurrencies = Bagnon.Currencies:GetSelectedCurrencies() or {}
	end
	local n = math.min(MAX_CURRENCIES, #selectedCurrencies)
	
	-- Expand currency headers
	for i = 1, GetCurrencyListSize() do
		local _, isHeader, isExpanded = GetCurrencyListInfo(i)
		if isHeader and not isExpanded then
			ExpandCurrencyList(i, 1)
		end
	end

	self:ResetRenderRoot()
	
	if n == 0 then
		-- Show placeholder when nothing is selected
		self:ShowPlaceholder()
		self:SetWidth(80)
	else
		-- Show currencies
		self:HidePlaceholder()
		local xOffset = 4
		
		-- Show slots 1 to n
		for i = 1, n do
			local currencyID = selectedCurrencies[i]
			local name, count, icon = self:GetCurrencyData(currencyID)
			
			if name and icon then
				local display = self:CreateCurrencyDisplay(self.renderRoot)
				display:SetPoint('LEFT', self.renderRoot, 'LEFT', xOffset, CONTENT_Y_OFFSET)
				display:SetCurrency(count, icon)
				display:Show()
				xOffset = xOffset + display:GetWidth() + ICON_GAP
			end
		end
		
		self:SetWidth(math.max(xOffset, 80))
	end
	
	-- Trigger parent layout
	local parent = self:GetParent()
	if parent and parent.PlaceBrokerDisplayFrame then
		parent:PlaceBrokerDisplayFrame()
	end
end

function CurrencyFrame:ShowPlaceholder()
	if not self.placeholderText then
		self.placeholderText = self:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
		self.placeholderText:SetPoint('LEFT', 4, PLACEHOLDER_Y_OFFSET)
		self.placeholderText:SetText('Currencies')
		self.placeholderText:SetTextColor(0.7, 0.7, 0.7)
	end
	self.placeholderText:Show()
end

function CurrencyFrame:HidePlaceholder()
	if self.placeholderText then
		self.placeholderText:Hide()
	end
end

function CurrencyFrame:GetCurrencyData(currencyID)
	-- Search for currency by ID in the currency list
	for i = 1, GetCurrencyListSize() do
		local name, isHeader, _, isUnused, _, count = GetCurrencyListInfo(i)
		if not isHeader and not isUnused then
			-- In WotLK, we match by name since we store index
			-- This is a simplified approach; currencyID here is actually the list index
			if i == currencyID then
				-- Look up the icon from our function
				local icon = GetCurrencyIcon(name)
				return name, count, icon
			end
		end
	end
	return nil, nil, nil
end

function CurrencyFrame:CreateCurrencyDisplay(parent)
	local display = CreateFrame('Frame', nil, parent or self)
	display:SetHeight(20)
	display:SetBackdrop({
		bgFile = [[Interface\Buttons\WHITE8X8]],
		edgeFile = [[Interface\Buttons\WHITE8X8]],
		edgeSize = 1,
		insets = {left = 1, right = 1, top = 1, bottom = 1}
	})
	display:SetBackdropColor(1, 1, 1, 0.05)
	display:SetBackdropBorderColor(1, 1, 1, 0.16)
	
	display.icon = display:CreateTexture(nil, 'OVERLAY')
	display.icon:SetWidth(ICON_SIZE)
	display.icon:SetHeight(ICON_SIZE)
	display.icon:SetPoint('LEFT', display, 'LEFT', GROUP_PADDING_X, ICON_Y_OFFSET)
	display.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	
	display.text = display:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalRight')
	display.text:SetPoint('LEFT', display.icon, 'RIGHT', 2, TEXT_Y_OFFSET)
	display.text:SetJustifyH('LEFT')
	
	function display:SetCurrency(count, icon)
		if self.text then
			self.text:SetText(tostring(count or 0))
			self.text:Show()
		end
		if self.icon and icon then
			self.icon:SetTexture(icon)
			self.icon:Show()
		end
		
		-- Calculate width
		local textWidth = self.text:GetStringWidth()
		self:SetWidth((GROUP_PADDING_X * 2) + ICON_SIZE + 2 + textWidth)
	end
	
	function display:Clear()
		if self.text then
			self.text:SetText("")
			self.text:Hide()
		end
		if self.icon then
			self.icon:SetTexture(nil)
			self.icon:Hide()
		end
		self:Hide()
	end
	
	return display
end

--[[ Frame Properties ]]--

function CurrencyFrame:SetFrameID(frameID)
	if self:GetFrameID() ~= frameID then
		self.frameID = frameID
		self:UpdateEverything()
	end
end

function CurrencyFrame:GetFrameID()
	return self.frameID
end
