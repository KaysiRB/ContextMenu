
local DEFAULT_HEIGHT = 0.03

local function NewBaseItem(menu)
	local self = setmetatable(Container(), BaseItem)

	-- if the item is enabled and shows in the Menu
	self.enabled = true

	-- the parent Menu of the Item
	self.parent = menu

	-- the colors of the Item
	self.colors = {
		background = self.parent and self.parent.colors.background or Colors.DarkGrey
	}

	-- the height of the Item
	self.height = DEFAULT_HEIGHT

	-- the background sprite of the Item
	self.background = Sprite(BACKGROUND.TXD, BACKGROUND.NAME, vector2(0, 0), vector2(self.parent.width, self.height), 0.0, self.colors.background)
	self:Add(self.background)

	self.isOverlapped = false



	-- get/set if the Item is enabled
	function self:Enabled(newEnabled)
		if (newEnabled == nil) then
			return self.enabled
		end

		self.enabled = newEnabled
	end

	-- process the Item
	function self:Process()
		return
	end

	function self:Draw()
		if (self.isOverlapped) then
			return
		end

		for i, obj in ipairs(self.objectList) do
			obj:Draw()
		end
	end

	-- get/set the height of the Item
	function self:Height(newHeight)
		if (not newHeight) then
			return self.height
		end

		self.height = newHeight

		self.background:Size(vector2(self.parent.width, self.height))
	end

	-- checks, if a screen relative point is inside the item bounds
	function self:InBounds(point)
		local pos = self:AbsolutePosition()
		return point.x >= pos.x 
			and point.y >= pos.y 
			and point.x < pos.x + self.parent.width * self.parent.scale.x
			and point.y < pos.y + self.height * self.parent.scale.y
	end

	-- checks, if the item is currently overlapped by another menu
	function self:IsOverlapped()
		for i, menu in ipairs(self.parent.pool.menus) do
			if (menu:Visible() and menu.order > self.parent.order) then
				local pos = self.position + vector2(self.parent.width, self.height) * 0.5
				for j, item in ipairs(menu.objectList) do
					if (item.InBounds ~= nil and item:InBounds(pos)) then
						self.isOverlapped = true

						return true
					end
				end
			end
		end

		self.isOverlapped = false

		return false
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

BaseItem = {}
BaseItem.__index = BaseItem
setmetatable(BaseItem, {
	__call = function(cls, ...)
		return NewBaseItem(...)
	end
})

BaseItem.__tostring = function(obj)
	return string.format("BaseItem()")
end

BaseItem.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local function NewCheckboxItem(menu, title, value)
	local self = setmetatable(Item(menu, title), CheckboxItem)

	-- add all necessary colors
	self.colors = {
		background  = self.parent.colors.background,
		hBackground = self.parent.colors.hBackground,
		text        = self.parent.colors.text,
		hText       = self.parent.colors.hText,
		rightText   = self.parent.colors.text,
		hRightText  = self.parent.colors.hText
	}

	local checked = value

	self:RightSprite("commonmenu", checked and "shop_box_tick" or "shop_box_blank")

	self.OnValueChanged = function(value) end



	function self:Activated()
		if (not self.enabled) then
			return
		end

		checked = not checked

		self:RightSprite("commonmenu", checked and "shop_box_tick" or "shop_box_blank")

		Citizen.CreateThread(function()
			self.OnActivate()

			self.OnValueChanged(checked)
		end)
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

CheckboxItem = {}
CheckboxItem.__index = CheckboxItem
setmetatable(CheckboxItem, {
	__call = function(cls, ...)
		return NewCheckboxItem(...)
	end
})

CheckboxItem.__tostring = function(obj)
	return string.format("CheckboxItem()")
end

CheckboxItem.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local function NewItem(menu, title)
	-- create the Item
	local self = setmetatable(TextItem(menu, title), Item)

	-- add all necessary colors
	self.colors = {
		background  = self.parent and self.parent.colors.background or Colors.DarkGrey:Alpha(180),
		hBackground = self.parent and self.parent.colors.hBackground or Colors.LightGrey:Alpha(180),
		dBackground = self.parent and self.parent.colors.dBackground or Colors.DarkGrey:Alpha(180),
		text        = self.parent and self.parent.colors.text or Colors.White,
		hText       = self.parent and self.parent.colors.hText or Colors.White,
		dText       = self.parent and self.parent.colors.dText or Colors.Grey,
		rightText   = self.parent and self.parent.colors.text or Colors.White,
		hRightText  = self.parent and self.parent.colors.hText or Colors.White,
		dRightText  = self.parent and self.parent.colors.dText or Colors.Grey
	}

	self.closeOnActivate = false

	self.hovered = false



	self.OnActivate     = function() end
	self.OnRelease      = function() end
	self.OnStartHover   = function() end
	self.OnEndHover     = function() end



	-- process the Item
	function self:Process(cursorPosition)
		if (not self.enabled) then
			return
		end

		if (self:IsOverlapped(cursorPosition)) then
			return
		end

		local hovered = self:InBounds(cursorPosition)
		if (hovered ~= self.hovered) then
			self.hovered = hovered

			self.text.color = self.hovered and self.colors.hText or self.colors.text
			self.background.color = self.hovered and self.colors.hBackground or self.colors.background
			if (self.rightText) then
				self.rightText.color = self.hovered and self.colors.hRightText or self.colors.rightText
			end
			if (self.leftSprite) then
				self.leftSprite.color = self.hovered and self.colors.hText or self.colors.text
			end
			if (self.rightSprite) then
				self.rightSprite.color = self.hovered and self.colors.hRightText or self.colors.rightText
			end

			if (self.hovered) then
				Citizen.CreateThread(function()
					self.OnStartHover()
				end)
			else
				Citizen.CreateThread(function()
					self.OnEndHover()
				end)
			end
		end
	end

	function self:Draw()
		if (self.isOverlapped) then
			return
		end

		for i, obj in ipairs(self.objectList) do
			obj:Draw()
		end
	end

	-- get/set if the Item is enabled
	function self:Enabled(newEnabled)
		if (newEnabled == nil) then
			return self.enabled
		end

		self.enabled = newEnabled

		self.text.color = self.enabled and self.colors.text or self.colors.dText
		self.background.color = self.enabled and self.colors.background or self.colors.dBackground
		if (self.rightText) then
			self.rightText.color = self.enabled and self.colors.rightText or self.colors.dRightText
		end
		if (self.leftSprite) then
			self.leftSprite.color = self.enabled and self.colors.text or self.colors.dText
		end
		if (self.rightSprite) then
			self.rightSprite.color = self.enabled and self.colors.rightText or self.colors.dRightText
		end
	end

	-- get/set the height of the Item
	--function self:Height(newHeight)
	--    if (not newHeight) then
	--        return self:Height()
	--    end
	--
	--    self:Height(newHeight)
	--end

	function self:Activated()
		if (not self.enabled) then
			return
		end

		Citizen.CreateThread(function()
			self.OnActivate()
		end)

		if (self.closeOnActivate) then
			self.parent.pool:CloseAllMenus()
		end
	end

	function self:Released()
		if (not self.enabled) then
			return
		end

		Citizen.CreateThread(function()
			self.OnRelease()
		end)
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

Item = {}
Item.__index = Item
setmetatable(Item, {
	__call = function(cls, ...)
		return NewItem(...)
	end
})

Item.__tostring = function(obj)
	return string.format("Item()")
end

Item.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local DEFAULT_HEIGHT = 0.03

local SCROLL_TIME = 150

local function NewPageItem(scrollMenu)
	local self = setmetatable(BaseItem(scrollMenu), PageItem)

	self.colors = {
		background	= self.parent.colors.background or Colors.DarkGrey:Alpha(180),
		hBackground	= self.parent.colors.hBackground or Colors.LightGrey:Alpha(180),
		arrow		= self.parent.colors.text or Colors.White,
		hArrow		= self.parent.colors.hText or Colors.White
	}

	-- segment background
	self:Remove(self.background)

	self.background = SpriteUV(BACKGROUND.TXD, BACKGROUND.NAME, vector2(0, 0), vector2(self.parent.width * 0.4, self.height), 0.0, self.colors.background)
	self.background.uv2 = vector2(0.4, 1.0)
	self:Add(self.background)

	self.background2 = SpriteUV(BACKGROUND.TXD, BACKGROUND.NAME, vector2(self.parent.width * 0.4, 0), vector2(self.parent.width * 0.2, self.height), 0.0, self.colors.background)
	self.background2.uv1 = vector2(0.4, 0.0)
	self.background2.uv2 = vector2(0.6, 1.0)
	self:Add(self.background2)

	self.background3 = SpriteUV(BACKGROUND.TXD, BACKGROUND.NAME, vector2(self.parent.width * 0.6, 0), vector2(self.parent.width * 0.4, self.height), 0.0, self.colors.background)
	self.background3.uv1 = vector2(0.6, 0.0)
	self.background3.uv2 = vector2(1.0, 1.0)
	self:Add(self.background3)

	-- page number
	self.text = Text(1, self.colors.text, vector2(self.parent.width * 0.5, 0.0), 0.4, TextAlignment.Center)
	self.text.maxWidth = self.parent.width * 0.2
	self:Add(self.text)

	self.hoveredLeft	= false
	self.hoveredRight	= false

	local scale = vector2(self.parent.width, DEFAULT_HEIGHT)

	local direction = _direction
	self.sprite		= SpriteUV("commonmenu", "arrowleft",  vector2(self.parent.width * 0.15, 0.0), vector2(0.015, 0.015 * GetAspectRatio(false)))
	self.sprite2	= SpriteUV("commonmenu", "arrowright", vector2(self.parent.width * 0.75, 0.0), vector2(0.015, 0.015 * GetAspectRatio(false)))
	self:Add(self.sprite)
	self:Add(self.sprite2)

	self.OnActivate     = function() end
	self.OnRelease      = function() end
	self.OnStartHover   = function() end
	self.OnEndHover     = function() end



	function self:InLeftBounds(point)
		local pos = self:AbsolutePosition()
		return point.x >= pos.x 
			and point.y >= pos.y 
			and point.x < pos.x + self.parent.width * self.parent.scale.x * 0.5
			and point.y < pos.y + self.height * self.parent.scale.y
	end

	-- process the Item
	function self:Process(cursorPosition)
		if (not self.enabled) then
			return
		end

		local hovered = self:InBounds(cursorPosition)
		if (hovered ~= self.hovered) then
			self.hovered = hovered

			if (self.hovered) then
				Citizen.CreateThread(function()
					self.OnStartHover()
				end)
			else
				Citizen.CreateThread(function()
					self.OnEndHover()
				end)

				self.background.color = self.colors.background
				self.background3.color = self.colors.background

				self.sprite.color = self.colors.arrow
				self.sprite2.color = self.colors.arrow
			end
		end

		if (self.hovered) then
			local hoveredLeft = self:InLeftBounds(cursorPosition)
			self.hoveredLeft = hoveredLeft
			self.background.color = hoveredLeft and self.colors.hBackground or self.colors.background
			self.background3.color = not hoveredLeft and self.colors.hBackground or self.colors.background

			self.sprite.color = hoveredLeft and self.colors.hArrow or self.colors.arrow
			self.sprite2.color = not hoveredLeft and self.colors.hArrow or self.colors.arrow
		end
	end

	function self:Activated()
		if (not self.enabled) then
			return
		end

		if (self.hoveredLeft) then
			self.parent:SwitchPage("left")
		else
			self.parent:SwitchPage("right")
		end

		Citizen.CreateThread(function()
			self.OnActivate()
		end)
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

PageItem = {}
PageItem.__index = PageItem
setmetatable(PageItem, {
	__call = function(cls, ...)
		return NewPageItem(...)
	end
})

PageItem.__tostring = function(obj)
	return string.format("PageItem()")
end

PageItem.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local DEFAULT_HEIGHT = 0.02

local SCROLL_TIME = 150
local MAX_SCROLL_TIME = 50

local function NewScrollItem(scrollMenu, _direction)
	assert(_direction == "up" or _direction == "down", "Parameter \"direction\" must be a either \"up\" or \"down\"!")
	local self = setmetatable(BaseItem(scrollMenu), ScrollItem)

	self.colors = {
		background	= self.parent.colors.background or Colors.DarkGrey:Alpha(180),
		hBackground	= self.parent.colors.hBackground or Colors.LightGrey:Alpha(180),
		arrow		= self.parent.colors.text or Colors.White,
		hArrow		= self.parent.colors.hText or Colors.White
	}

	self.hovered = false

	self.height = DEFAULT_HEIGHT
	self.background:Size(vector2(self.parent.width, self.height))

	local direction = _direction

	self.sprite = SpriteUV("commonmenu", "shop_arrows_upanddown", vector2(0.06, 0.0), vector2(0.03, 0.015 * GetAspectRatio(false)))
	if (direction == "up") then
		self.sprite:Position(vector2(0.06, -0.0075))
		self.sprite.uv2 = vector2(1.0, 0.5)
	else
		self.sprite.uv1 = vector2(0.0, 0.5)
	end
	self:Add(self.sprite)

	self.OnActivate     = function() end
	self.OnRelease      = function() end
	self.OnStartHover   = function() end
	self.OnEndHover     = function() end



	local function Coroutine_StartedHoveringForScroll()
		local scrollTime = SCROLL_TIME
		Citizen.CreateThread(function()
			local startTime = GetGameTimer()
			while (true) do
				if (not self.hovered or not self.parent or not self.parent:Visible()) then
					return
				end

				if (GetGameTimer() - scrollTime > startTime) then
					self.parent:Scroll(direction)

					startTime = GetGameTimer()
					
					if (scrollTime > MAX_SCROLL_TIME) then
						scrollTime = scrollTime - ((SCROLL_TIME - MAX_SCROLL_TIME) * 0.1)
					end
				end

				Citizen.Wait(0)
			end
		end)
	end



	-- process the Item
	function self:Process(cursorPosition)
		if (not self.enabled) then
			return
		end

		local hovered = self:InBounds(cursorPosition)
		if (hovered ~= self.hovered) then
			self.hovered = hovered

			self.sprite.color = self.hovered and self.colors.hArrow or self.colors.arrow
			self.background.color = self.hovered and self.colors.hBackground or self.colors.background

			if (self.hovered) then
				Coroutine_StartedHoveringForScroll()
			end
		end
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

ScrollItem = {}
ScrollItem.__index = ScrollItem
setmetatable(ScrollItem, {
	__call = function(cls, ...)
		return NewScrollItem(...)
	end
})

ScrollItem.__tostring = function(obj)
	return string.format("ScrollItem()")
end

ScrollItem.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local DEFAULT_HEIGHT = 0.012

local function NewSeparatorItem(menu)
	local self = setmetatable(BaseItem(menu), SeparatorItem)

	self.colors = {
		background  = self.parent.colors.background,
		line        = self.parent.colors.border
	}

	self:Height(DEFAULT_HEIGHT)

	self.thickness  = self.height / 12.0

	self.line = Rect(
		vector2(0.0025, (self.height / 2.0) - (self.thickness * GetAspectRatio(false) * 0.5)), 
		vector2(self.parent.width - 0.005, self.thickness * GetAspectRatio(false)), 
		self.colors.line
	)
	self:Add(self.line)

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

SeparatorItem = {}
SeparatorItem.__index = SeparatorItem
setmetatable(SeparatorItem, {
	__call = function(cls, ...)
		return NewSeparatorItem(...)
	end
})

SeparatorItem.__tostring = function(obj)
	return string.format("SeparatorItem()")
end

SeparatorItem.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local DEFAULT_HEIGHT = 0.03

local function NewSpriteItem(menu, textureDict, textureName)
	local self = setmetatable(BaseItem(menu), SpriteItem)

	self.colors = {
		background  = self.parent.colors.background,
		text        = self.parent.colors.text,
		rightText   = self.parent.colors.text
	}

	self.hovered = false

	local x, y = GetActiveScreenResolution()
	local texRes = GetTextureResolution(textureDict, textureName)

	local scale = vector2(self.parent.width, DEFAULT_HEIGHT)

	self.sprite = Sprite(textureDict, textureName, nil, scale)
	self:Add(self.sprite)

	self.highlight = Rect(vector2(0, 0), vector2(self.parent.width, self.height), Colors.White:Alpha(50))

	self.OnActivate     = function() end
	self.OnRelease      = function() end
	self.OnStartHover   = function() end
	self.OnEndHover     = function() end



	-- process the Item
	function self:Process(cursorPosition)
		if (not self.enabled) then
			return
		end

		local hovered = self:InBounds(cursorPosition)
		if (hovered ~= self.hovered) then
			self.hovered = hovered

			if (self.hovered) then
				self:Add(self.highlight)

				Citizen.CreateThread(function()
					self.OnStartHover()
				end)
			else
				self:Remove(self.highlight)

				Citizen.CreateThread(function()
					self.OnEndHover()
				end)
			end
		end
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

SpriteItem = {}
SpriteItem.__index = SpriteItem
setmetatable(SpriteItem, {
	__call = function(cls, ...)
		return NewSpriteItem(...)
	end
})

SpriteItem.__tostring = function(obj)
	return string.format("SpriteItem()")
end

SpriteItem.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local HOVER_TIMEOUT = 250

local function MenuOverlapped(menu)
	for i, item in ipairs(menu.objectList) do
		if (item.submenu and item.submenu:Visible()) then
			for j, item2 in ipairs(item.submenu.objectList) do
				if (item2.submenu and item2.submenu:Visible()) then
					for k, item3 in ipairs(item2.submenu.objectList) do
						if (item3.hovered) then
							return true
						end
					end
				end
			end
		end
	end

	return false
end

local function NewSubmenuItem(menu, title, submenu)
	-- create the SubmenuItem
	local self = setmetatable(Item(menu, title), SubmenuItem)

	-- add all necessary colors
	self.colors = {
		background  = self.parent and self.parent.colors.background or Colors.DarkGrey:Alpha(180),
		hBackground = self.parent and self.parent.colors.hBackground or Colors.LightGrey:Alpha(180),
		dBackground = self.parent and self.parent.colors.dBackground or Colors.DarkGrey:Alpha(180),
		text        = self.parent and self.parent.colors.text or Colors.White,
		hText       = self.parent and self.parent.colors.hText or Colors.White,
		dText       = self.parent and self.parent.colors.dText or Colors.Grey,
		rightText   = self.parent and self.parent.colors.text or Colors.White,
		hRightText  = self.parent and self.parent.colors.hText or Colors.White,
		dRightText  = self.parent and self.parent.colors.dText or Colors.Grey
	}

	self.submenu = submenu
	submenu:Visible(false)

	self.rightText = nil

	self:RightSprite("commonmenu", "arrowright")

	self.closeOnActivate = false

	self.hovered = nil



	self.OnActivate     = function() end
	self.OnRelease      = function() end
	self.OnStartHover   = function() end
	self.OnEndHover     = function() end



	local function Coroutine_StartedHoveringForSubmenu()
		Citizen.CreateThread(function()
			local startTime = GetGameTimer()
			while (true) do
				if (not self.hovered or (self.submenu and self.submenu:Visible()) or (self.parent and not self.parent:Visible())) then
					return
				end

				if (GetGameTimer() - HOVER_TIMEOUT >= startTime) then
					if (self.OpenSubmenu) then
						self:OpenSubmenu()
					end

					return
				end

				Citizen.Wait(0)
			end
		end)
	end
	local function Coroutine_StoppedHoveringForSubmenu()
		Citizen.CreateThread(function()
			local startTime = GetGameTimer()
			while (true) do
				if (self.hovered or (self.submenu and not self.submenu:Visible()) or (self.submenu and self.submenu:InBounds(GetCursorScreenPosition()))) then
					return
				end

				if (GetGameTimer() - HOVER_TIMEOUT >= startTime) then
					if (self.CloseSubmenu) then
						self:CloseSubmenu()
					end

					return
				end

				Citizen.Wait(0)
			end
		end)
	end

	-- process the SubmenuItem
	function self:Process(cursorPosition)
		if (not self.enabled) then
			return
		end

		local hovered = self:InBounds(cursorPosition)
		if (hovered ~= self.hovered) then
			self.hovered = hovered

			self.text.color = self.hovered and self.colors.hText or self.colors.text
			self.background.color = self.hovered and self.colors.hBackground or self.colors.background

			if (not MenuOverlapped(self.parent)) then
				if (self.hovered) then
					Citizen.CreateThread(function()
						Coroutine_StartedHoveringForSubmenu(self)

						self.OnStartHover()
					end)
				else
					Citizen.CreateThread(function()
						Coroutine_StoppedHoveringForSubmenu(self)

						self.OnEndHover()
					end)
				end
			end
		end
	end

	function self:OpenSubmenu()
		for i = 1, #self.parent.objectList, 1 do
			if (self.parent.objectList[i] ~= self and self.parent.objectList[i].submenu and self.parent.objectList[i].submenu:Visible()) then
				self.parent.objectList[i]:CloseSubmenu()
			end
		end

		self.submenu:Position(self.position + vector2(self.parent.width, 0.0))
		self.submenu:Visible(true)
	end
	function self:CloseSubmenu()
		for i = 1, #self.submenu.objectList, 1 do
			if (self.submenu.objectList[i].submenu and self.submenu.objectList[i].submenu:Visible()) then
				self.submenu.objectList[i]:CloseSubmenu()
			end
		end

		self.submenu:Visible(false)
	end

	function self:Activated()
		if (not enabled) then
			return
		end

		Citizen.CreateThread(function()
			self:OpenSubmenu()
		end)

		Citizen.CreateThread(function()
			self.OnActivate()
		end)
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

SubmenuItem = {}
SubmenuItem.__index = SubmenuItem
setmetatable(SubmenuItem, {
	__call = function(cls, ...)
		return NewSubmenuItem(...)
	end
})

SubmenuItem.__tostring = function(obj)
	return string.format("SubmenuItem()")
end

SubmenuItem.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local DEFAULT_HEIGHT = 0.03
local DEFAULT_TEXT_POSITION = vector2(0.002, 0.0035)

local function NewTextItem(menu, title)
	local self = setmetatable(BaseItem(menu), TextItem)

	self.colors = {
		background  = self.parent and self.parent.colors.background or Colors.DarkGrey,
		text        = self.parent and self.parent.colors.text or Colors.White,
		rightText   = self.parent and self.parent.colors.text or Colors.White
	}

	self.text = Text(title, self.colors.text, DEFAULT_TEXT_POSITION)
	self.text.font = TEXT.FONT
	self.text.maxWidth = self.parent.width
	self:Add(self.text)

	self.rightText = nil

	self.leftSprite     = nil
	self.rightSprite    = nil



	local function RecalculatePosition()
		self.text.maxWidth = self.parent.width - (self.leftSprite and 0.015 or 0) - (self.rightSprite and 0.015 or 0)
		if (self.leftSprite) then
			self.text:Position(DEFAULT_TEXT_POSITION + vector2(0.015, 0))
		end
		if (self.rightText) then
			self.rightText.maxWidth = self.parent.width - (self.leftSprite and 0.015 or 0) - (self.rightSprite and 0.0125 or 0)
			self.rightText:Position(vector2(self.parent.width - 0.004 - 0.0125, DEFAULT_TEXT_POSITION.y))
		end
	end

	function self:LeftSprite(textureDict, textureName)
		self:Remove(self.leftSprite)

		if (textureDict and textureName) then
			self.leftSprite = Sprite(textureDict, textureName, vector2(0.0008, 0.0015), vector2(0.015, 0.015 * GetAspectRatio(false)))
			self:Add(self.leftSprite)
		else
			self.leftSprite = nil
		end

		RecalculatePosition()
	end

	function self:RightSprite(textureDict, textureName)
		self:Remove(self.rightSprite)

		if (textureDict and textureName) then
			self.rightSprite = Sprite(textureDict, textureName, vector2(0.135, 0.0015), vector2(0.015, 0.015 * GetAspectRatio(false)))
			self:Add(self.rightSprite)
		else
			self.rightSprite = nil
		end

		RecalculatePosition()
	end

	function self:RightText(title)
		self:Remove(self.rightText)

		self.rightText = Text(title, self.colors.rightText, vector2(self.parent.width - 0.004, DEFAULT_TEXT_POSITION.y), nil, TextAlignment.Right)
		self.rightText.maxWidth = self.parent.width - (self.leftSprite and 0.015 or 0) - (self.rightSprite and 0.0125 or 0)
		if (self.rightSprite) then
			self.rightText:Position(vector2(self.parent.width - 0.004 - 0.0125, DEFAULT_TEXT_POSITION.y))
		end
		self:Add(self.rightText)
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].Destroy) then
				self.children[k]:Destroy()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self.objectList) do
			if (self.objectList[k].Destroy) then
				self.objectList[k]:Destroy()
			end

			self.objectList[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

TextItem = {}
TextItem.__index = TextItem
setmetatable(TextItem, {
	__call = function(cls, ...)
		return NewTextItem(...)
	end
})

TextItem.__tostring = function(obj)
	return string.format("TextItem()")
end

TextItem.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end