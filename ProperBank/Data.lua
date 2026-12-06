local _, ns = ...

local BAG_ICON = "Interface\\Icons\\INV_Misc_Bag_08"
ns.DEFAULT_BAG_ICON = BAG_ICON

local EQUIP_SLOTS = {
	"HEAD", "NECK", "SHOULDER", "BODY", "CHEST", "WAIST", "LEGS", "FEET",
	"WRIST", "HAND", "FINGER1", "FINGER2", "TRINKET1", "TRINKET2",
	"BACK", "MAINHAND", "OFFHAND", "RANGED", "TABARD",
}

function ns:ValidateRules()
	local known = { unsorted = true }
	local bags = self.char.bags
	local clean = {}
	for i = 1, #bags do
		local bag = bags[i]
		if type(bag) == "table" and type(bag.id) == "string" and bag.id ~= "" and bag.id ~= "all" and bag.id ~= "unsorted" and type(bag.name) == "string" and bag.name ~= "" then
			known[bag.id] = true
			clean[#clean + 1] = bag
		end
	end
	self.char.bags = clean
	for key, bagID in pairs(self.char.byItemID) do
		if not known[bagID] then
			self.char.byItemID[key] = nil
		end
	end
	for key, bagID in pairs(self.char.byGUID) do
		if bagID ~= "unsorted" and not known[bagID] then
			self.char.byGUID[key] = nil
		end
	end
	if self.char.view ~= "all" and self.char.view ~= "unsorted" and not known[self.char.view] then
		self.char.view = "all"
	end
end

function ns:GetBag(id)
	if id == "unsorted" then
		return { id = "unsorted", name = "Unsorted", system = true }
	end
	local bags = self.char and self.char.bags
	if not bags then
		return nil
	end
	for i = 1, #bags do
		if bags[i].id == id then
			return bags[i]
		end
	end
	return nil
end

function ns:BagIndex(id)
	local bags = self.char.bags
	for i = 1, #bags do
		if bags[i].id == id then
			return i
		end
	end
	return nil
end

function ns:BagForItem(item)
	local guid = item and item.guid
	if guid and self.char.byGUID[guid] then
		local bagID = self.char.byGUID[guid]
		if bagID == "unsorted" or self:GetBag(bagID) then
			return bagID
		end
	end
	local itemID = item and item.itemID
	if itemID and self.char.byItemID[itemID] then
		local bagID = self.char.byItemID[itemID]
		if self:GetBag(bagID) then
			return bagID
		end
	end
	return "unsorted"
end

function ns:NewID()
	local char = self.char
	char.nextID = (char.nextID or 0) + 1
	return "bag" .. char.nextID
end

function ns:CreateBag(name, extra, silent)
	name = ns.Trim(name)
	if name == "" then
		self:Print("Enter a bag name.")
		return nil
	end
	if #name > 32 then
		name = name:sub(1, 32)
	end
	local bag = {
		id = self:NewID(),
		name = name,
	}
	if type(extra) == "table" then
		bag.setID = ns.SafeNumber(extra.setID)
		bag.icon = ns.SafeNumber(extra.icon)
	end
	self.char.bags[#self.char.bags + 1] = bag
	if not silent then
		self.char.view = "all"
		self:RequestRefresh()
	end
	return bag
end

function ns:RenameBag(id, name)
	local bag = self:GetBag(id)
	name = ns.Trim(name)
	if not bag or bag.system or name == "" then
		self:Print("Enter a bag name.")
		return
	end
	if #name > 32 then
		name = name:sub(1, 32)
	end
	bag.name = name
	self:RequestRefresh()
end

function ns:SetBagIcon(id, icon)
	local bag = self:GetBag(id)
	if not bag or bag.system or icon == nil or ns.IsSecret(icon) then
		return
	end
	if type(icon) == "number" then
		if icon <= 0 or icon == 134400 then
			return
		end
	elseif type(icon) ~= "string" or icon == "" then
		return
	end
	bag.icon = icon
	self:RequestRefresh()
end

function ns:CursorItemIcon()
	if not GetCursorInfo then
		return nil
	end
	local ok, kind, itemID = pcall(GetCursorInfo)
	if not ok or kind ~= "item" then
		return nil
	end
	return self:BagFileID(itemID)
end

function ns:DeleteBag(id)
	if id == "unsorted" or id == "all" then
		return
	end
	local bags = self.char.bags
	for i = #bags, 1, -1 do
		if bags[i].id == id then
			table.remove(bags, i)
		end
	end
	for key, bagID in pairs(self.char.byItemID) do
		if bagID == id then
			self.char.byItemID[key] = nil
		end
	end
	for key, bagID in pairs(self.char.byGUID) do
		if bagID == id then
			self.char.byGUID[key] = nil
		end
	end
	if self.char.view == id then
		self.char.view = "all"
	end
	if self.char.collapsed then
		self.char.collapsed[id] = nil
	end
	self:RequestRefresh()
end

function ns:OrderedBags(includeAll)
	local list = {}
	if includeAll then
		list[#list + 1] = { id = "all", name = "All", system = true }
	end
	local unsorted = self:GetBag("unsorted")
	local first = self:Settings().unsortedFirst
	if first then
		list[#list + 1] = unsorted
	end
	local bags = self.char.bags
	for i = 1, #bags do
		list[#list + 1] = bags[i]
	end
	if not first then
		list[#list + 1] = unsorted
	end
	return list
end

function ns:IsBagCollapsed(bagID)
	if self.search and self.search ~= "" then
		return false
	end
	local map = self.char and self.char.collapsed
	return type(map) == "table" and map[bagID] and true or false
end

function ns:ToggleBagCollapsed(bagID)
	if not bagID or bagID == "all" then
		return
	end
	local map = self.char.collapsed
	if type(map) ~= "table" then
		map = {}
		self.char.collapsed = map
	end
	if map[bagID] then
		map[bagID] = nil
	else
		map[bagID] = true
	end
	self:RequestRefresh()
end

function ns:SetAllBagsCollapsed(collapsed)
	local map = self.char.collapsed
	if type(map) ~= "table" then
		map = {}
		self.char.collapsed = map
	end
	local bags = self.char.bags
	for i = 1, #bags do
		map[bags[i].id] = collapsed and true or nil
	end
	map.unsorted = collapsed and true or nil
	self:RequestRefresh()
end

function ns:MoveBag(id, delta)
	local index = self:BagIndex(id)
	if not index then
		return
	end
	local target = index + delta
	local bags = self.char.bags
	if target < 1 or target > #bags then
		return
	end
	bags[index], bags[target] = bags[target], bags[index]
	self:RequestRefresh()
end

function ns:FindBagBySet(setID)
	local bags = self.char.bags
	for i = 1, #bags do
		if bags[i].setID == setID then
			return bags[i]
		end
	end
	return nil
end

function ns:SetItemRule(itemID, bagID)
	itemID = ns.SafeNumber(itemID)
	if not itemID or itemID <= 0 or not self:GetBag(bagID) then
		return
	end
	self.char.byItemID[itemID] = bagID
end

function ns:SetGUIDRule(guid, bagID)
	guid = ns.GUIDKey(guid)
	if not guid then
		return false
	end
	if bagID ~= "unsorted" and not self:GetBag(bagID) then
		return false
	end
	self.char.byGUID[guid] = bagID
	return true
end

function ns:NoteGUIDItem(itemID)
	itemID = ns.SafeNumber(itemID)
	if not itemID then
		return
	end
	self.char.guidItemIDs = self.char.guidItemIDs or {}
	self.char.guidItemIDs[itemID] = true
end

function ns:ClearItemID(itemID)
	itemID = ns.SafeNumber(itemID)
	if itemID then
		self.char.byItemID[itemID] = nil
	end
end

function ns:ClearGUID(guid)
	guid = ns.GUIDKey(guid)
	if guid then
		self.char.byGUID[guid] = nil
	end
end

function ns:FileItem(item, bagID, exact)
	if not item or not item.itemID then
		return
	end
	if bagID ~= "unsorted" and not self:GetBag(bagID) then
		return
	end
	local filedExact = false
	if exact then
		self:EnsureGUID(item)
		if item.guid and self:SetGUIDRule(item.guid, bagID == "unsorted" and "unsorted" or bagID) then
			self:NoteGUIDItem(item.itemID)
			filedExact = true
		end
	end
	if not filedExact then
		if item.guid then
			self:ClearGUID(item.guid)
		end
		if bagID == "unsorted" then
			self:ClearItemID(item.itemID)
		else
			self:SetItemRule(item.itemID, bagID)
		end
	end
	if self.char.collapsed then
		self.char.collapsed[bagID] = nil
	end
	self:RequestRefresh()
end

local function AddContainer(ids, bagID)
	if bagID == nil then
		return
	end
	local ok, slots = pcall(C_Container.GetContainerNumSlots, bagID)
	slots = ok and ns.SafeNumber(slots) or nil
	if slots and slots > 0 then
		ids[#ids + 1] = bagID
	end
end

function ns:BagContainerIDs()
	local ids = {}
	local index = Enum and Enum.BagIndex
	AddContainer(ids, index and index.Backpack or 0)
	for i = 1, 4 do
		AddContainer(ids, index and index["Bag_" .. i] or i)
	end
	if index and index.ReagentBag ~= nil then
		AddContainer(ids, index.ReagentBag)
	end
	if #ids == 0 then
		ids[1] = 0
	end
	return ids
end

function ns:BankContainerIDs()
	local ids = {}
	local seen = {}
	local bankType = self:CharacterBankType()
	if C_Bank and C_Bank.FetchPurchasedBankTabIDs and bankType ~= nil then
		local ok, purchased = pcall(C_Bank.FetchPurchasedBankTabIDs, bankType)
		if ok and type(purchased) == "table" and not ns.IsSecretTable(purchased) then
			for i = 1, #purchased do
				local bagID = ns.SafeNumber(purchased[i])
				if bagID and not seen[bagID] then
					seen[bagID] = true
					AddContainer(ids, bagID)
				end
			end
		end
	end
	if #ids == 0 and Enum and Enum.BagIndex then
		for i = 1, 9 do
			AddContainer(ids, Enum.BagIndex["CharacterBankTab_" .. i])
		end
	end
	return ids
end

function ns:BankBagInventoryID(bagID)
	bagID = ns.SafeNumber(bagID)
	if not bagID then
		return nil
	end
	if C_Container and C_Container.ContainerIDToInventoryID then
		local ok, inv = pcall(C_Container.ContainerIDToInventoryID, bagID)
		inv = ok and ns.SafeNumber(inv)
		if inv then
			return inv
		end
	end
	if ContainerIDToInventoryID then
		local ok, inv = pcall(ContainerIDToInventoryID, bagID)
		return ok and ns.SafeNumber(inv) or nil
	end
	return nil
end

function ns:BankFreeSlots()
	local free = 0
	if not C_Container or not C_Container.GetContainerNumFreeSlots then
		return 0
	end
	local ids = self:BankContainerIDs()
	for i = 1, #ids do
		local ok, count = pcall(C_Container.GetContainerNumFreeSlots, ids[i])
		count = ok and ns.SafeNumber(count) or 0
		free = free + count
	end
	return free
end

function ns:ReadBankTab(tab, index)
	if type(tab) ~= "table" or ns.IsSecretTable(tab) then
		return nil
	end
	local icon = tab.icon
	if ns.IsSecret(icon) or (type(icon) ~= "number" and type(icon) ~= "string") then
		icon = nil
	end
	return {
		bagID = ns.SafeNumber(tab.ID or tab.id),
		name = ns.SafeString(tab.name),
		icon = icon,
		index = index,
	}
end

function ns:BankBagCount()
	local total = NUM_BANKBAGSLOTS
	if ns.IsSecret(total) or type(total) ~= "number" or total < 7 then
		total = 7
	end
	return total
end

function ns:BankBagContainerID(index)
	local offset = NUM_BAG_SLOTS
	if ns.IsSecret(offset) or type(offset) ~= "number" then
		offset = 4
	end
	return offset + index
end

function ns:BagFileID(itemID)
	itemID = ns.SafeNumber(itemID)
	if not itemID then
		return nil
	end
	if C_Item and C_Item.GetItemIconByID then
		local ok, file = pcall(C_Item.GetItemIconByID, itemID)
		file = ok and ns.SafeNumber(file) or nil
		if file and file ~= 134400 then
			return file
		end
	end
	local icon = self:StaticItemData(itemID).icon
	if icon and icon ~= 134400 then
		return icon
	end
	return nil
end

function ns:ItemIsBag(itemID)
	itemID = ns.SafeNumber(itemID)
	if not itemID or not C_Item or not C_Item.GetItemInfoInstant then
		return false
	end
	local ok, _, _, _, equipLoc, _, classID = pcall(C_Item.GetItemInfoInstant, itemID)
	if not ok then
		return false
	end
	if ns.SafeString(equipLoc) == "INVTYPE_BAG" then
		return true
	end
	local container = Enum and Enum.ItemClass and Enum.ItemClass.Container or 1
	return ns.SafeNumber(classID) == container
end

function ns:InventoryItemID(inv)
	inv = ns.SafeNumber(inv)
	if not inv or inv <= 0 then
		return nil
	end
	if GetInventoryItemID then
		local ok, id = pcall(GetInventoryItemID, "player", inv)
		if ok and ns.IsSecret(id) then
			return id
		end
		id = ok and ns.SafeNumber(id) or nil
		if id then
			return id
		end
	end
	if GetInventoryItemLink then
		local ok, link = pcall(GetInventoryItemLink, "player", inv)
		if ok and type(link) == "string" then
			return tonumber(string.match(link, "item:(%d+)"))
		end
	end
	return nil
end

function ns:CharacterBagSlot(inv)
	inv = ns.SafeNumber(inv)
	if not inv then
		return false
	end
	local slots = self.characterBagSlots
	if not slots then
		slots = {}
		local function add(id)
			id = ns.SafeNumber(id)
			if id and id > 0 then
				slots[id] = true
			end
		end
		local bags = NUM_BAG_SLOTS
		if ns.IsSecret(bags) or type(bags) ~= "number" then
			bags = 4
		end
		for i = 1, bags do
			add(self:BankBagInventoryID(i))
		end
		if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag then
			local reagent = Enum.BagIndex.ReagentBag
			if reagent ~= (bags + 1) then
				add(self:BankBagInventoryID(reagent))
			end
		end
		if GetInventorySlotInfo then
			for i = 0, 3 do
				local ok, id = pcall(GetInventorySlotInfo, "BAG" .. i .. "SLOT")
				if ok then
					add(id)
				end
			end
		end
		for id = 19, 23 do
			slots[id] = true
		end
		for id = 31, 35 do
			slots[id] = true
		end
		self.characterBagSlots = slots
	end
	return slots[inv] == true
end

function ns:BankBagInvCandidates(index)
	local list, seen = {}, {}
	local function add(inv)
		inv = ns.SafeNumber(inv)
		if not inv or inv <= 0 or seen[inv] or self:CharacterBagSlot(inv) then
			return
		end
		seen[inv] = true
		list[#list + 1] = inv
	end
	if BankButtonIDToInvSlotID then
		local ok, inv = pcall(BankButtonIDToInvSlotID, index, 1)
		if ok then
			add(inv)
		end
	end
	add(59 + index)
	add(63 + index)
	add(67 + index)
	add(79 + index)
	add(87 + index)
	add(self:BankBagInventoryID(self:BankBagContainerID(index)))
	add(self:BankBagInventoryID(5 + index))
	return list
end

function ns:IsBankTabLabel(text)
	text = ns.SafeString(text)
	if text == "" then
		return false
	end
	return string.find(string.lower(text), "bank tab", 1, true) ~= nil
end

function ns:ItemName(itemID)
	itemID = ns.SafeNumber(itemID)
	if not itemID then
		return ""
	end
	if C_Item and C_Item.GetItemNameByID then
		local ok, name = pcall(C_Item.GetItemNameByID, itemID)
		if ok and type(name) == "string" and not ns.IsSecret(name) then
			return name
		end
	end
	if C_Item and C_Item.GetItemInfo then
		local ok, name = pcall(C_Item.GetItemInfo, itemID)
		if ok and type(name) == "string" and not ns.IsSecret(name) then
			return name
		end
	end
	return ""
end

function ns:ContainerName(bagID)
	if bagID == nil then
		return ""
	end
	local reader = (C_Container and C_Container.GetBagName) or GetBagName
	if not reader then
		return ""
	end
	local ok, text = pcall(reader, bagID)
	if ok and type(text) == "string" and not ns.IsSecret(text) then
		return text
	end
	return ""
end

function ns:IsCharacterBankTabSlot(inv)
	inv = ns.SafeNumber(inv)
	if not inv then
		return false
	end
	local offset = NUM_BAG_SLOTS
	if ns.IsSecret(offset) or type(offset) ~= "number" then
		offset = 4
	end
	for bagID = 1, offset + self:BankBagCount() do
		if self:BankBagInventoryID(bagID) == inv and self:IsBankTabLabel(self:ContainerName(bagID)) then
			return true
		end
	end
	if Enum and Enum.BagIndex then
		for i = 1, 9 do
			local bagID = Enum.BagIndex["CharacterBankTab_" .. i]
			if bagID ~= nil and self:BankBagInventoryID(bagID) == inv and self:IsBankTabLabel(self:ContainerName(bagID)) then
				return true
			end
		end
	end
	return false
end

function ns:EquippedBankBags()
	local found, seen = {}, {}
	for index = 1, self:BankBagCount() do
		local candidates = self:BankBagInvCandidates(index)
		for i = 1, #candidates do
			local inv = candidates[i]
			if not seen[inv] and not self:IsCharacterBankTabSlot(inv) then
				seen[inv] = true
				local itemID = self:InventoryItemID(inv)
				if (ns.IsSecret(itemID) or self:ItemIsBag(itemID)) and not self:IsBankTabLabel(self:ItemName(itemID)) then
					local icon = self:BagFileID(itemID)
					if not icon and GetInventoryItemTexture then
						local okT, tex = pcall(GetInventoryItemTexture, "player", inv)
						if okT and ns.IsSecret(tex) then
							icon = tex
						end
					end
					found[#found + 1] = {
						inv = inv,
						itemID = itemID,
						icon = icon,
					}
				end
			end
		end
	end
	table.sort(found, function(a, b)
		return a.inv < b.inv
	end)
	return found
end

function ns:NextBankSlotCost(purchased)
	local function take(price)
		if ns.IsSecret(price) then
			return price
		end
		local amount = ns.SafeNumber(price)
		if amount and amount > 0 then
			return amount
		end
		return nil
	end
	if GetBankSlotCost then
		local ok, price = pcall(GetBankSlotCost, purchased)
		local cost = ok and take(price) or nil
		if not cost then
			ok, price = pcall(GetBankSlotCost)
			cost = ok and take(price) or nil
		end
		if cost then
			return cost
		end
	end
	local costs = { 1000, 10000, 100000, 250000, 500000, 1000000 }
	purchased = ns.SafeNumber(purchased) or 0
	return costs[purchased + 1]
end

function ns:BankBagSlots()
	local purchased, isFull = 0, false
	if GetNumBankSlots then
		local ok, num, full = pcall(GetNumBankSlots)
		purchased = ok and not ns.IsSecret(num) and ns.SafeNumber(num) or 0
		if ok and not ns.IsSecret(full) then
			isFull = full == true or full == 1
		end
	end
	local total = self:BankBagCount()
	local equipped = self:EquippedBankBags()
	if purchased < 1 and #equipped > 0 then
		purchased = #equipped
	end
	local slots = {}
	for i = 1, total do
		local bagID = self:BankBagContainerID(i)
		local owned = i <= purchased
		local bag = owned and equipped[i] or nil
		local name, slotCount, free
		local reader = (C_Container and C_Container.GetBagName) or GetBagName
		if reader then
			local okName, text = pcall(reader, bagID)
			if okName and type(text) == "string" and text ~= "" and not ns.IsSecret(text) then
				name = text
			end
		end
		if owned and C_Container and C_Container.GetContainerNumSlots then
			local okN, count = pcall(C_Container.GetContainerNumSlots, bagID)
			local okF, open = pcall(C_Container.GetContainerNumFreeSlots, bagID)
			slotCount = okN and ns.SafeNumber(count) or 0
			free = okF and ns.SafeNumber(open) or 0
		end
		local inv = bag and bag.inv or nil
		if not inv and owned then
			local candidates = self:BankBagInvCandidates(i)
			inv = candidates[1]
		end
		slots[#slots + 1] = {
			index = i,
			bagID = bagID,
			inv = inv,
			name = name or (bag and "Bank bag") or ("Bank Bag " .. i),
			icon = bag and bag.icon or nil,
			owned = owned,
			locked = not owned,
			hasBag = bag ~= nil,
			slots = slotCount or 0,
			free = free or 0,
		}
	end
	local purchase
	if not isFull and purchased < total then
		purchase = { cost = self:NextBankSlotCost(purchased) }
	end
	return slots, purchase
end


function ns:BankTabSlots()
	local slots = {}
	local bankType = self:CharacterBankType()
	if C_Bank and C_Bank.FetchPurchasedBankTabData and bankType ~= nil then
		local ok, data = pcall(C_Bank.FetchPurchasedBankTabData, bankType)
		if ok and type(data) == "table" and not ns.IsSecretTable(data) then
			for i = 1, #data do
				local slot = self:ReadBankTab(data[i], i)
				if slot then
					slot.owned = true
					slot.locked = false
					slots[#slots + 1] = slot
				end
			end
		end
	end
	if #slots == 0 then
		local ids = self:BankContainerIDs()
		for i = 1, #ids do
			slots[#slots + 1] = {
				bagID = ids[i],
				name = "Bag " .. i,
				index = i,
				owned = true,
				locked = false,
			}
		end
	end
	for i = 1, #slots do
		local slot = slots[i]
		slot.slots = 0
		slot.free = 0
		if slot.bagID and C_Container and C_Container.GetContainerNumSlots then
			local okN, num = pcall(C_Container.GetContainerNumSlots, slot.bagID)
			local okF, free = pcall(C_Container.GetContainerNumFreeSlots, slot.bagID)
			slot.slots = okN and ns.SafeNumber(num) or 0
			slot.free = okF and ns.SafeNumber(free) or 0
		end
		if not slot.icon then
			local inv = self:BankBagInventoryID(slot.bagID)
			slot.inv = inv
			if inv and GetInventoryItemTexture then
				local okT, tex = pcall(GetInventoryItemTexture, "player", inv)
				if okT and not ns.IsSecret(tex) and (type(tex) == "string" or type(tex) == "number") then
					slot.icon = tex
				end
			end
		end
		if slot.name == "" then
			slot.name = "Bag " .. i
		end
	end
	local purchase
	if C_Bank and C_Bank.CanPurchaseBankTab and bankType ~= nil then
		local ok, can = pcall(C_Bank.CanPurchaseBankTab, bankType)
		if ok and not ns.IsSecret(can) and can == true then
			local cost
			if C_Bank.FetchNextPurchasableBankTabData then
				local okD, data = pcall(C_Bank.FetchNextPurchasableBankTabData, bankType)
				if okD and type(data) == "table" and not ns.IsSecretTable(data) then
					cost = ns.SafeNumber(data.tabCost or data.cost or data.price)
				end
			end
			purchase = { cost = cost }
		end
	end
	return slots, purchase
end

function ns:ReplaceBankBag(bagID, inv)
	if GetCursorInfo() ~= "item" then
		return false
	end
	inv = ns.SafeNumber(inv) or self:BankBagInventoryID(bagID)
	if not inv then
		return false
	end
	if C_Container and C_Container.PutItemInBag then
		return pcall(C_Container.PutItemInBag, inv)
	end
	if PutItemInBag then
		return pcall(PutItemInBag, inv)
	end
	return false
end

function ns:PickupBankBag(bagID, inv)
	inv = ns.SafeNumber(inv) or self:BankBagInventoryID(bagID)
	if not inv then
		return
	end
	if PickupBagFromSlot then
		pcall(PickupBagFromSlot, inv)
	end
end

function ns:PurchaseBankSlot()
	if PurchaseSlot and GetNumBankSlots then
		local ok, err = pcall(PurchaseSlot)
		if not ok then
			self:Print("Could not buy a bank slot: " .. tostring(err))
			return
		end
		self:RequestRefresh()
		return
	end
	local bankType = self:CharacterBankType()
	if C_Bank and C_Bank.PurchaseBankTab and bankType ~= nil then
		local ok, err = pcall(C_Bank.PurchaseBankTab, bankType)
		if not ok then
			self:Print("Could not buy a bank slot: " .. tostring(err))
			return
		end
		self:RequestRefresh()
		return
	end
	if PurchaseSlot then
		local ok, err = pcall(PurchaseSlot)
		if not ok then
			self:Print("Could not buy a bank slot: " .. tostring(err))
			return
		end
		self:RequestRefresh()
	end
end

function ns:EquippedSlots()
	local slots = {}
	for i = 1, #EQUIP_SLOTS do
		local slot = _G["INVSLOT_" .. EQUIP_SLOTS[i]]
		if type(slot) == "number" then
			slots[#slots + 1] = slot
		end
	end
	if #slots == 0 then
		for i = 1, 19 do
			slots[i] = i
		end
	end
	return slots
end

function ns:StaticItemData(itemID)
	local cache = self.staticItems
	if not cache then
		cache = {}
		self.staticItems = cache
	end
	local row = cache[itemID]
	if row then
		return row
	end
	row = { gear = false }
	cache[itemID] = row
	if C_Item and C_Item.GetItemInfoInstant then
		local ok, _, _, _, equipLoc, icon, classID = pcall(C_Item.GetItemInfoInstant, itemID)
		if ok then
			row.icon = ns.SafeNumber(icon)
			classID = ns.SafeNumber(classID)
			local loc = ns.SafeString(equipLoc)
			local weapon = Enum and Enum.ItemClass and Enum.ItemClass.Weapon or 2
			local armor = Enum and Enum.ItemClass and Enum.ItemClass.Armor or 4
			if classID == weapon or classID == armor then
				row.gear = loc ~= "INVTYPE_BAG" and loc ~= "INVTYPE_QUIVER" and loc ~= "INVTYPE_AMMO" and loc ~= "INVTYPE_NON_EQUIP_IGNORE"
			end
		end
	end
	return row
end

local function ItemExists(location)
	if not location or not C_Item or not C_Item.DoesItemExist then
		return true
	end
	local exists = C_Item.DoesItemExist(location)
	if ns.IsSecret(exists) then
		return false
	end
	return exists and true or false
end

function ns:ReadGUID(bag, slot)
	if not (ItemLocation and ItemLocation.CreateFromBagAndSlot and C_Item and C_Item.GetItemGUID) then
		return nil
	end
	local ok, guid = pcall(function()
		local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
		if not location then
			return nil
		end
		if C_Item.DoesItemExist and not ItemExists(location) then
			return nil
		end
		return C_Item.GetItemGUID(location)
	end)
	if not ok then
		return nil
	end
	return ns.GUIDKey(guid)
end

function ns:EnsureGUID(item)
	if not item or item.guid then
		return item and item.guid
	end
	if item.where == "equipped" then
		if ItemLocation and ItemLocation.CreateFromEquipmentSlot and C_Item and C_Item.GetItemGUID then
			local ok, guid = pcall(function()
				local location = ItemLocation:CreateFromEquipmentSlot(item.slot)
				if not location or not ItemExists(location) then
					return nil
				end
				return C_Item.GetItemGUID(location)
			end)
			if ok then
				item.guid = ns.GUIDKey(guid)
			end
		end
	elseif item.bag ~= nil then
		item.guid = self:ReadGUID(item.bag, item.slot)
	end
	return item.guid
end

function ns:ReadContainerItem(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if type(info) ~= "table" or ns.IsSecretTable(info) then
		return nil
	end
	local itemID = ns.SafeNumber(info.itemID)
	if not itemID or itemID <= 0 then
		return nil
	end
	local name = ns.SafeString(info.itemName)
	local static = self:StaticItemData(itemID)
	local guid = nil
	if self.char and self.char.guidItemIDs and self.char.guidItemIDs[itemID] then
		guid = self:ReadGUID(bag, slot)
	end
	return {
		bag = bag,
		slot = slot,
		itemID = itemID,
		guid = guid,
		name = name ~= "" and name or ("Item " .. itemID),
		link = ns.SafeString(info.hyperlink),
		quality = ns.SafeNumber(info.quality) or 1,
		icon = ns.SafeNumber(info.iconFileID) or static.icon,
		stackCount = ns.SafeNumber(info.stackCount) or 1,
		isLocked = not ns.IsSecret(info.isLocked) and info.isLocked and true or false,
		equip = static.gear and true or false,
	}
end

function ns:ReadEquippedSlot(slot)
	if not (ItemLocation and ItemLocation.CreateFromEquipmentSlot and C_Item and C_Item.GetItemID) then
		return nil
	end
	local itemID
	local ok = pcall(function()
		local location = ItemLocation:CreateFromEquipmentSlot(slot)
		if not location or not ItemExists(location) then
			return
		end
		itemID = C_Item.GetItemID(location)
	end)
	if not ok then
		return nil
	end
	itemID = ns.SafeNumber(itemID)
	if not itemID or itemID <= 0 then
		return nil
	end
	local static = self:StaticItemData(itemID)
	local item = {
		where = "equipped",
		bag = nil,
		slot = slot,
		itemID = itemID,
		guid = nil,
		name = "Item " .. itemID,
		link = "",
		quality = 1,
		icon = static.icon,
		stackCount = 1,
		isLocked = false,
		equip = true,
	}
	if C_Item.GetItemInfo then
		local infoOK, name, link, quality, _, _, _, _, _, _, texture = pcall(C_Item.GetItemInfo, itemID)
		if infoOK then
			local safeName = ns.SafeString(name)
			if safeName ~= "" then
				item.name = safeName
			end
			item.link = ns.SafeString(link)
			item.quality = ns.SafeNumber(quality) or item.quality
			item.icon = ns.SafeNumber(texture) or item.icon
		end
	end
	return item
end

function ns:Scan(where)
	local items = {}
	if where == "equipped" then
		local slots = self:EquippedSlots()
		for i = 1, #slots do
			local item = self:ReadEquippedSlot(slots[i])
			if item then
				items[#items + 1] = item
			end
		end
		return items
	end
	local ids = where == "bank" and self:BankContainerIDs() or self:BagContainerIDs()
	for i = 1, #ids do
		local bag = ids[i]
		local ok, slotCount = pcall(C_Container.GetContainerNumSlots, bag)
		slotCount = ok and ns.SafeNumber(slotCount) or 0
		for slot = 1, slotCount do
			local item = self:ReadContainerItem(bag, slot)
			if item then
				item.where = where
				items[#items + 1] = item
			end
		end
	end
	return items
end

function ns:BeginItemDrag(item)
	self:EnsureGUID(item)
	self.pending = {
		where = item.where,
		bag = item.bag,
		slot = item.slot,
		itemID = item.itemID,
		guid = item.guid,
		equip = item.equip,
	}
	if item.where == "equipped" and PickupInventoryItem then
		PickupInventoryItem(item.slot)
	elseif item.bag ~= nil then
		C_Container.PickupContainerItem(item.bag, item.slot)
	end
end

function ns:PlaceOnItem(item)
	if item.where == "equipped" and PickupInventoryItem then
		PickupInventoryItem(item.slot)
	elseif item.bag ~= nil then
		C_Container.PickupContainerItem(item.bag, item.slot)
	end
	self.pending = nil
end

function ns:ReturnPending()
	local pending = self.pending
	self.pending = nil
	if not pending or GetCursorInfo() ~= "item" then
		return
	end
	if pending.where == "equipped" and PickupInventoryItem then
		PickupInventoryItem(pending.slot)
	elseif pending.bag ~= nil then
		C_Container.PickupContainerItem(pending.bag, pending.slot)
	end
end

function ns:AssignCursorToBag(bagID)
	if bagID ~= "unsorted" and not self:GetBag(bagID) then
		return
	end
	local pending = self.pending
	local kind, cursorID = GetCursorInfo()
	local itemID = pending and pending.itemID or nil
	if kind == "item" then
		local safeID = ns.SafeNumber(cursorID)
		if safeID then
			itemID = safeID
		end
	end
	itemID = ns.SafeNumber(itemID)
	if not itemID then
		return
	end
	local snapshot = {
		itemID = itemID,
		guid = pending and pending.guid or nil,
		equip = pending and pending.equip or false,
	}
	self:ReturnPending()
	self:FileItem(snapshot, bagID, false)
end

function ns:ImportEquipmentSets()
	if not C_EquipmentSet or not C_EquipmentSet.GetEquipmentSetIDs then
		self:Print("Equipment sets are not available on this client.")
		return
	end
	local ok, ids = pcall(C_EquipmentSet.GetEquipmentSetIDs)
	if not ok or type(ids) ~= "table" or #ids == 0 then
		self:Print("You have no equipment sets.")
		return
	end
	local count = 0
	for i = 1, #ids do
		local setID = ns.SafeNumber(ids[i])
		if setID then
			local infoOK, name, icon = pcall(C_EquipmentSet.GetEquipmentSetInfo, setID)
			name = infoOK and ns.SafeString(name) or ""
			if name ~= "" then
				local bag = self:FindBagBySet(setID)
				if not bag then
					bag = self:CreateBag(name, { setID = setID, icon = icon }, true)
				else
					bag.name = name
					bag.icon = ns.SafeNumber(icon) or bag.icon
				end
				if bag then
					count = count + 1
					local itemsOK, itemIDs = pcall(C_EquipmentSet.GetItemIDs, setID)
					if itemsOK and type(itemIDs) == "table" and not ns.IsSecretTable(itemIDs) then
						for _, itemID in pairs(itemIDs) do
							itemID = ns.SafeNumber(itemID)
							if itemID and itemID > 0 then
								self:SetItemRule(itemID, bag.id)
							end
						end
					end
				end
			end
		end
	end
	self.char.view = "all"
	self:RequestRefresh()
	self:Print("Imported " .. count .. (count == 1 and " equipment set." or " equipment sets."))
end

function ns:CreateBagFromEquipped(name)
	local bag = self:CreateBag(name, nil, true)
	if not bag then
		return
	end
	local slots = self:EquippedSlots()
	local filed = 0
	for i = 1, #slots do
		local item = self:ReadEquippedSlot(slots[i])
		if item then
			if item.guid then
				self:SetGUIDRule(item.guid, bag.id)
			else
				self:SetItemRule(item.itemID, bag.id)
			end
			filed = filed + 1
		end
	end
	self.char.view = bag.id
	self:RequestRefresh()
	self:Print("Filed " .. filed .. (filed == 1 and " equipped item" or " equipped items") .. " into " .. bag.name .. ".")
end

function ns:RunTransfer(list, label)
	if not self.bankOpen then
		self:Print("Open the bank first.")
		return
	end
	if #list == 0 then
		self:Print("Nothing in that bag to move.")
		return
	end
	self.transferToken = (self.transferToken or 0) + 1
	local token = self.transferToken
	self:Print(label)
	if not C_Timer or not C_Timer.After then
		for i = 1, #list do
			pcall(C_Container.UseContainerItem, list[i].bag, list[i].slot)
		end
		self:RequestRefresh()
		return
	end
	local index = 0
	local function Step()
		if token ~= ns.transferToken or not ns.bankOpen then
			return
		end
		index = index + 1
		local entry = list[index]
		if not entry then
			ns:RequestRefresh()
			return
		end
		pcall(C_Container.UseContainerItem, entry.bag, entry.slot)
		C_Timer.After(0.12, Step)
	end
	Step()
end

function ns:CollectForTransfer(where, bagID)
	local items = self:Scan(where)
	local list = {}
	for i = 1, #items do
		local item = items[i]
		if item.bag ~= nil and not item.isLocked and self:BagForItem(item) == bagID then
			list[#list + 1] = { bag = item.bag, slot = item.slot }
		end
	end
	return list
end

function ns:WithdrawBag(bagID)
	local bag = self:GetBag(bagID)
	if not bag or bag.system then
		return
	end
	local list = self:CollectForTransfer("bank", bagID)
	self:RunTransfer(list, "Withdrawing " .. #list .. " from " .. bag.name .. ".")
end
