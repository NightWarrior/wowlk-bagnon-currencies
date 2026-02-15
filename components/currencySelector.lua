--[[
	currencySelector.lua
		Currency selection popup window
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
if not Bagnon then 
	DEFAULT_CHAT_FRAME:AddMessage("ERROR: Bagnon not found in currencySelector", 1, 0, 0)
	return 
end

-- Disable debug in this file
local DebugPrint = function() end

if not Bagnon.Classy then
	DEFAULT_CHAT_FRAME:AddMessage("ERROR: Bagnon.Classy not found", 1, 0, 0)
	return
end

local CurrencySelector = Bagnon.Classy:New('Frame')
CurrencySelector:Hide()
Bagnon.CurrencySelector = CurrencySelector

local MAX_CURRENCIES = 3
local CHECKBOX_HEIGHT = 26
local WINDOW_WIDTH = 280
local WINDOW_PADDING = 10

-- WotLK 3.3.5a currency icon mapping (since GetCurrencyListInfo doesn't return usable icons)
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

function CurrencySelector:New(parent)
	local f = self:Bind(CreateFrame('Frame', 'BagnonCurrencySelector', parent))
	f:Hide()
	f:SetFrameStrata('DIALOG')
	f:SetFrameLevel(parent:GetFrameLevel() + 10)
	f:SetClampedToScreen(true)
	
	-- Store reference to parent frame
	f.parentFrame = parent
	
	-- Backdrop
	f:SetBackdrop({
		bgFile = [[Interface\ChatFrame\ChatFrameBackground]],
		edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 16,
		tile = true,
		tileSize = 16,
		insets = {left = 4, right = 4, top = 4, bottom = 4}
	})
	f:SetBackdropColor(0, 0, 0, 0.9)
	f:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
	
	f:SetWidth(WINDOW_WIDTH)
	
	-- Title
	f.title = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	f.title:SetPoint('TOP', 0, -10)
	f.title:SetText('Select Currencies')
	
	-- Checkboxes container
	f.checkboxes = {}
	f.currencyData = {}
	
	-- Close on click outside
	f:EnableMouse(true)
	f:SetScript('OnShow', f.OnShow)
	f:SetScript('OnHide', f.OnHide)
	
	return f
end

--[[ Events ]]--

function CurrencySelector:OnShow()
	self:UpdatePosition()
	self:UpdateCurrencyList()
	self:SetupClickOutsideHandler()
end

function CurrencySelector:OnHide()
	self:RemoveClickOutsideHandler()
	
	-- Notify currency frame to update display
	if self:GetParent().UpdateDisplay then
		self:GetParent():UpdateDisplay()
	end
end

function CurrencySelector:SetupClickOutsideHandler()
	local DebugPrint = Bagnon.Currencies.Debug or function() end
	
	if not self.clickFrame then
		self.clickFrame = CreateFrame('Frame', nil, UIParent)
		self.clickFrame:SetFrameStrata('DIALOG') -- Same strata as selector
		self.clickFrame:SetFrameLevel(1)
		self.clickFrame:SetAllPoints(UIParent)
		self.clickFrame:EnableMouse(true)
		self.clickFrame:SetScript('OnMouseDown', function(self)
			local selector = self.selector
			if selector and not MouseIsOver(selector) then
				selector:Hide()
			end
		end)
	end
	
	self.clickFrame.selector = self
	self.clickFrame:Show()
	
	-- Ensure selector is well above the click frame
	self:SetFrameLevel(50)
end

function CurrencySelector:RemoveClickOutsideHandler()
	if self.clickFrame then
		self.clickFrame:Hide()
	end
end

--[[ Update Methods ]]--

function CurrencySelector:UpdatePosition()
	self:ClearAllPoints()
	self:SetPoint('BOTTOMRIGHT', self:GetParent(), 'TOPRIGHT', 0, 4)
end

function CurrencySelector:UpdateCurrencyList()
	-- Clear existing checkboxes
	for _, row in ipairs(self.checkboxes) do
		row:Hide()
	end
	
	-- Clear currency data
	wipe(self.currencyData)
	
	-- Expand all currency headers
	for i = 1, GetCurrencyListSize() do
		local _, isHeader, isExpanded = GetCurrencyListInfo(i)
		if isHeader and not isExpanded then
			ExpandCurrencyList(i, 1)
		end
	end
	
	-- Collect available currencies
	local currencyCount = 0
	for i = 1, GetCurrencyListSize() do
		local name, isHeader, _, isUnused, _, count = GetCurrencyListInfo(i)
		if not isHeader and not isUnused and name then
			currencyCount = currencyCount + 1
			
			-- Get icon from our function
			local icon = GetCurrencyIcon(name)
			
			table.insert(self.currencyData, {
				index = i,
				name = name,
				count = count,
				icon = icon
			})
		end
	end
	
	-- Create/update checkboxes
	local yOffset = -35
	for i, data in ipairs(self.currencyData) do
		local row = self:GetCheckbox(i)
		row:SetPoint('TOPLEFT', WINDOW_PADDING, yOffset)
		row:SetCurrency(data)
		row:Show()
		
		yOffset = yOffset - CHECKBOX_HEIGHT
	end
	
	-- Sync all states to match saved selection
	self:SyncToSavedState()
	
	-- Set window height
	local windowHeight = 50 + (#self.currencyData * CHECKBOX_HEIGHT)
	self:SetHeight(windowHeight)
end

function CurrencySelector:GetCheckbox(index)
	if not self.checkboxes[index] then
		self.checkboxes[index] = self:CreateCheckbox()
	end
	return self.checkboxes[index]
end

-- Checkbox event handlers (define these BEFORE CreateCheckbox)
local function Checkbox_OnClick(self)
	-- Get selector: checkbox -> row -> selector
	self:GetParent():GetParent():OnCheckboxClick(self)
end

local function Checkbox_OnEnter(self)
	if self.disabledByLimit then
		GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
		GameTooltip:SetText('Max currencies selected (3)', 1, 0.2, 0.2)
		GameTooltip:Show()
	end
end

local function Checkbox_OnLeave(self)
	if GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
end

function CurrencySelector:CreateCheckbox()
	local row = CreateFrame('Frame', nil, self)
	row:SetWidth(WINDOW_WIDTH - (WINDOW_PADDING * 2))
	row:SetHeight(CHECKBOX_HEIGHT)
	row:SetFrameLevel(self:GetFrameLevel() + 2)
	
	-- Checkbox
	local checkbox = CreateFrame('CheckButton', nil, row)
	checkbox:SetWidth(CHECKBOX_HEIGHT)
	checkbox:SetHeight(CHECKBOX_HEIGHT)
	checkbox:SetPoint('LEFT')
	checkbox:RegisterForClicks('anyUp')
	checkbox.disabledByLimit = false
	
	-- Normal texture (button background)
	local nt = checkbox:CreateTexture()
	nt:SetTexture([[Interface\Buttons\UI-CheckBox-Up]])
	nt:SetAllPoints(checkbox)
	checkbox:SetNormalTexture(nt)
	
	-- Pushed texture
	local pt = checkbox:CreateTexture()
	pt:SetTexture([[Interface\Buttons\UI-CheckBox-Down]])
	pt:SetAllPoints(checkbox)
	checkbox:SetPushedTexture(pt)
	
	-- Highlight texture
	local ht = checkbox:CreateTexture()
	ht:SetTexture([[Interface\Buttons\UI-CheckBox-Highlight]])
	ht:SetAllPoints(checkbox)
	ht:SetBlendMode('ADD')
	checkbox:SetHighlightTexture(ht)
	
	-- Checked texture
	local ct = checkbox:CreateTexture()
	ct:SetTexture([[Interface\Buttons\UI-CheckBox-Check]])
	ct:SetAllPoints(checkbox)
	checkbox:SetCheckedTexture(ct)
	checkbox.checkedTex = ct
	
	-- Disabled checked texture
	local dct = checkbox:CreateTexture()
	dct:SetTexture([[Interface\Buttons\UI-CheckBox-Check-Disabled]])
	dct:SetAllPoints(checkbox)
	checkbox:SetDisabledCheckedTexture(dct)
	
	-- Icon (to the right of checkbox)
	checkbox.icon = row:CreateTexture(nil, 'ARTWORK')
	checkbox.icon:SetWidth(20)
	checkbox.icon:SetHeight(20)
	checkbox.icon:SetPoint('LEFT', checkbox, 'RIGHT', 6, 0)
	checkbox.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	
	-- Label (to the right of icon)
	checkbox.label = row:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	checkbox.label:SetPoint('LEFT', checkbox.icon, 'RIGHT', 6, 0)
	checkbox.label:SetJustifyH('LEFT')
	checkbox.label:SetWidth(WINDOW_WIDTH - 110)
	
	-- Row highlight (for hover effect on entire row)
	row.highlight = row:CreateTexture(nil, 'BACKGROUND')
	row.highlight:SetAllPoints(row)
	row.highlight:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]])
	row.highlight:SetBlendMode('ADD')
	row.highlight:SetAlpha(0.3)
	row.highlight:Hide()
	
	-- Make entire row clickable
	row:EnableMouse(true)
	row:SetScript('OnEnter', function(self)
		self.highlight:Show()
		Checkbox_OnEnter(self.checkbox)
	end)
	row:SetScript('OnLeave', function(self)
		self.highlight:Hide()
		Checkbox_OnLeave(self.checkbox)
	end)
	row:SetScript('OnMouseDown', function(self)
		local checkbox = self.checkbox
		if MouseIsOver(checkbox) then
			return
		end
		-- Toggle manually when clicking row outside the checkbox itself
		local newState = not checkbox:GetChecked()
		checkbox:SetChecked(newState)
		-- Trigger the click handler directly
		Checkbox_OnClick(checkbox)
	end)
	
	row.checkbox = checkbox
	checkbox:SetScript('OnClick', Checkbox_OnClick)
	
	function row:SetCurrency(data)
		self.checkbox.currencyIndex = data.index
		self.checkbox.currencyName = data.name
		
		-- Set icon texture
		if data.icon and type(data.icon) == "string" then
			self.checkbox.icon:SetTexture(data.icon)
		else
			-- Fallback
			self.checkbox.icon:SetTexture([[Interface\Icons\INV_Misc_QuestionMark]])
		end
		
		self.checkbox.label:SetText(string.format('%s (%d)', data.name, data.count))
		
		-- Check if selected
		local isSelected = Bagnon.Currencies:IsCurrencySelected(data.index)
		self.checkbox:SetChecked(isSelected)
	end
	
	return row
end

function CurrencySelector:OnCheckboxClick(checkbox)
	local currencyIndex = checkbox.currencyIndex
	
	-- Update selection state based on checkbox
	if checkbox:GetChecked() then
		-- Try to add currency
		local success = Bagnon.Currencies:AddCurrency(currencyIndex)
		-- Keep checkbox checked even if it fails (user intent)
		-- It will be added later when space opens up
	else
		-- Remove currency
		Bagnon.Currencies:RemoveCurrency(currencyIndex)
	end
	
	-- Now sync everything to the actual saved state
	self:SyncToSavedState()
end

function CurrencySelector:SyncToSavedState()
	-- Get the authoritative selection state
	local allChecked = Bagnon.Currencies:GetAllCheckedCurrencies()
	local visibleCurrencies = Bagnon.Currencies:GetSelectedCurrencies()
	
	local checkedSet = {}
	for _, id in ipairs(allChecked) do
		checkedSet[id] = true
	end
	
	local visibleSet = {}
	for _, id in ipairs(visibleCurrencies) do
		visibleSet[id] = true
	end
	
	-- Update all checkboxes to match saved state
	for _, row in ipairs(self.checkboxes) do
		if row:IsShown() and row.checkbox then
			local checkbox = row.checkbox
			local currencyIndex = checkbox.currencyIndex
			local isChecked = checkedSet[currencyIndex] or false
			local isVisible = visibleSet[currencyIndex] or false
			
			-- Reset checkbox visuals
			checkbox:Enable()
			checkbox.disabledByLimit = false
			if checkbox.checkedTex then
				checkbox.checkedTex:SetVertexColor(1, 1, 1, 1)
			end
			
			-- Update enabled/disabled state and color
			if isChecked then
				if isVisible then
					-- In top 3 - white text, enabled
					checkbox.label:SetTextColor(1, 1, 1)
				else
					-- Checked but not in top 3 - grey check and text
					checkbox.label:SetTextColor(0.5, 0.5, 0.5)
					if checkbox.checkedTex then
						checkbox.checkedTex:SetVertexColor(0.5, 0.5, 0.5, 1)
					end
				end
			else
				-- Unchecked boxes - check if we can still add more
				if #allChecked >= MAX_CURRENCIES then
					-- At limit, grey unchecked boxes but keep them clickable
					checkbox.label:SetTextColor(0.5, 0.5, 0.5)
					checkbox.disabledByLimit = true
				else
					-- Can still add, enable - white
					checkbox.label:SetTextColor(1, 1, 1)
				end
			end
			
			checkbox:SetChecked(isChecked)
		end
	end
	
	-- Update the currency display in the bag
	local currencyFrame = self.parentFrame
	if currencyFrame and currencyFrame.UpdateDisplay then
		currencyFrame:UpdateDisplay()
	end
end
