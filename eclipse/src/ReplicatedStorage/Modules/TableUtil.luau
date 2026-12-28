--!strict
-- Table helpers shared by data handling, loot and configuration code.

local TableUtil = {}

function TableUtil.deepCopy<T>(source: T): T
	if type(source) ~= "table" then
		return source
	end
	local copy = {}
	for key, value in source :: any do
		copy[key] = if type(value) == "table" then TableUtil.deepCopy(value) else value
	end
	return copy :: any
end

-- Fills in keys that exist in `template` but are missing (or the wrong type) in
-- `target`. Never deletes data, which makes it safe for loading older saves.
function TableUtil.reconcile(target: any, template: any): any
	for key, default in template do
		local current = target[key]
		if current == nil or (type(default) == "table" and type(current) ~= "table") then
			target[key] = TableUtil.deepCopy(default)
		elseif type(default) == "table" then
			TableUtil.reconcile(current, default)
		end
	end
	return target
end

function TableUtil.merge(...: any): any
	local result = {}
	for _, source in { ... } do
		for key, value in source do
			result[key] = value
		end
	end
	return result
end

function TableUtil.keys(source: any): { any }
	local result = {}
	for key in source do
		table.insert(result, key)
	end
	return result
end

function TableUtil.count(source: any): number
	local total = 0
	for _ in source do
		total += 1
	end
	return total
end

function TableUtil.map<A, B>(source: { A }, transform: (A, number) -> B): { B }
	local result = table.create(#source)
	for index, value in source do
		result[index] = transform(value, index)
	end
	return result
end

function TableUtil.filter<A>(source: { A }, predicate: (A, number) -> boolean): { A }
	local result = {}
	for index, value in source do
		if predicate(value, index) then
			table.insert(result, value)
		end
	end
	return result
end

function TableUtil.shuffle<A>(source: { A }, random: Random): { A }
	local copy = table.clone(source)
	for index = #copy, 2, -1 do
		local other = random:NextInteger(1, index)
		copy[index], copy[other] = copy[other], copy[index]
	end
	return copy
end

-- entries: { { Weight = number, ... } }
function TableUtil.weightedPick(entries: { any }, random: Random): any
	local total = 0
	for _, entry in entries do
		total += entry.Weight or 1
	end
	if total <= 0 then
		return nil
	end
	local roll = random:NextNumber() * total
	for _, entry in entries do
		roll -= entry.Weight or 1
		if roll <= 0 then
			return entry
		end
	end
	return entries[#entries]
end

return TableUtil
