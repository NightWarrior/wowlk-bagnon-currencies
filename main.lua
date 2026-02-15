--[[
	main.lua
		Bagnon_Currencies initialization
--]]

-- Global debug flag (set to false to disable all debug messages)
BAGNON_CURRENCIES_DEBUG = true

local function DebugPrint(...)
  if BAGNON_CURRENCIES_DEBUG then
    DEFAULT_CHAT_FRAME:AddMessage("BagnonCurrencies: " .. table.concat({ ... }, " "))
  end
end

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
if not Bagnon then
  print("ERROR: Bagnon_Currencies - Bagnon addon not found!")
  return
end

DebugPrint("Bagnon found")
DebugPrint("Bagnon.Classy =", tostring(Bagnon.Classy))

local BagnonCurrencies = {}
Bagnon.Currencies = BagnonCurrencies
Bagnon.Currencies.Debug = DebugPrint
local MAX_VISIBLE_CURRENCIES = 3

local function NormalizeSelectedCurrencies(selected)
  if type(selected) ~= "table" then
    return {}
  end

  local normalized = {}
  local seen = {}

  for _, currencyID in ipairs(selected) do
    if type(currencyID) == "number" and not seen[currencyID] then
      table.insert(normalized, currencyID)
      seen[currencyID] = true
    end
  end

  return normalized
end

-- Initialize saved variables
function BagnonCurrencies:Initialize()
  if not BagnonCurrenciesSettings then
    BagnonCurrenciesSettings = {
      selectedCurrencies = {}
    }
  end

  BagnonCurrenciesSettings.selectedCurrencies = NormalizeSelectedCurrencies(BagnonCurrenciesSettings.selectedCurrencies)
end

-- Get selected currencies for current character
function BagnonCurrencies:GetSelectedCurrencies()
  if not BagnonCurrenciesSettings then
    self:Initialize()
  end

  local selected = NormalizeSelectedCurrencies(BagnonCurrenciesSettings.selectedCurrencies)
  BagnonCurrenciesSettings.selectedCurrencies = selected

  local copy = {}
  for i = 1, math.min(MAX_VISIBLE_CURRENCIES, #selected) do
    local id = selected[i]
    copy[i] = id
  end

  return copy
end

-- Get all checked currencies - returns a COPY
function BagnonCurrencies:GetAllCheckedCurrencies()
  if not BagnonCurrenciesSettings then
    self:Initialize()
  end

  local selected = NormalizeSelectedCurrencies(BagnonCurrenciesSettings.selectedCurrencies)
  BagnonCurrenciesSettings.selectedCurrencies = selected

  local copy = {}
  for i, id in ipairs(selected) do
    copy[i] = id
  end

  return copy
end

-- Set selected currencies for current character
function BagnonCurrencies:SetSelectedCurrencies(currencies)
  if not BagnonCurrenciesSettings then
    self:Initialize()
  end

  BagnonCurrenciesSettings.selectedCurrencies = NormalizeSelectedCurrencies(currencies)
end

-- Check if a currency is selected
function BagnonCurrencies:IsCurrencySelected(currencyID)
  local allChecked = self:GetAllCheckedCurrencies()
  for _, id in ipairs(allChecked) do
    if id == currencyID then
      return true
    end
  end
  return false
end

-- Add a currency to selection
function BagnonCurrencies:AddCurrency(currencyID)
  if not BagnonCurrenciesSettings then
    self:Initialize()
  end

  local selected = NormalizeSelectedCurrencies(BagnonCurrenciesSettings.selectedCurrencies)
  BagnonCurrenciesSettings.selectedCurrencies = selected

  -- Debug: show current selection
  local stackStr = "Selection before add: "
  for i, id in ipairs(selected) do
    stackStr = stackStr .. tostring(id) .. " "
  end
  DebugPrint(stackStr)

  -- Check if already selected
  for _, id in ipairs(selected) do
    if id == currencyID then
      DebugPrint("Currency", tostring(currencyID), "already selected")
      return true
    end
  end

  -- Add to end of list
  table.insert(selected, currencyID)
  DebugPrint("Added currency", tostring(currencyID), "to selection. Total:", tostring(#selected))

  -- Debug: show new selection
  stackStr = "Selection after add: "
  for i, id in ipairs(selected) do
    stackStr = stackStr .. tostring(id) .. " "
  end
  DebugPrint(stackStr)

  self:RefreshAllFrames()
  return true
end

-- Remove a currency from selection
function BagnonCurrencies:RemoveCurrency(currencyID)
  if not BagnonCurrenciesSettings then
    self:Initialize()
  end

  local selected = NormalizeSelectedCurrencies(BagnonCurrenciesSettings.selectedCurrencies)
  BagnonCurrenciesSettings.selectedCurrencies = selected

  -- Debug: show current selection
  local stackStr = "Selection before remove: "
  for i, id in ipairs(selected) do
    stackStr = stackStr .. tostring(id) .. " "
  end
  DebugPrint(stackStr)

  for i, id in ipairs(selected) do
    if id == currencyID then
      table.remove(selected, i)
      DebugPrint("Removed currency", tostring(currencyID), "from selection at index", tostring(i), ". New size:", tostring(#selected))
      
      -- Debug: show new selection
      stackStr = "Selection after remove: "
      for i, id in ipairs(selected) do
        stackStr = stackStr .. tostring(id) .. " "
      end
      DebugPrint(stackStr)
      
      self:RefreshAllFrames()
      return true
    end
  end

  return false
end

function BagnonCurrencies:RefreshAllFrames()
  if not Bagnon or not Bagnon.Frame then return end
  
  -- Try ForEach iterator first
  if Bagnon.Frame.ForEach then
    Bagnon.Frame:ForEach(function(frame)
      if frame.currencyFrame and frame.currencyFrame.UpdateDisplay then
        frame.currencyFrame:UpdateDisplay()
      end
      if frame.Layout then
        frame:Layout()
      end
    end)
    return
  end
  
  -- Fallback: try common storage patterns
  local frames = Bagnon.Frame.frames or Bagnon.Frame.Frames or Bagnon.frames
  if type(frames) == "table" then
    for _, frame in pairs(frames) do
      if frame and frame.currencyFrame and frame.currencyFrame.UpdateDisplay then
        frame.currencyFrame:UpdateDisplay()
      end
      if frame and frame.Layout then
        frame:Layout()
      end
    end
  end
end

-- Hook into Bagnon Frame to add currency display
local function HookBagnonFrame()
  local BagnonFrame = Bagnon.Frame
  if not BagnonFrame then return end
  if BagnonFrame.__BagnonCurrenciesHooked then return end
  BagnonFrame.__BagnonCurrenciesHooked = true

  -- Hook the Layout function to include currency frame
  local originalLayout = BagnonFrame.Layout
  BagnonFrame.Layout = function(self)
    -- Call original layout first
    originalLayout(self)

    -- Place currency frame
    self:PlaceCurrencyFrame()
  end

  -- Add currency frame methods
  function BagnonFrame:GetCurrencyFrame()
    return self.currencyFrame
  end

  function BagnonFrame:CreateCurrencyFrame()
    local f = Bagnon.CurrencyFrame:New(self:GetFrameID(), self)
    self.currencyFrame = f
    return f
  end

  function BagnonFrame:HideStaleCurrencyFrames(activeFrame)
    local frameID = self.GetFrameID and self:GetFrameID()
    local registry = Bagnon.CurrencyFrameRegistry
    if type(registry) == "table" then
      for _, frame in ipairs(registry) do
        if frame and frame ~= activeFrame and frame.Hide then
          local sameParent = frame.GetParent and frame:GetParent() == self
          local sameFrameID = frameID and frame.GetFrameID and frame:GetFrameID() == frameID
          if sameParent or sameFrameID then
            frame:Hide()
          end
        end
      end
    end
  end

  function BagnonFrame:HasCurrencyFrame()
    return true -- Always show currency frame
  end

  function BagnonFrame:PlaceCurrencyFrame()
    if self:HasCurrencyFrame() then
      local frame = self:GetCurrencyFrame() or self:CreateCurrencyFrame()
      self:HideStaleCurrencyFrames(frame)
      frame:ClearAllPoints()

      -- Position between broker display and money frame
      -- Match the exact positioning of money frame (BOTTOMRIGHT with y=10)
      if self:HasMoneyFrame() then
        local moneyFrame = self:GetMoneyFrame()
        frame:SetPoint('BOTTOMRIGHT', moneyFrame, 'BOTTOMLEFT', -4, 0)
      else
        frame:SetPoint('BOTTOMRIGHT', self, 'BOTTOMRIGHT', -8, 10)
      end

      frame:Show()
      frame:UpdateDisplay()
    else
      local frame = self:GetCurrencyFrame()
      if frame then
        frame:Hide()
      end
    end
  end

  -- Hook PlaceBrokerDisplayFrame to adjust for currency frame
  local originalPlaceBroker = BagnonFrame.PlaceBrokerDisplayFrame
  BagnonFrame.PlaceBrokerDisplayFrame = function(self)
    if self:HasBrokerDisplay() then
      local frame = self:GetBrokerDisplay() or self:CreateBrokerDisplay()
      frame:ClearAllPoints()
      frame:SetPoint('BOTTOMLEFT', self, 'BOTTOMLEFT', 8, 10)

      -- Calculate right anchor considering currency frame
      local rightOffset = -8
      if self:HasMoneyFrame() then
        rightOffset = rightOffset - self:GetMoneyFrame():GetWidth() - 4
      end
      if self:HasCurrencyFrame() and self:GetCurrencyFrame() then
        local currencyFrame = self:GetCurrencyFrame()
        if currencyFrame:IsVisible() then
          rightOffset = rightOffset - currencyFrame:GetWidth() - 4
        end
      end

      frame:SetPoint('BOTTOMRIGHT', self, 'BOTTOMRIGHT', rightOffset, 10)
      frame:Show()
      return frame:GetWidth(), 24
    end

    local frame = self:GetBrokerDisplay()
    if frame then
      frame:Hide()
    end
    return 0, 0
  end
end

-- Initialize on load
BagnonCurrencies:Initialize()

-- Hook into Bagnon frames after a short delay to ensure Bagnon is fully loaded
local hookFrame = CreateFrame('Frame')
hookFrame:RegisterEvent('PLAYER_LOGIN')
hookFrame:SetScript('OnEvent', function(self, event)
  HookBagnonFrame()
  self:UnregisterEvent('PLAYER_LOGIN')
end)
