
local function NewMenu(pool)
	local self = setmetatable(Container(), Menu)

	-- private
	local visible = false

	local lowerRight = vector2(0, 0)

	-- public
	self.pool = pool

	self.parent = nil

	self.order = 0

	self.width = 0.15

	self.colors = {
		border      = BORDER.COLOR,
		background  = BACKGROUND.COLOR,
		hBackground = BACKGROUND.H_COLOR,
		dBackground = BACKGROUND.D_COLOR,
		text        = TEXT.COLOR,
		hText       = TEXT.H_COLOR,
		dText		= TEXT.D_COLOR
	}

	local border = Border()
	border:Color(self.colors.border)
	border:Parent(self)

	local function RecalculatePosition(_position)
		self.position = _position

		local totalHeight = 0.0
		local nonScaledHeight = 0.0
		for i, item in ipairs(self.objectList) do
			totalHeight = totalHeight + item:Height() * self.scale.y
			nonScaledHeight = nonScaledHeight + item:Height()
		end

		lowerRight = self:AbsolutePosition() + vector2(self.width * self.scale.x, totalHeight)
		if (lowerRight.x > 1.0) then
			if (self.parent ~= nil) then
				self.position = vector2(self.position.x - self.width - self.parent.width, self.position.y)
				lowerRight = vector2(lowerRight.x - self.width - self.parent.width, lowerRight.y)
			else
				self.position = self.position - vector2(lowerRight.x - 1.0, 0.0)
				lowerRight = vector2(1.0, lowerRight.y)
			end
		end
		if (lowerRight.y > 1.0) then
			self.position = self.position - vector2(0.0, lowerRight.y - 1.0)
			lowerRight = vector2(lowerRight.x, 1.0)
		end

		border:Size(lowerRight - self.position)
		border:Size(vector2(self.width, nonScaledHeight))

		local currPos = vector2(0, 0)
		for i, item in ipairs(self.objectList) do
			item:Position(currPos)
			currPos = currPos + vector2(0.0, item:Height())
		end
	end



	function self:AddAnyItem(item)
		self:Add(item)

		RecalculatePosition(self.position)

		return self.objectList[#self.objectList]
	end

	function self:AddBaseItem()
		return self:AddAnyItem(BaseItem(self))
	end

	-- adds a new Separator to the menu
	function self:AddSeparator()
		return self:AddAnyItem(SeparatorItem(self))
	end

	-- adds a new TextItem to the menu
	function self:AddTextItem(title)
		return self:AddAnyItem(TextItem(self, title))
	end

	-- adds a new Item to the menu
	function self:AddItem(title)
		return self:AddAnyItem(Item(self, title))
	end

	-- adds a new Item to the menu
	function self:AddSpriteItem(textureDict, textureName)
		return self:AddAnyItem(SpriteItem(self, textureDict, textureName))
	end

	-- adds a new Item to the menu
	function self:AddCheckboxItem(title, checked)
		return self:AddAnyItem(CheckboxItem(self, title, checked))
	end

	-- adds a new submenu to this menu
	function self:AddSubmenu(title)
		local submenu = self.pool:AddMenu()
		submenu.order = self.order + 1
		submenu:Parent(self)

		return submenu, self:AddAnyItem(SubmenuItem(self, title, submenu))
	end

	-- adds a new scroll submenu to this menu
	function self:AddScrollSubmenu(title, maxItems)
		local scrollSubmenu = self.pool:AddScrollMenu(maxItems)
		scrollSubmenu.order = self.order + 1
		scrollSubmenu:Parent(self)

		return scrollSubmenu, self:AddAnyItem(SubmenuItem(self, title, scrollSubmenu))
	end

	-- adds a new scroll submenu to this menu
	function self:AddPageSubmenu(title, maxItems)
		local pageSubmenu = self.pool:AddPageMenu(maxItems)
		pageSubmenu.order = self.order + 1
		pageSubmenu:Parent(self)

		return pageSubmenu, self:AddAnyItem(SubmenuItem(self, title, pageSubmenu))
	end

	-- processes and draws the menu
	function self:Process(cursorPosition)
		if (not visible) then
			return
		end

		for i, item in ipairs(self.objectList) do
			if (item.Process) then
				item:Process(cursorPosition)
			end
		end
	end

	function self:Draw()
		if (not visible) then
			return
		end

		if (self:IsOverlapped()) then
			local sprite = Sprite(BACKGROUND.TXD, BACKGROUND.NAME, self:AbsolutePosition(), (self:AbsolutePosition() - lowerRight) * -1.0, nil, self.colors.background)
			sprite:Draw()

			return
		end

		for i, obj in ipairs(self.objectList) do
			obj:Draw()
		end

		border:Draw()
	end

	-- when anything was activated
	function self:Activated(cursorPosition)
		for i, item in ipairs(self.objectList) do
			if (item:InBounds(cursorPosition) and item.Activated) then
				item:Activated()

				return
			end
		end
	end

	-- when the activate button was released
	function self:Released(cursorPosition)
		for i, item in ipairs(self.objectList) do
			if (item:InBounds(cursorPosition) and item.Released) then
				item:Released()
				return
			end
		end
	end

	-- get/set the visibility of the Menu
	function self:Visible(visibility)
		if (visibility == nil) then
			return visible
		end

		--if (visibility == false) then
		--    Citizen.CreateThread(function()
		--        self.OnClosed()
		--    end)
		--end

		visible = visibility
	end

	-- get/set the position of the Menu
	function self:Position(_position)
		if (_position == nil) then
			return self.position
		end

		RecalculatePosition(_position)
	end

	-- get/set the scale of the Menu
	function self:Scale(newScale)
		if (not newScale) then
			return self.scale
		end

		self.scale = newScale

		for i, item in ipairs(self.objectList) do
			item:Scale(item:Scale())
		end

		RecalculatePosition(self.position)
	end

	-- checks if the given position is inside the bounds of the Menu
	function self:InBounds(point)
		local pos = self:AbsolutePosition()
		return point.x >= pos.x 
			and point.y >= pos.y 
			and point.x < lowerRight.x 
			and point.y < lowerRight.y
	end

	function self:IsOverlapped(position)
		for i, item in ipairs(self.objectList) do
			if (item.submenu and item.submenu:Visible()) then
				for j, subItem in ipairs(item.submenu.objectList) do
					if (subItem.submenu and subItem.submenu:Visible() and subItem.submenu.objectList) then
						for k, sub2Item in ipairs(subItem.submenu.objectList) do
							if (self:InBounds(sub2Item:AbsolutePosition() + vector2(sub2Item.parent.width, sub2Item.height) * 0.5)) then
								return true
							end
						end
					end
				end
			end
		end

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


local disabledControls = {
	1, 2, 16, 17, 24, 25, 68, 69, 70, 91, 92, 330, 331, 347, 257
}

local function NewMenuPool()
	local self = setmetatable({}, MenuPool)

	self.menus = {}

	self.keys = {
		keyboard = {
			holdForCursor   = holdKey or 19,
			interact        = interactKey or 25,
			activateItem    = activateItemKey or 24
		}
	}

	self.settings = {
		screenEdgeScroll = true,
		holdKeyWithMenuOpen = true
	}

	local resolution = vector2(0, 0)



	self.OnInteract     = nil
	self.OnMouseOver    = nil

	self.alternateFunctions = {}



	local function Process()
		if (IsPauseMenuActive()) then
			if (self:IsAnyMenuOpen()) then
				self:CloseAllMenus()
			end

			return
		end

		if (IsControlJustPressed(0, self.keys.keyboard.holdForCursor) or IsDisabledControlJustPressed(0, self.keys.keyboard.holdForCursor)) then
			if (self:IsAnyMenuOpen()) then
				self:CloseAllMenus()
			end

			SetCursorLocation(0.5, 0.5)

			local resX, resY = GetActiveScreenResolution()
			resolution = vector2(resX, resY)
		end

		--not self.settings.holdKeyWithMenuOpen and self:IsAnyMenuOpen()
		if (IsControlPressed(0, self.keys.keyboard.holdForCursor) or IsDisabledControlPressed(0, self.keys.keyboard.holdForCursor)) then
			SetMouseCursorActiveThisFrame()

			local cursorPosition = GetCursorScreenPosition()

			for i, menu in ipairs(self.menus) do
				if (menu:Visible()) then
					menu:Process(cursorPosition)
					menu:Draw()
				end
			end

			for i, control in ipairs(disabledControls) do
				DisableControlAction(0, control, true)
			end

			local screenPosition, hitSomething, worldPosition, normalDirection, hitEntityHandle

			if (self.OnMouseOver) then
				screenPosition = GetCursorScreenPosition()
				hitSomething, worldPosition, normalDirection, hitEntityHandle = ScreenToWorld(screenPosition, 10000.0)

				self.OnMouseOver(screenPosition, hitSomething, worldPosition, hitEntityHandle, normalDirection)
			end

			if (self.OnInteract and IsDisabledControlJustPressed(0, self.keys.keyboard.interact)) then
				if (screenPosition == nil) then
					screenPosition = GetCursorScreenPosition()
					hitSomething, worldPosition, normalDirection, hitEntityHandle = ScreenToWorld(screenPosition, 10000.0)
				end

				Citizen.CreateThread(function()
					self.OnInteract(screenPosition, hitSomething, worldPosition, hitEntityHandle, normalDirection)
				end)
			end

			for i, alt in ipairs(self.alternateFunctions) do
				if (IsControlJustPressed(0, alt.key) or IsDisabledControlJustPressed(0, alt.key)) then
					if (screenPosition == nil) then
						screenPosition = GetCursorScreenPosition()
						hitSomething, worldPosition, normalDirection, hitEntityHandle = ScreenToWorld(screenPosition, 10000.0)
					end

					Citizen.CreateThread(function()
						alt.Func(screenPosition, hitSomething, worldPosition, hitEntityHandle, normalDirection)
					end)
				end
			end

			if (IsDisabledControlJustPressed(0, self.keys.keyboard.activateItem)) then
				local activatedMenu = false

				for i = #self.menus, 1, -1 do
					if (self.menus[i]:Visible() and self.menus[i]:InBounds(cursorPosition)) then
						local item = self.menus[i]:Activated(cursorPosition)

						activatedMenu = true
						break
					end
				end

				if (not activatedMenu) then
					self:CloseAllMenus()
				end
			elseif (IsDisabledControlJustReleased(0, self.keys.keyboard.activateItem)) then
				for i = #self.menus, 1, -1 do
					if (self.menus[i]:Visible() and self.menus[i]:InBounds(cursorPosition)) then
						local item = self.menus[i]:Released(cursorPosition)
						break
					end
				end
			end

			if (IsDisabledControlJustPressed(0, 16)) then
				for i = #self.menus, 1, -1 do
					if (self.menus[i]:Visible() and self.menus[i].Scroll and self.menus[i]:InBounds(cursorPosition)) then
						self.menus[i]:Scroll("down")
						break
					end
				end
			elseif (IsDisabledControlJustPressed(0, 17)) then
				for i = #self.menus, 1, -1 do
					if (self.menus[i]:Visible() and self.menus[i].Scroll and self.menus[i]:InBounds(cursorPosition)) then
						self.menus[i]:Scroll("up")
						break
					end
				end
			end

			if (self.settings.screenEdgeScroll) then
				if (screenPosition == nil) then
					screenPosition = GetCursorScreenPosition()
				end

				SetMouseCursorSprite(1)

				local frameTime = GetFrameTime()

				if (screenPosition.x > (resolution.x - 10.0) / resolution.x) then
					SetGameplayCamRelativeHeading(GetGameplayCamRelativeHeading() - 60.0 * frameTime)
					SetMouseCursorSprite(7)
				elseif (screenPosition.x < 10.0 / resolution.x) then
					SetGameplayCamRelativeHeading(GetGameplayCamRelativeHeading() + 60.0 * frameTime)
					SetMouseCursorSprite(6)
				end

				-- causes camera problems
				--if (screenPosition.y > (resolution.y - 10.0) / resolution.y) then
				--    SetGameplayCamRelativePitch(GetGameplayCamRelativePitch() - 25.0 * frameTime, 1.0)
				--    SetMouseCursorSprite(9)
				--elseif (screenPosition.y < 10.0 / resolution.y) then
				--    SetGameplayCamRelativePitch(GetGameplayCamRelativePitch() + 25.0 * frameTime, 1.0)
				--    SetMouseCursorSprite(8)
				--end
			end
		elseif (IsControlJustReleased(0, self.keys.keyboard.holdForCursor) or IsDisabledControlJustReleased(0, self.keys.keyboard.holdForCursor)) then
			self:Reset()
		end
	end

	function self:Reset()
		LogDebug("Resetting MenuPool")
		local currMemory = collectgarbage("count")

		for k, menu in pairs(self.menus) do
			if (self.menus[k].Destroy) then
				self.menus[k]:Destroy()
			end
			self.menus[k] = nil
		end
		self.menus = {}

		collectgarbage()

		LogDebug("Done. Deleted " .. (currMemory - collectgarbage("count")) .. " kb of memory.")
	end

	Citizen.CreateThread(function()
		while (true) do
			Citizen.Wait(0)
			Process()
		end
	end)



	return self
end

MenuPool = {}
MenuPool.__index = MenuPool
setmetatable(MenuPool, {
	__call = function(cls, ...)
		return NewMenuPool(...)
	end
})

function MenuPool:IsAnyMenuOpen()
	for i, menu in ipairs(self.menus) do
		if (menu:Visible()) then
			return true
		end
	end

	return false
end

function MenuPool:CloseAllMenus()
	for i, menu in ipairs(self.menus) do
		menu:Visible(false)
	end
end

function MenuPool:AddMenu()
	table.insert(self.menus, Menu(self))

	return self.menus[#self.menus]
end

function MenuPool:AddScrollMenu(maxItems)
	table.insert(self.menus, ScrollMenu(self, maxItems))

	return self.menus[#self.menus]
end

function MenuPool:AddPageMenu(maxItems)
	table.insert(self.menus, PageMenu(self, maxItems))

	return self.menus[#self.menus]
end

function MenuPool:AddAlternateFunction(_key, _Func)
	table.insert(self.alternateFunctions, {
		key = _key,
		Func = _Func
	})
end


local DEFAULT_MAX_ITEMS = 10

local function NewPageMenu(pool, _maxItems)
	local self = setmetatable(Menu(pool), PageMenu)

	-- private
	local visible = false

	local lowerRight = vector2(0, 0)

	local itemList = {}

	local maxItems = _maxItems or DEFAULT_MAX_ITEMS

	local currentIndex = 1

	local pageItem = PageItem(self)

	local border = Border()
	border:Color(self.colors.border)
	border:Parent(self)

	local function RecalculatePosition(_position)
		self.position = _position

		local totalHeight = 0.0
		local nonScaledHeight = 0.0
		for i, item in ipairs(self.objectList) do
			totalHeight = totalHeight + item:Height() * self.scale.y
			nonScaledHeight = nonScaledHeight + item:Height()
		end

		lowerRight = self:AbsolutePosition() + vector2(self.width * self.scale.x, totalHeight)
		if (lowerRight.x > 1.0) then
			if (self.parent ~= nil) then
				self.position = vector2(self.position.x - self.width - self.parent.width, self.position.y)
				lowerRight = vector2(lowerRight.x - self.width - self.parent.width, lowerRight.y)
			else
				self.position = self.position - vector2(lowerRight.x - 1.0, 0.0)
				lowerRight = vector2(1.0, lowerRight.y)
			end
		end
		if (lowerRight.y > 1.0) then
			self.position = self.position - vector2(0.0, lowerRight.y - 1.0)
			lowerRight = vector2(lowerRight.x, 1.0)
		end

		border:Size(lowerRight - self.position)
		border:Size(vector2(self.width, nonScaledHeight))

		local currPos = vector2(0, 0)
		for i, item in ipairs(self.objectList) do
			item:Position(currPos)
			currPos = currPos + vector2(0.0, item:Height())
		end
	end



	function self:SwitchPage(direction)
		if (direction == "right") then
			currentIndex = currentIndex + maxItems
		else
			currentIndex = currentIndex - maxItems
		end

		if (currentIndex < 1) then
			if (#itemList % maxItems == 0) then
				currentIndex = #itemList - maxItems + 1
			else
				currentIndex = #itemList - (#itemList % maxItems - 1)
			end
		end
		if (currentIndex > #itemList) then
			currentIndex = 1
		end

		self:Clear()
		pageItem.text.title = 1 + (math.floor(currentIndex / maxItems))
		self:Add(pageItem)

		for i = currentIndex, currentIndex + maxItems - 1, 1 do
			if (i <= #itemList) then
				self:Add(itemList[i])
			end
		end

		RecalculatePosition(self.position)
	end

	function self:AddAnyItem(item)
		table.insert(itemList, item)

		if (#itemList > maxItems) then
			self:Clear()

			self:Add(pageItem)
			for i = 1, maxItems, 1 do
				if (i <= #itemList) then
					self:Add(itemList[i])
				end
			end
		end

		if (#itemList <= maxItems) then
			self:Add(item)
		end

		RecalculatePosition(self.position)

		return item
	end

	-- processes and draws the menu
	function self:Process(cursorPosition)
	    if (not visible) then
	        return
	    end

	    for i, item in ipairs(self.objectList) do
	        if (item.Process) then
	            item:Process(cursorPosition)
	        end
	    end
	end

	function self:Draw()
		if (not visible) then
			return
		end

		for i, obj in ipairs(self.objectList) do
			obj:Draw()
		end

		border:Draw()
	end

	-- get/set the visibility of the Menu
	function self:Visible(visibility)
	    if (visibility == nil) then
	        return visible
	    end

	    --if (visibility == false) then
	    --    Citizen.CreateThread(function()
	    --        self.OnClosed()
	    --    end)
	    --end

	    visible = visibility
	end

	-- get/set the position of the Menu
	function self:Position(_position)
	    if (_position == nil) then
	        return self.position
	    end

	    RecalculatePosition(_position)
	end

	-- checks if the given position is inside the bounds of the Menu
	function self:InBounds(point)
	    local pos = self:AbsolutePosition()
	    return point.x >= pos.x 
	        and point.y >= pos.y 
	        and point.x < lowerRight.x 
	        and point.y < lowerRight.y
	end

	function self:IsOverlapped()
	    for i, item in ipairs(self.objectList) do
	        if (item.submenu and item.submenu:Visible()) then
	            for j, subItem in ipairs(item.submenu.objectList) do
	                if (subItem.submenu and subItem.submenu.objectList) then
	                    for k, sub2Item in ipairs(subItem.submenu.objectList) do
	                        if (self:InBounds(sub2Item.position + vector2(sub2Item.parent.width, sub2Item.height) * 0.5)) then
	                            return true
	                        end
	                    end
	                end
	            end
	        end
	    end

	    return false
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(itemList) do
			if (itemList[k].Destroy) then
				itemList[k]:Destroy()
			end

			itemList[k] = nil
		end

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



PageMenu = {}
PageMenu.__index = PageMenu
setmetatable(PageMenu, {
	__call = function(cls, ...)
		return NewPageMenu(...)
	end
})

PageMenu.__tostring = function(obj)
	return string.format("PageMenu()")
end

PageMenu.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local DEFAULT_MAX_ITEMS = 10

local function NewScrollMenu(pool, _maxItems)
	local self = setmetatable(Menu(pool), ScrollMenu)

	-- private
	local visible = false

	local lowerRight = vector2(0, 0)

	local itemList = {}

	local maxItems = _maxItems or DEFAULT_MAX_ITEMS

	local currentIndex = 1

	local border = Border()
	border:Color(self.colors.border)
	border:Parent(self)

	local function RecalculatePosition(_position)
		self.position = _position

		local totalHeight = 0.0
		local nonScaledHeight = 0.0
		for i, item in ipairs(self.objectList) do
			totalHeight = totalHeight + item:Height() * self.scale.y
			nonScaledHeight = nonScaledHeight + item:Height()
		end

		lowerRight = self:AbsolutePosition() + vector2(self.width * self.scale.x, totalHeight)
		if (lowerRight.x > 1.0) then
			if (self.parent ~= nil) then
				self.position = vector2(self.position.x - self.width - self.parent.width, self.position.y)
				lowerRight = vector2(lowerRight.x - self.width - self.parent.width, lowerRight.y)
			else
				self.position = self.position - vector2(lowerRight.x - 1.0, 0.0)
				lowerRight = vector2(1.0, lowerRight.y)
			end
		end
		if (lowerRight.y > 1.0) then
			self.position = self.position - vector2(0.0, lowerRight.y - 1.0)
			lowerRight = vector2(lowerRight.x, 1.0)
		end

		border:Size(lowerRight - self.position)
		border:Size(vector2(self.width, nonScaledHeight))

		local currPos = vector2(0, 0)
		for i, item in ipairs(self.objectList) do
			item:Position(currPos)
			currPos = currPos + vector2(0.0, item:Height())
		end
	end

	local upItem    = ScrollItem(self, "up")
	self:Add(upItem)
	local downItem  = ScrollItem(self, "down")



	function self:Scroll(direction)
		if (direction == "down") then
			currentIndex = currentIndex + 1
		else
			currentIndex = currentIndex - 1
		end

		if (currentIndex < 1) then
			currentIndex = 1
		end
		if (currentIndex > #itemList - maxItems + 1) then
			currentIndex = #itemList - maxItems + 1
		end

		self:Clear()
		self:Add(upItem)
		for i = currentIndex, currentIndex + maxItems - 1, 1 do
			if (i <= #itemList) then
				self:Add(itemList[i])
			end
		end
		self:Add(downItem)

		RecalculatePosition(self.position)
	end

	function self:AddAnyItem(item)
		table.insert(itemList, item)

		if (#itemList <= maxItems) then
			self:Remove(downItem)

			self:Add(item)

			self:Add(downItem)
		end

		RecalculatePosition(self.position)

		return item
	end

	-- processes and draws the menu
	function self:Process(cursorPosition)
	    if (not visible) then
	        return
	    end

	    for i, item in ipairs(self.objectList) do
	        if (item.Process) then
	            item:Process(cursorPosition)
	        end
	    end
	end

	function self:Draw()
		if (not visible) then
			return
		end

		local count = 1
		for i, obj in ipairs(self.objectList) do
			obj:Draw()
		end

		border:Draw()
	end

	-- get/set the visibility of the Menu
	function self:Visible(visibility)
	    if (visibility == nil) then
	        return visible
	    end

	    visible = visibility
	end

	-- get/set the position of the Menu
	function self:Position(_position)
	    if (_position == nil) then
	        return self.position
	    end

	    RecalculatePosition(_position)
	end

	-- checks if the given position is inside the bounds of the Menu
	function self:InBounds(point)
	    local pos = self:AbsolutePosition()
	    return point.x >= pos.x 
	        and point.y >= pos.y 
	        and point.x < lowerRight.x 
	        and point.y < lowerRight.y
	end

	function self:IsOverlapped()
	    for i, item in ipairs(self.objectList) do
	        if (item.submenu and item.submenu:Visible()) then
	            for j, subItem in ipairs(item.submenu.objectList) do
	                if (subItem.submenu and subItem.submenu.objectList) then
	                    for k, sub2Item in ipairs(subItem.submenu.objectList) do
	                        if (self:InBounds(sub2Item.position + vector2(sub2Item.parent.width, sub2Item.height) * 0.5)) then
	                            return true
	                        end
	                    end
	                end
	            end
	        end
	    end

	    return false
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(itemList) do
			if (itemList[k].Destroy) then
				itemList[k]:Destroy()
			end

			itemList[k] = nil
		end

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



ScrollMenu = {}
ScrollMenu.__index = ScrollMenu
setmetatable(ScrollMenu, {
	__call = function(cls, ...)
		return NewScrollMenu(...)
	end
})

ScrollMenu.__tostring = function(obj)
	return string.format("ScrollMenu()")
end

ScrollMenu.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end

Menu = {}
Menu.__index = Menu
setmetatable(Menu, {
	__call = function(cls, ...)
		return NewMenu(...)
	end
})

Menu.__tostring = function(obj)
	return string.format("Menu()")
end

Menu.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local funcTable = {}

local exportMenuPool
local exportMenu

local itemList = {}
local submenuList = {}

local OPENING_COOLDOWN = 250



local function GetMenu(menuId)
	if (menuId == nil or menuId == 0) then
		return exportMenu
	end

	if (menuId > #submenuList) then
		return
	end

	return submenuList[menuId]
end

local function AddItemToList(item)
	--if (#itemList % 10 == 0) then
	--	Citizen.Wait(0)
	--end

	table.insert(itemList, item)
	return #itemList
end

local function AddSubmenuToList(submenu)
	table.insert(submenuList, submenu)
	return #submenuList
end

function InitExportMenu()
	exportMenuPool = MenuPool()

	exportMenuPool.OnInteract = function(screenPosition, hitSomething, worldPosition, hitEntity, normalDirection)
		-- cooldown for opening the menu
		if (onCooldown) then
			return
		end
		onCooldown = true
		Citizen.CreateThread(function()
			local timer = GetGameTimer()
			while (GetGameTimer() < timer + OPENING_COOLDOWN) do
				Citizen.Wait(0)
			end

			onCooldown = false
		end)

		-- reset menu
		exportMenuPool:Reset()

		-- empty out item and submenu list
		for k, v in pairs(itemList) do
			itemList[k] = nil
		end
		itemList = {}
		for k, v in pairs(submenuList) do
			submenuList[k] = nil
		end
		submenuList = {}

		-- add first layer menu
		exportMenu = exportMenuPool:AddMenu()

		-- execute registered functions and remove/ignore the ones causing errors
		local toDelete = {}
		for i, func in ipairs(funcTable) do
			local result, error = pcall(func, screenPosition, hitSomething, worldPosition, hitEntity, normalDirection)
			if (not result) then
				table.insert(toDelete, i)
				if (error) then
					LogError("The following error occured and the registered function was removed: \n" .. tostring(error))
				end
			end
		end
		for i = #toDelete, 1, -1 do
			table.remove(funcTable, toDelete[i])
		end

		-- display menu
		exportMenu:Position(screenPosition)
		exportMenu:Visible(true)
	end
end



local function Register(func)
	table.insert(funcTable, func)

	if (exportMenuPool == nil) then
		InitExportMenu()
	end

	return #funcTable
end



local function AddSeparator(menuId)
	local item = GetMenu(menuId):AddSeparator()

	return AddItemToList(item)
end

local function AddTextItem(menuId, title)
	local item = GetMenu(menuId):AddTextItem(title)

	return AddItemToList(item)
end

local function AddItem(menuId, title, func)
	local item = GetMenu(menuId):AddItem(title)
	if (func) then
		item.OnActivate = func
	end

	return AddItemToList(item)
end

local function AddItems(itemList)
	local itemIds = {}

	for i, item in ipairs(itemList) do
		local id = AddItem(item[1], item[2], item[3])

		table.insert(itemIds, id)
	end

	Citizen.Wait(0)

	return itemIds
end

local function AddSpriteItem(menuId, textureDict, textureName)
	local item = GetMenu(menuId):AddSpriteItem(textureDict, textureName)

	return AddItemToList(item)
end

local function AddCheckboxItem(menuId, title, checked)
	local item = GetMenu(menuId):AddCheckboxItem(title, checked)

	return AddItemToList(item)
end

local function AddSubmenu(parentMenuId, title)
	local submenu, item = GetMenu(parentMenuId):AddSubmenu(title)

	return AddSubmenuToList(submenu), AddItemToList(item)
end

local function AddScrollSubmenu(parentMenuId, title, maxItems)
	local scrollSubmenu, item = GetMenu(parentMenuId):AddScrollSubmenu(title, maxItems)

	return AddSubmenuToList(scrollSubmenu), AddItemToList(item)
end

local function AddPageSubmenu(parentMenuId, title, maxItems)
	local pageSubmenu, item = GetMenu(parentMenuId):AddPageSubmenu(title, maxItems)

	return AddSubmenuToList(pageSubmenu), AddItemToList(item)
end



local function OnActivate(itemId, func)
	assert(itemId ~= nil and itemId >= 0 and itemId <= #itemList, "Parameter \"itemId\" must be a valid item id!")
	assert(func ~= nil, "Parameter \"func\" must be a valid function!")

	itemList[itemId].OnActivate = func
end

local function OnRelease(itemId, func)
	assert(itemId ~= nil and itemId >= 0 and itemId <= #itemList, "Parameter \"itemId\" must be a valid item id!")
	assert(func ~= nil, "Parameter \"func\" must be a valid function!")

	itemList[itemId].OnRelease = func
end

local function OnValueChanged(itemId, func)
	assert(itemId ~= nil and itemId >= 0 and itemId <= #itemList, "Parameter \"itemId\" must be a valid item id!")
	assert(func ~= nil, "Parameter \"func\" must be a valid function!")

	itemList[itemId].OnValueChanged = func
end

local function Enabled(itemId, enabled)
	assert(itemId ~= nil and itemId >= 0 and itemId <= #itemList, "Parameter \"itemId\" must be a valid item id!")

	return itemList[itemId]:Enabled(enabled)
end

local function CloseOnActivate(itemId, closeOnActivate)
	assert(itemId ~= nil and itemId >= 0 and itemId <= #itemList, "Parameter \"itemId\" must be a valid item id!")

	itemList[itemId].closeOnActivate = closeOnActivate
end

local function RightText(itemId, text)
	assert(itemId ~= nil and itemId >= 0 and itemId <= #itemList, "Parameter \"itemId\" must be a valid item id!")

	if (text) then
		itemList[itemId]:RightText(text)
	else
		return itemList[itemId].rightText and itemList[itemId].rightText.title
	end
end



exports("Register", Register)

-- menu related
exports("AddSeparator", AddSeparator)
exports("AddTextItem", AddTextItem)
exports("AddItem", AddItem)
exports("AddItems", AddItems)
exports("AddSpriteItem", AddSpriteItem)
exports("AddCheckboxItem", AddCheckboxItem)
exports("AddSubmenu", AddSubmenu)
exports("AddScrollSubmenu", AddScrollSubmenu)
exports("AddPageSubmenu", AddPageSubmenu)

-- item related
exports("OnActivate", OnActivate)
exports("OnRelease", OnRelease)
exports("OnValueChanged", OnValueChanged)
exports("Enabled", Enabled)
exports("CloseOnActivate", CloseOnActivate)
exports("RightText", RightText)