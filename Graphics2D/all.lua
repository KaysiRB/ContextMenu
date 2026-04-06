
local DEFAULT_THICKNESS = 0.001

local function NewBorder(_size, _thickness, _color)
	local self = setmetatable(Container(), Border)

	local size = _size or vector2(1.0, 1.0)

	local thickness = _thickness or DEFAULT_THICKNESS

	local color = _color or Colors.MISSING_COLOR

	local edges = { Rect(), Rect(), Rect(), Rect() }
	for i, edge in ipairs(edges) do
		self:Add(edge)
	end



	local function RecalculateBorder()
		-- pre-calc
		local aspectRatio = GetAspectRatio(false)
		local thick = vector2(thickness, thickness * aspectRatio)-- * self.scale
		local halfThick = thick * 0.5

		local topLeft = -halfThick
		local horizontalSize = vector2(size.x + thick.x, thick.y)
		local verticalSize = vector2(thick.x, size.y + thick.y)

		-- resize rects
		edges[1]:Position(topLeft)
		edges[1]:Size(horizontalSize)
		edges[2]:Position(topLeft)
		edges[2]:Size(verticalSize)
		edges[3]:Position(vector2(topLeft.x, size.y - halfThick.y))
		edges[3]:Size(horizontalSize)
		edges[4]:Position(vector2(size.x - halfThick.x, topLeft.y))
		edges[4]:Size(verticalSize)

		--self:Clear()
		--
		---- add rects
		--self:Add(Rect(topLeft, horizontalSize, color))
		--self:Add(Rect(topLeft, verticalSize, color))
		--self:Add(Rect(vector2(topLeft.x, size.y - halfThick.y), horizontalSize, color))
		--self:Add(Rect(vector2(size.x - halfThick.x, topLeft.y), verticalSize, color))
	end

	-- get/set the size of the Border
	function self:Size(newSize)
		if (not newSize) then
			return size
		end

		size = newSize

		RecalculateBorder()
	end

	-- get/set the color of the Border
	function self:Color(_color)
		if (_color == nil) then
			return color
		end

		color = _color

		for i, obj in ipairs(self.objectList) do
			obj.color = color
		end
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(edges) do
			if (edges[k].Destroy) then
				edges[k]:Destroy()
			end

			edges[k] = nil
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



	RecalculateBorder()

	return self
end

Border = {}
Border.__index = Border
setmetatable(Border, {
	__call = function(cls, ...)
		return NewBorder(...)
	end
})

Border.__tostring = function(border)
	return string.format("Border()")
end

Border.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local function NewContainer(_position)
	local self = setmetatable(Object2D(_position, nil), Container)

	-- list containing all Graphics2D elements to draw
	self.objectList = {}



	-- get/set the position of the Rect
	function self:Position(newPosition)
		if (not newPosition) then
			return self.position
		end

		self.position = newPosition

		-- re-calc children position
		for i, obj in ipairs(self.objectList) do
			obj:Position(obj:Position())
		end
	end

	-- get/set the scale of the Rect
	function self:Scale(newScale)
		if (not newScale) then
			return self.scale
		end

		self.scale = newScale

		-- re-calc children scale
		for i, obj in ipairs(self.objectList) do
			obj:Scale(obj:Scale())
		end
	end

	function self:Draw()
		for i, obj in ipairs(self.objectList) do
			obj:Draw()
		end
	end

	-- add new Graphics2D objects to the Container
	function self:Add(obj)
		obj:Parent(self)

		table.insert(self.objectList, obj)

		return self.objectList[#self.objectList]
	end

	-- remove a Graphics2D object from the Container
	function self:Remove(object)
		for i, obj in ipairs(self.objectList) do
			if (obj == object) then
				table.remove(self.objectList, i)
				return
			end
		end
	end

	-- remove all objects from the Container
	function self:Clear()
		self.objectList = {}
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

Container = {}
Container.__index = Container
setmetatable(Container, {
	__call = function(cls, ...)
		return NewContainer(...)
	end
})

Container.__tostring = function(container)
	return "Container()"
end

Container.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local function NewObject2D(_position, _scale)
	local self = setmetatable({}, Object2D)

	self.parent     = nil
	self.children   = {}

	self.position   = _position or vector2(0.0, 0.0)
	self.scale      = _scale or vector2(1.0, 1.0)



	-- get/set the parent of the Object2D
	function self:Parent(newParent)
		if (not newParent) then
			return self.parent
		end

		if (self.parent) then
			for i, child in ipairs(self.parent.children) do
				if (child == self) then
					table.remove(self.parent.children, i)
					break
				end
			end
		end

		self.parent = newParent

		table.insert(self.parent.children, self)

		self:Position(self:Position())
		self:Scale(self:Scale())
	end

	-- get/set the position of the Object2D
	function self:Position(newPosition)
		if (not newPosition) then
			return self.position
		end

		self.position = newPosition
	end

	-- get/set the scale of the Object2D
	function self:Scale(newScale)
		if (not newScale) then
			return self.scale
		end

		self.scale = newScale
	end

	-- get the absolute screen position of the Object2D
	function self:AbsolutePosition()
		if (self.parent) then
			return self.parent:AbsolutePosition() + self.position * self.parent:AbsoluteScale()
		else
			return self.position
		end
	end

	-- get the absolute screen scale of the Object2D
	function self:AbsoluteScale()
		if (self.parent) then
			return self.parent:AbsoluteScale() * self.scale
		else
			return self.scale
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

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	return self
end

Object2D = {}
Object2D.__index = Object2D
setmetatable(Object2D, {
	__call = function(cls, ...)
		return NewObject2D(...)
	end
})

Object2D.__tostring = function(object2D)
	return string.format("Object2D(%s, %s)", object2D.position, object2D.scale)
end

Object2D.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local function NewRect(_position, _size, _color)
	local self = setmetatable(Object2D(_position, vector2(1.0, 1.0)), Rect)

	-- private
	local internalPosition  = vector2(0.0, 0.0)
	local internalScale     = vector2(1.0, 1.0)

	local size = _size or vector2(1.0, 1.0)

	-- public
	self.color = _color or Colors.White



	-- get/set the position of the Rect
	function self:Position(newPosition)
		if (not newPosition) then
			return self.position
		end

		self.position = newPosition

		internalPosition = self:AbsolutePosition() + (self:AbsoluteScale() * size * 0.5)

		-- re-calc children position
		for i, child in ipairs(self.children) do
			child:Position(child:Position())
		end
	end

	-- get/set the scale of the Rect
	function self:Scale(newScale)
		if (not newScale) then
			return self.scale
		end

		self.scale = newScale

		internalScale = self:AbsoluteScale() * size
		internalPosition = self:AbsolutePosition() + (self:AbsoluteScale() * size * 0.5)

		-- re-calc children scale
		for i, child in ipairs(self.children) do
			child:Scale(child:Scale())
		end
	end

	-- get/set the scale of the Rect
	function self:Size(newSize)
		if (not newSize) then
			return size
		end

		size = newSize

		internalScale = self:AbsoluteScale() * size
		internalPosition = self:AbsolutePosition() + (self:AbsoluteScale() * size * 0.5)
	end
	
	-- get/set the color of the Rect
	function self:Color(newColor)
		if (not newColor) then
			return self.color
		end

		self.color = newColor
	end

	-- draws the Rect to the screen
	function self:Draw()
		DrawRect(internalPosition.x, internalPosition.y, internalScale.x, internalScale.y, self.color.r, self.color.g, self.color.b, self.color.a)
	end

	function self:Destroy()
		LogDebug("Destroyed " .. tostring(self))

		self.parent = nil

		for k, v in pairs(self.children) do
			if (self.children[k].ClearReferences) then
				self.children[k]:ClearReferences()
			end

			self.children[k] = nil
		end

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	-- re-calc position and scale once
	self:Position(_position)
	self:Scale(vector2(1.0, 1.0))

	return self
end

Rect = {}
Rect.__index = Rect
setmetatable(Rect, {
	__call = function(cls, ...)
		return NewRect(...)
	end
})

Rect.__tostring = function(rect)
	return string.format("Rect(%s, %s, %s)", rect:Position(), rect:Size(), rect.color)
end

Rect.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local function NewSprite(_dict, _name, _position, _size, _angle, _color)
	local self = setmetatable(Object2D(_position, vector2(1.0, 1.0)), Sprite)

	-- private
	local dict = _dict
	local name = _name

	local internalPosition  = vector2(0, 0)
	local internalScale     = vector2(1, 1)

	-- public
	local size = _size or vector2(1.0, 1.0)

	self.angle  = _angle or 0.0
	self.color  = _color or Colors.White



	-- get/set the position of the Rect
	function self:Position(newPosition)
		if (not newPosition) then
			return self.position
		end

		self.position = newPosition

		internalPosition = self:AbsolutePosition() + (self:AbsoluteScale() * size * 0.5)

		-- re-calc children position
		for i, child in ipairs(self.children) do
			child:Position(child:Position())
		end
	end

	-- get/set the scale of the Rect
	function self:Scale(newScale)
		if (not newScale) then
			return self.scale
		end

		self.scale = newScale

		internalScale = self:AbsoluteScale() * size
		internalPosition = self:AbsolutePosition() + (self:AbsoluteScale() * size * 0.5)

		-- re-calc children scale
		for i, child in ipairs(self.children) do
			child:Scale(child:Scale())
		end
	end

	-- get/set the size of the Rect
	function self:Size(newSize)
		if (not newSize) then
			return size
		end

		size = newSize

		internalScale = self:AbsoluteScale() * size
		internalPosition = self:AbsolutePosition() + (self:AbsoluteScale() * size * 0.5)

		-- re-calc children scale
		for i, child in ipairs(self.children) do
			child:Scale(child:Scale())
		end
	end

	-- draw the Sprite to the screen
	function self:Draw()
		DrawSprite(
			dict, name, 
			internalPosition.x, internalPosition.y, 
			internalScale.x, internalScale.y, 
			self.angle, 
			self.color.r, self.color.g, self.color.b, self.color.a
		)
	end

	-- get the texture dictionary of the Sprite
	function self:Dict()
		return dict
	end

	-- get the name of the Sprite
	function self:Name()
		return name
	end

	function self:Sprite(_dict, _name)
		dict = _dict
		name = _name

		-- request dictionary
		if (not HasStreamedTextureDictLoaded(dict)) then
			RequestStreamedTextureDict(dict, true)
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

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	-- request dictionary
	if (not HasStreamedTextureDictLoaded(dict)) then
		RequestStreamedTextureDict(dict, true)
	end

	-- re-calc position and scale once
	self:Position(_position)
	self:Scale(vector2(1.0, 1.0))

	return self
end

Sprite = {}
Sprite.__index = Sprite
setmetatable(Sprite, {
	__call = function(cls, ...)
		return NewSprite(...)
	end
})

Sprite.__tostring = function(sprite)
	return string.format("Sprite(\"%s\", \"%s\")", sprite:Dict(), sprite:Name())
end

Sprite.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local function NewSpriteUV(_dict, _name, _position, _size, _angle, _color)
	local self = setmetatable(Object2D(_position, vector2(1.0, 1.0)), Sprite)

	-- private
	local dict = _dict
	local name = _name

	local internalPosition  = vector2(0, 0)
	local internalScale     = vector2(1, 1)

	local size = _size or vector2(1.0, 1.0)

	-- public
	self.angle  = _angle or 0.0
	self.color  = _color or Colors.White

	self.uv1 = vector2(0.0, 0.0)
	self.uv2 = vector2(1.0, 1.0)



	-- get/set the position of the Rect
	function self:Position(newPosition)
		if (not newPosition) then
			return self.position
		end

		self.position = newPosition

		internalPosition = self:AbsolutePosition() + (self:AbsoluteScale() * size * 0.5)

		-- re-calc children position
		for i, child in ipairs(self.children) do
			child:Position(child:Position())
		end
	end

	-- get/set the scale of the Rect
	function self:Scale(newScale)
		if (not newScale) then
			return self.scale
		end

		self.scale = newScale

		internalScale = self:AbsoluteScale() * size
		internalPosition = self:AbsolutePosition() + (self:AbsoluteScale() * size * 0.5)

		-- re-calc children scale
		for i, child in ipairs(self.children) do
			child:Scale(child:Scale())
		end
	end

	-- draw the Sprite to the screen
	function self:Draw()
		DrawSpriteUv(
			dict, name, 
			internalPosition.x, internalPosition.y, 
			internalScale.x, internalScale.y, 
			self.uv1.x, self.uv1.y, self.uv2.x, self.uv2.y, 
			self.angle, 
			self.color.r, self.color.g, self.color.b, self.color.a
		)
	end

	-- get the texture dictionary of the SpriteUV
	function self:Dict()
		return dict
	end

	-- get the name of the SpriteUV
	function self:Name()
		return name
	end

	function self:Sprite(_dict, _name)
		dict = _dict
		name = _name

		-- request dictionary
		if (not HasStreamedTextureDictLoaded(dict)) then
			RequestStreamedTextureDict(dict, true)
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

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	-- request dictionary
	if (not HasStreamedTextureDictLoaded(dict)) then
		RequestStreamedTextureDict(dict, true)
	end

	-- re-calc position and scale once
	self:Position(_position)
	self:Scale(vector2(1.0, 1.0))

	return self
end

SpriteUV = {}
SpriteUV.__index = SpriteUV
setmetatable(SpriteUV, {
	__call = function(cls, ...)
		return NewSpriteUV(...)
	end
})

SpriteUV.__tostring = function(sprite)
	return string.format("SpriteUV(\"%s\", \"%s\")", sprite:Dict(), sprite:Name())
end

SpriteUV.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end


local function NewText(_title, _color, _position, _size, _alignment)
	local self = setmetatable(Object2D(_position, vector2(1.0, 1.0)), Text)

	-- private
	local internalPosition  = vector2(0.0, 0.0)
	local internalSize      = 1.0

	local size = _size or 0.3

	-- public
	self.title = _title or "MISSING_TEXT"

	self.alignment  = _alignment or TextAlignment.Left
	self.maxWidth   = 0.0

	self.font = TextFont.Default

	self.color = _color or Colors.White

	self.shadowDistance = 0
	self.shadowColor    = Colors.Black



	-- get/set the position of the Text
	function self:Position(newPosition)
		if (not newPosition) then
			return self.position
		end

		self.position = newPosition

		internalPosition = self:AbsolutePosition()

		-- re-calc children position
		for i, child in ipairs(self.children) do
			child:Position(child:Position())
		end
	end

	-- get/set the scale of the Text
	function self:Scale(newScale)
		if (not newScale) then
			return self.scale
		end

		self.scale = newScale

		internalSize = self:AbsoluteScale() * size

		self:Position(self:Position())

		-- re-calc children scale
		for i, child in ipairs(self.children) do
			child:Scale(child:Scale())
		end
	end

	-- get/set the scale of the Text
	function self:Size(newSize)
		if (not newSize) then
			return size
		end

		size = newSize

		internalSize = self:AbsoluteScale() * size
	end

	-- get the total width of the Text
	function self:GetWidth()
		BeginTextCommandGetWidth("CELL_EMAIL_BCON")

		AddTextComponentSubstringPlayerName(self.title)

		SetTextScale(0.0, internalSize)

		SetTextJustification(self.alignment)
		if (self.maxWidth > 0.0) then
			if (self.alignment == TextAlignment.Left) then
				SetTextWrap(internalPosition.x, internalPosition.x + self.maxWidth)
			elseif (self.alignment == TextAlignment.Center) then
				SetTextWrap(internalPosition.x - self.maxWidth * 0.5, internalPosition.x + self.maxWidth * 0.5)
			elseif (self.alignment == TextAlignment.Right) then
				SetTextWrap(internalPosition.x - self.maxWidth, internalPosition.x)
			end
		end

		SetTextFont(self.font)

		return EndTextCommandGetWidth(true)
	end

	-- get the total height of the Text
	function self:GetHeight()
		return self:GetLineCount() * GetRenderedCharacterHeight(internalSize, self.font)

		-- also include line spacing
		--local lineCount = self:GetLineCount()
		--return lineCount * GetRenderedCharacterHeight(internalSize, self.font) + (lineCount - 1) * 0.006
	end

	-- get the height of a single line of the Text
	function self:GetSingleLineHeight()
		return GetRenderedCharacterHeight(internalSize, self.font)
	end

	-- get the line count of the Text
	function self:GetLineCount()
		BeginTextCommandLineCount("CELL_EMAIL_BCON")

		AddTextComponentSubstringPlayerName(self.title)

		SetTextScale(0.0, internalSize)

		SetTextJustification(self.alignment)
		if (self.maxWidth > 0.0) then
			if (self.alignment == TextAlignment.Left) then
				SetTextWrap(internalPosition.x, internalPosition.x + self.maxWidth)
			elseif (self.alignment == TextAlignment.Center) then
				SetTextWrap(internalPosition.x - self.maxWidth * 0.5, internalPosition.x + self.maxWidth * 0.5)
			elseif (self.alignment == TextAlignment.Right) then
				SetTextWrap(internalPosition.x - self.maxWidth, internalPosition.x)
			end
		end

		SetTextFont(self.font)

		return EndTextCommandLineCount(true)
	end

	-- draw the Text to the screen
	function self:Draw()
		SetTextScale(0.0, internalSize)
		SetTextColour(self.color.r, self.color.g, self.color.b, self.color.a)

		SetTextJustification(self.alignment)

		if (self.maxWidth > 0.0) then
			if (self.alignment == TextAlignment.Left) then
				SetTextWrap(internalPosition.x, internalPosition.x + self.maxWidth)
			elseif (self.alignment == TextAlignment.Center) then
				SetTextWrap(internalPosition.x - self.maxWidth * 0.5, internalPosition.x + self.maxWidth * 0.5)
			elseif (self.alignment == TextAlignment.Right) then
				SetTextWrap(internalPosition.x - self.maxWidth, internalPosition.x)
			end
		end

		SetTextFont(self.font)

		if (self.shadowDistance > 0) then
			SetTextDropshadow(self.shadowDistance, self.shadowColor.r, self.shadowColor.g, self.shadowColor.b, self.shadowColor.a)
		end

		BeginTextCommandDisplayText("CELL_EMAIL_BCON")
		AddTextComponentSubstringPlayerName(self.title)
		EndTextCommandDisplayText(internalPosition.x, internalPosition.y)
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

		for k, v in pairs(self) do
			self[k] = nil
		end
	end



	-- re-calc position and scale once
	self:Position(_position)
	self:Scale(vector2(1.0, 1.0))

	return self
end

Text = {}
Text.__index = Text
setmetatable(Text, {
	__call = function(cls, ...)
		return NewText(...)
	end
})

Text.__tostring = function(text)
	return string.format("Text(\"%s\")", text.title)
end

Text.__gc = function(obj)
	if (obj.Destroy) then
		obj:Destroy()
	end
end
