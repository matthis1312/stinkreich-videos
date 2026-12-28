--!strict
--[[
	Spring
	Closed-form damped harmonic spring. Frame-rate independent, works for numbers,
	Vector2 and Vector3. Used by the camera, UI and recoil-style feedback.
]]

local Spring = {}
Spring.__index = Spring

export type Spring = typeof(setmetatable(
	{} :: {
		Position: any,
		Velocity: any,
		Target: any,
		Frequency: number,
		Damping: number,
	},
	Spring
))

function Spring.new(initial: any, frequency: number?, damping: number?): Spring
	return setmetatable({
		Position = initial,
		Velocity = initial * 0,
		Target = initial,
		Frequency = frequency or 4,
		Damping = damping or 1,
	}, Spring)
end

function Spring.Step(self: Spring, dt: number): any
	local damping = self.Damping
	local omega = self.Frequency * 2 * math.pi
	local goal = self.Target
	local offset = self.Position - goal
	local velocity = self.Velocity
	local decay = math.exp(-damping * omega * dt)
	local position

	if damping == 1 then
		position = (offset * (1 + omega * dt) + velocity * dt) * decay + goal
		velocity = (velocity * (1 - omega * dt) - offset * (omega * omega * dt)) * decay
	elseif damping < 1 then
		local c = math.sqrt(1 - damping * damping)
		local i = math.cos(omega * c * dt)
		local j = math.sin(omega * c * dt)
		local z = if c > 1e-4 then j / c else dt * omega
		local y = if omega * c > 1e-4 then j / (omega * c) else dt
		position = (offset * (i + damping * z) + velocity * y) * decay + goal
		velocity = (velocity * (i - z * damping) - offset * (z * omega)) * decay
	else
		local c = math.sqrt(damping * damping - 1)
		local r1 = -omega * (damping - c)
		local r2 = -omega * (damping + c)
		local co2 = (velocity - offset * r1) / (2 * omega * c)
		local co1 = offset - co2
		local e1 = co1 * math.exp(r1 * dt)
		local e2 = co2 * math.exp(r2 * dt)
		position = e1 + e2 + goal
		velocity = e1 * r1 + e2 * r2
	end

	self.Position = position
	self.Velocity = velocity
	return position
end

function Spring.Impulse(self: Spring, amount: any)
	self.Velocity += amount
end

function Spring.Reset(self: Spring, value: any)
	self.Position = value
	self.Target = value
	self.Velocity = value * 0
end

return Spring
