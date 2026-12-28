--!nonstrict
--[[
	Animation for bodies that are not people. These clips only set the bones they mention
	(`Raw`); legs are channels named after B.leg and hold {pitch, yaw, roll, x, y, z} with z
	forward. Movement comes from Gaits, so there are no walk cycles here.
]]

return function(define)
	local function clip(id: string, options: any, keys: { any })
		options.Raw = true
		local converted = {}
		for index, key in keys do
			converted[index] = { key[1], { Bones = key[2] }, key[3] }
		end
		define(id, options, converted)
	end
	local ZERO = { 0, 0, 0 }

	----------------------------------------------------------------------------
	-- FOUR LEGS (wolves, void beasts)
	----------------------------------------------------------------------------
	clip("QIdle", { T = 4, Loop = true, Fade = 0.25 }, {
		{ 0, { Body = ZERO, Neck = { -6, 0, 0 }, Jaw = { -4, 0, 0 } } },
		{ 2, { Body = { 0, 0, 0, 0, -0.08, 0 }, Neck = { -10, 6, 0 }, Jaw = { -8, 0, 0 } } },
		{ 4, { Body = ZERO, Neck = { -6, 0, 0 }, Jaw = { -4, 0, 0 } } },
	})
	local STAND = { Body = ZERO, Chest = ZERO, Hips = ZERO, Neck = { -6, 0, 0 }, Head = ZERO, Jaw = { -4, 0, 0 }, FR = ZERO, FL = ZERO, BR = ZERO, BL = ZERO }
	clip("QBite", { T = 1.07, Impact = 0.42, Fade = 0.08 }, {
		{ 0.2, { Body = { -4, 0, 0, 0, -0.3, -0.5 }, Chest = { -6, 0, 0 }, Neck = { 34, 0, 0 }, Head = { -30, 0, 0 }, Jaw = { -34, 0, 0 }, FR = { 0, 0, 0, 0, 0, -0.1 }, FL = { 0, 0, 0, 0, 0, 0.2 } }, "out" },
		{ 0.34, { Body = { -4, 0, 0, 0, -0.34, -0.6 }, Jaw = { -44, 0, 0 } } },
		{ 0.42, { Body = { 6, 0, 0, 0, 0, 0.85 }, Chest = { 4, 0, 0 }, Neck = { -34, 0, 8 }, Head = { 26, 0, 10 }, Jaw = { 2, 0, 0 }, FR = { 0, 0, 0, 0, 0, 0.7 }, FL = { 0, 0, 0, 0, 0, 0.45 } }, "in" },
		{ 0.6, { Neck = { -30, 22, 8 }, Head = { 20, 0, -16 } }, "out" },
		{ 0.75, { Neck = { -30, -16, -8 }, Head = { 20, 0, 14 } } },
		{ 1.07, STAND },
	})
	clip("QPounce", { T = 1.5, Impact = 0.62, Fade = 0.06 }, {
		{ 0.17, { Body = { 10, 0, 0, 0, -0.75, -0.6 }, Neck = { 12, 0, 0 }, Head = { -10, 0, 0 }, Jaw = { -16, 0, 0 }, FR = { 0, 0, 0, 0, 0, 0.3 }, FL = { 0, 0, 0, 0, 0, 0.3 }, BR = { 0, 0, 0, 0, 0, 0.3 }, BL = { 0, 0, 0, 0, 0, 0.3 } }, "out" },
		{ 0.34, { Body = { 20, 0, 0, 0, 0.6, 0.4 }, Chest = { 6, 0, 0 }, Hips = { -12, 0, 0 }, Neck = { -6, 0, 0 }, Jaw = { -40, 0, 0 }, FR = { 0, 0, 0, 0.05, 1.7, 1.4 }, FL = { 0, 0, 0, -0.05, 1.5, 1.6 }, BR = { 0, 0, 0, 0, 0.9, -1.2 }, BL = { 0, 0, 0, 0, 0.8, -1.4 } }, "out" },
		{ 0.5, { Body = { -8, 0, 0, 0, 0.5, 0.4 } } },
		{ 0.62, { Body = { -14, 0, 0, 0, -0.65, 0.4 }, Chest = { -6, 0, 0 }, Hips = { 4, 0, 0 }, Neck = { -20, 0, 0 }, Head = { 20, 0, 0 }, Jaw = { 0, 0, 0 }, FR = { 0, 0, 0, 0.2, 0, 0.7 }, FL = { 0, 0, 0, -0.2, 0, 0.6 }, BR = { 0, 0, 0, 0.1, 0.1, 0.3 }, BL = { 0, 0, 0, -0.1, 0, 0.2 } }, "in" },
		{ 0.95, {} },
		{ 1.5, STAND },
	})
	clip("QMaul", { T = 1.48, Impact = 0.68, Fade = 0.1 }, {
		{ 0.34, { Body = { 26, -10, 0, 0, 0.7, -0.5 }, Chest = { 10, -8, 0 }, Neck = { -10, 0, 0 }, Head = { -14, 0, 0 }, Jaw = { -30, 0, 0 }, FR = { 0, 0, 0, 0.4, 3.1, 0.9 }, FL = { 0, 0, 0, -0.1, 1.5, 0.5 }, BR = { 0, 0, 0, 0.1, 0, 0.3 }, BL = { 0, 0, 0, -0.1, 0, 0.1 } }, "out" },
		{ 0.58, { Body = { 30, -12, 0, 0, 0.8, -0.55 }, Jaw = { -40, 0, 0 } } },
		{ 0.68, { Body = { -10, 10, 0, 0, -0.45, 0.7 }, Chest = { -6, 10, 0 }, Neck = { -20, 0, 0 }, Head = { 16, 0, 0 }, FR = { 0, 0, 0, -0.9, 0.1, 1.5 }, FL = { 0, 0, 0, -0.2, 0, 0.8 } }, "in" },
		{ 0.95, {} },
		{ 1.48, STAND },
	})
	clip("QHowl", { T = 2, Impact = 1, Fade = 0.14 }, {
		{ 0.45, { Body = { -10, 0, 0, 0, -0.4, 0 }, Neck = { -34, 0, 0 }, Head = { -20, 0, 0 }, Jaw = { 0, 0, 0 }, FR = { 0, 0, 0, 0.2, 0, 0.3 }, FL = { 0, 0, 0, -0.2, 0, 0.3 } }, "out" },
		{ 0.85, {} },
		{ 1, { Body = { 14, 0, 0, 0, 0.15, -0.2 }, Neck = { 44, 0, 0 }, Head = { 26, 0, 0 }, Jaw = { -46, 0, 0 } }, "in" },
		{ 1.5, { Neck = { 48, 0, 0 } } },
		{ 2, STAND },
	})
	clip("QHit", { T = 0.34, Impact = 0, Fade = 0.02 }, {
		{ 0.05, { Body = { 6, 10, 8, 0, -0.1, -0.4 }, Neck = { 18, 24, 0 }, Head = { 10, 0, 12 }, Jaw = { -24, 0, 0 } }, "snap" },
		{ 0.34, { Body = ZERO, Neck = { -6, 0, 0 }, Head = ZERO, Jaw = { -4, 0, 0 } } },
	})
	clip("QStagger", { T = 1.5, Impact = 0, Fade = 0.04 }, {
		{ 0.14, { Body = { 10, 14, 16, 0.3, -0.2, -0.6 }, Neck = { 24, 30, 0 }, Head = { 14, 0, 16 }, Jaw = { -34, 0, 0 }, FR = { 0, 0, 0, 0.5, 0, 0 }, BR = { 0, 0, 0, 0.5, 0, -0.2 } }, "out" },
		{ 0.5, { Body = { -10, 4, 6, 0.2, -0.95, -0.5 }, Neck = { -40, 6, 0 }, Head = { -10, 0, 0 }, Jaw = { -10, 0, 0 }, FL = { 0, 0, 0, -0.4, 0, 0.3 } } },
		{ 1.1, {} },
		{ 1.5, STAND },
	})
	clip("QDeath", { T = 1.3, Impact = 0, Fade = 0.03 }, {
		{ 0.14, { Body = { 10, 10, 14, 0, 0.1, -0.5 }, Neck = { 30, 20, 0 }, Head = { 20, 0, 14 }, Jaw = { -40, 0, 0 } }, "out" },
		{ 0.6, { Body = { 0, 10, 78, 0.5, -1.55, -0.5 }, Neck = { 6, 10, 0 }, Head = { 0, 0, 0 }, FR = { 0, 0, 0, 1.4, 0.5, 0.3 }, FL = { 0, 0, 0, 2.3, 1, 0.5 }, BR = { 0, 0, 0, 1.4, 0.5, 0 }, BL = { 0, 0, 0, 2.3, 1, -0.2 } }, "in" },
		{ 0.75, { Body = { 0, 10, 74, 0.5, -1.45, -0.5 } }, "out" },
		{ 1.3, { Body = { 0, 10, 80, 0.5, -1.6, -0.5 }, Jaw = { -14, 0, 0 } } },
	})

	----------------------------------------------------------------------------
	-- THORNLINGS
	----------------------------------------------------------------------------
	clip("TIdle", { T = 1.8, Loop = true, Fade = 0.2 }, {
		{ 0, { Head = { 0, 0, 5 }, ArmR = { 0, 0, 0 }, ArmL = { 0, 0, 0 }, Bloom = { 0, 0, 0 } } },
		{ 0.9, { Head = { -4, 8, -5 }, ArmR = { 14, 0, 14 }, ArmL = { 14, 0, -14 }, Bloom = { 6, 40, 0 } } },
		{ 1.8, { Head = { 0, 0, 5 }, ArmR = { 0, 0, 0 }, ArmL = { 0, 0, 0 }, Bloom = { 0, 0, 0 } } },
	})
	local SPROUT = { Body = ZERO, Head = ZERO, ArmR = ZERO, ArmL = ZERO, Bloom = ZERO }
	clip("TJab", { T = 1, Impact = 0.4, Fade = 0.06 }, {
		{ 0.22, { Body = { 14, -30, 0, 0, -0.15, -0.3 }, Head = { -6, 20, 0 }, ArmR = { -50, 0, 30 }, ArmL = { 40, 0, 0 } }, "out" },
		{ 0.32, {} },
		{ 0.4, { Body = { -24, 26, 0, 0, 0.05, 0.6 }, Head = { 16, -16, 0 }, ArmR = { 110, 0, -40 }, ArmL = { -30, 0, 0 } }, "in" },
		{ 0.6, {} },
		{ 1, SPROUT },
	})
	clip("TBurst", { T = 1.8, Impact = 0.9, Fade = 0.08 }, {
		{ 0.4, { Body = { 0, 0, 0, 0, -0.45, 0 }, Head = { -16, 0, 0 }, ArmR = { 60, 0, -40 }, ArmL = { 60, 0, 40 }, Bloom = { 0, 60, 0, 0, -0.25, 0 } } },
		{ 0.8, { Body = { 0, 20, 0, 0, -0.55, 0 }, Bloom = { 0, 160, 0, 0, -0.3, 0 } } },
		{ 0.9, { Body = { 0, 0, 0, 0, 0.6, 0 }, Head = { 14, 0, 0 }, ArmR = { 0, 0, 80 }, ArmL = { 0, 0, -80 }, Bloom = { 0, 260, 0, 0, 0.1, 0 } }, "in" },
		{ 1.15, { Body = ZERO } },
		{ 1.8, { Body = ZERO, Head = ZERO, ArmR = ZERO, ArmL = ZERO, Bloom = { 0, 360, 0 } } },
	})
	clip("THit", { T = 0.32, Impact = 0, Fade = 0.02 }, { { 0.05, { Body = { 24, 20, 0, 0, 0.1, -0.4 }, Head = { 20, 0, 12 }, ArmR = { 60, 0, 40 }, ArmL = { 60, 0, -40 } }, "snap" }, { 0.32, SPROUT } })
	clip("TDeath", { T = 1, Impact = 0, Fade = 0.03 }, {
		{ 0.15, { Body = { 40, 40, 0, 0, 0.6, -0.6 }, Head = { 30, 0, 20 }, ArmR = { 90, 0, 40 }, ArmL = { 90, 0, -40 } }, "out" },
		{ 0.5, { Body = { 100, 90, 0, 0, -0.75, -1.2 } }, "in" },
		{ 1, { Head = { -10, 0, 30 } } },
	})

	----------------------------------------------------------------------------
	-- CRAWLERS
	----------------------------------------------------------------------------
	local SKITTER = { Body = ZERO, Head = ZERO, Jaw = ZERO, Tail1 = ZERO, R1 = ZERO, L1 = ZERO, R2 = ZERO, L2 = ZERO, R3 = ZERO, L3 = ZERO }
	clip("CIdle", { T = 2.6, Loop = true, Fade = 0.2 }, {
		{ 0, { Jaw = { 0, 0, 0 }, Tail1 = ZERO } },
		{ 1.3, { Jaw = { -14, 0, 0 }, Tail1 = { 5, 0, 0 } } },
		{ 2.6, { Jaw = { 0, 0, 0 }, Tail1 = ZERO } },
	})
	clip("CStab", { T = 1.2, Impact = 0.5, Fade = 0.08 }, {
		{ 0.26, { Body = { 18, 0, 0, 0, 0.35, -0.5 }, Head = { -10, 0, 0 }, Jaw = { -30, 0, 0 }, R1 = { 0, 0, 0, -0.5, 2.6, 0.3 }, L1 = { 0, 0, 0, 0.5, 2.4, 0.4 } }, "out" },
		{ 0.42, {} },
		{ 0.5, { Body = { -12, 0, 0, 0, -0.3, 0.7 }, Head = { 10, 0, 0 }, Jaw = { 0, 0, 0 }, R1 = { 0, 0, 0, -1.5, 0, 2.2 }, L1 = { 0, 0, 0, 1.5, 0, 2.2 } }, "in" },
		{ 0.75, {} },
		{ 1.2, SKITTER },
	})
	clip("CBurst", { T = 1.85, Impact = 0.85, Fade = 0.1 }, {
		{ 0.4, { Body = { 16, 0, 0, 0, -0.7, 0 }, Tail1 = { -34, 0, 0 }, Head = { -10, 0, 0 } }, "out" },
		{ 0.74, { Body = { 18, 0, 0, 0, -0.8, 0 }, Tail1 = { -42, 0, 0 } } },
		{ 0.85, { Body = { -20, 0, 0, 0, 0.5, 0 }, Tail1 = { 40, 0, 0 } }, "in" },
		{ 1.2, {} },
		{ 1.85, SKITTER },
	})
	clip("CHit", { T = 0.34, Impact = 0, Fade = 0.02 }, { { 0.05, { Body = { 8, 12, 6, 0, -0.35, -0.3 }, Head = { 14, 12, 0 }, Jaw = { -26, 0, 0 } }, "snap" }, { 0.34, { Body = ZERO, Head = ZERO, Jaw = ZERO } } })
	clip("CStagger", { T = 1.4, Impact = 0, Fade = 0.04 }, {
		{ 0.15, { Body = { 14, 10, 20, 0, 0, -0.5 }, Head = { 20, 0, 0 }, Jaw = { -36, 0, 0 } }, "out" },
		{ 0.45, { Body = { -4, 0, 0, 0, -1.2, -0.3 }, Head = { -20, 0, 0 } }, "in" },
		{ 1.05, {} },
		{ 1.4, SKITTER },
	})
	-- Flips over, legs curling in
	clip("CDeath", { T = 1.3, Impact = 0, Fade = 0.03 }, {
		{ 0.25, { Body = { 0, 0, 60, 0, 1.2, -0.4 } }, "out" },
		{ 0.6, { Body = { 0, 20, 176, 0, -0.7, -0.4 }, R1 = { 0, 0, 0, -2.6, 2.6, 0 }, L1 = { 0, 0, 0, 2.6, 2.6, 0 }, R2 = { 0, 0, 0, -2.6, 2.7, 0 }, L2 = { 0, 0, 0, 2.6, 2.7, 0 }, R3 = { 0, 0, 0, -2.6, 2.6, 0 }, L3 = { 0, 0, 0, 2.6, 2.6, 0 } }, "in" },
		{ 1.3, { R1 = { 0, 0, 0, -2.2, 2, 0.3 }, L1 = { 0, 0, 0, 2.2, 2, 0.3 }, R2 = { 0, 0, 0, -2.2, 2, 0 }, L2 = { 0, 0, 0, 2.2, 2, 0 }, R3 = { 0, 0, 0, -2.2, 2, -0.3 }, L3 = { 0, 0, 0, 2.2, 2, -0.3 } } },
	})

	----------------------------------------------------------------------------
	-- CERNWYN
	----------------------------------------------------------------------------
	local NOBLE = { Body = ZERO, Chest = ZERO, Hips = ZERO, Neck = ZERO, Head = ZERO, Jaw = ZERO, FR = ZERO, FL = ZERO, BR = ZERO, BL = ZERO }
	clip("StIdle", { T = 5, Loop = true, Fade = 0.3 }, {
		{ 0, { Neck = ZERO, Head = ZERO } },
		{ 1.8, { Neck = { -4, 8, 0 }, Head = { -3, 4, 0 } } },
		{ 3.4, { Neck = { 2, -8, 0 }, Head = { 2, -4, 0 } } },
		{ 5, { Neck = ZERO, Head = ZERO } },
	})
	clip("StSweep", { T = 1.9, Impact = 0.8, Fade = 0.14 }, {
		{ 0.42, { Body = { 4, -12, 0, 0, -0.1, -0.5 }, Chest = { 0, -16, 0 }, Neck = { -34, -34, 10 }, Head = { -34, -10, 0 }, FR = { 0, 0, 0, 0.4, 0, 0 }, FL = { 0, 0, 0, -0.2, 0, 0.5 } }, "out" },
		{ 0.68, { Neck = { -38, -40, 12 }, Head = { -38, -12, 0 } } },
		{ 0.8, { Body = { -6, 6, 0, 0, -0.35, 0.8 }, Chest = { 0, 6, 0 }, Neck = { -62, 4, 0 }, Head = { -30, 0, 0 }, FR = { 0, 0, 0, 0.3, 0, 0.9 }, FL = { 0, 0, 0, -0.2, 0, 0.6 } }, "in" },
		{ 0.98, { Body = { -2, 14, 0, 0, -0.2, 0.8 }, Chest = { 0, 18, 0 }, Neck = { -36, 46, -10 }, Head = { -10, 14, 0 } }, "linear" },
		{ 1.25, {}, "out" },
		{ 1.9, NOBLE },
	})
	clip("StStomp", { T = 2, Impact = 0.95, Fade = 0.14 }, {
		{ 0.45, { Body = { 38, 0, 0, 0, 1, -0.4 }, Neck = { -16, 0, 0 }, Head = { -18, 0, 0 }, FR = { 0, 0, 0, 0.1, 3.9, 0.9 }, FL = { 0, 0, 0, -0.1, 3.5, 1.2 }, BR = { 0, 0, 0, 0.15, 0, 0.4 }, BL = { 0, 0, 0, -0.15, 0, 0.2 } }, "out" },
		{ 0.8, { Body = { 42, 0, 0, 0, 1.1, -0.45 }, FR = { 0, 0, 0, 0.1, 4.2, 1.1 }, FL = { 0, 0, 0, -0.1, 3.9, 1.4 } } },
		{ 0.95, { Body = { -10, 0, 0, 0, -0.55, 0.3 }, Neck = { -24, 0, 0 }, Head = { -10, 0, 0 }, FR = { 0, 0, 0, 0.35, 0, 0.6 }, FL = { 0, 0, 0, -0.35, 0, 0.6 } }, "in" },
		{ 1.3, {}, "out" },
		{ 2, NOBLE },
	})
	local LOWERED = { Body = { -8, 0, 0, 0, -0.5, -0.5 }, Neck = { -58, 0, 0 }, Head = { -36, 0, 0 } }
	local function bound(from: number, steps: number): { any }
		-- Gallop frames for the length of a charge
		local frames = {}
		for index = 0, steps do
			local even = index % 2 == 0
			table.insert(frames, {
				from + index * 0.15,
				{
					Body = { if even then 8 else -8, 0, 0, 0, if even then 0.35 else -0.1, 0.2 },
					Neck = { -56, 0, 0 },
					Head = { -34, 0, 0 },
					FR = { 0, 0, 0, 0, if even then 1.5 else 0, if even then 1.7 else -1 },
					FL = { 0, 0, 0, 0, if even then 1.2 else 0, if even then 1.9 else -0.7 },
					BR = { 0, 0, 0, 0, if even then 0 else 0.8, if even then -1.4 else 1.4 },
					BL = { 0, 0, 0, 0, if even then 0.2 else 0.6, if even then -1.6 else 1.2 },
				},
			})
		end
		return frames
	end
	local function paw(at: number): { any }
		-- Scrapes the ground: the tell before every charge
		return {
			{ at, { Body = LOWERED.Body, Neck = LOWERED.Neck, Head = LOWERED.Head, FR = { 0, 0, 0, 0, 0.7, 0.9 }, FL = { 0, 0, 0, 0, 0, 0.1 }, BR = ZERO, BL = ZERO }, "out" },
			{ at + 0.2, { FR = { 0, 0, 0, 0, 0, -0.5 } }, "in" },
		}
	end
	local function join(...): { any }
		local result = {}
		for _, list in { ... } do
			for _, key in list do
				table.insert(result, key)
			end
		end
		return result
	end
	clip("StCharge", { T = 2.3, Impact = 1, Fade = 0.14 }, join(
		paw(0.35),
		{ { 0.7, { FR = { 0, 0, 0, 0, 0.6, 0.8 } }, "out" }, { 0.92, { FR = { 0, 0, 0, 0, 0, -0.4 }, Body = { -10, 0, 0, 0, -0.6, -0.7 } }, "in" } },
		bound(1.05, 4),
		{ { 1.85, { Body = { 6, 0, 0, 0, -0.3, -0.2 }, Neck = { 10, 0, 0 }, Head = { 0, 0, 0 }, FR = { 0, 0, 0, 0.2, 0, 1 }, FL = { 0, 0, 0, -0.2, 0, 0.8 }, BR = ZERO, BL = ZERO }, "out" }, { 2.3, NOBLE } }
	))
	clip("StChargeThrice", { T = 4.7, Impact = 0.95, Hits = { 0.95, 2.25, 3.55 }, Fade = 0.14 }, join(
		paw(0.4),
		{ { 0.88, { Body = { -10, 0, 0, 0, -0.6, -0.7 } } } },
		bound(1, 3),
		{ { 1.6, { Body = { 6, 14, 0, 0, -0.3, -0.2 }, Neck = { 6, 20, 0 }, Head = ZERO, FR = { 0, 0, 0, 0.2, 0, 1 }, FL = { 0, 0, 0, -0.2, 0, 0.8 }, BR = ZERO, BL = ZERO }, "out" } },
		paw(1.8),
		{ { 2.18, { Body = { -10, 0, 0, 0, -0.6, -0.7 } } } },
		bound(2.3, 3),
		{ { 2.9, { Body = { 6, -14, 0, 0, -0.3, -0.2 }, Neck = { 6, -20, 0 }, Head = ZERO, FR = { 0, 0, 0, 0.2, 0, 1 }, FL = { 0, 0, 0, -0.2, 0, 0.8 }, BR = ZERO, BL = ZERO }, "out" } },
		paw(3.1),
		{ { 3.48, { Body = { -10, 0, 0, 0, -0.6, -0.7 } } } },
		bound(3.6, 3),
		{ { 4.25, { Body = { 6, 0, 0, 0, -0.3, -0.2 }, Neck = { 10, 0, 0 }, Head = ZERO, FR = { 0, 0, 0, 0.2, 0, 1 }, FL = { 0, 0, 0, -0.2, 0, 0.8 }, BR = ZERO, BL = ZERO }, "out" }, { 4.7, NOBLE } }
	))
	clip("StCast", { T = 3, Impact = 0.9, Fade = 0.2 }, {
		{ 0.45, { Body = { -8, 0, 0, 0, -0.35, 0 }, Neck = { -44, 0, 0 }, Head = { -30, 0, 0 }, FR = { 0, 0, 0, 0.2, 0, 0.4 }, FL = { 0, 0, 0, -0.2, 0, 0.5 } } },
		{ 0.78, {} },
		{ 0.9, { Body = { 10, 0, 0, 0, 0.1, -0.1 }, Neck = { 30, 0, 0 }, Head = { 26, 0, 0 }, Jaw = { -16, 0, 0 } }, "back" },
		{ 2.3, { Neck = { 33, 0, 0 } } },
		{ 3, NOBLE },
	})
	clip("StRear", { T = 3.8, Impact = 1.6, Fade = 0.2 }, {
		{ 0.6, { Body = { -10, 0, 0, 0, -0.5, 0 }, Neck = { -40, 0, 0 }, Head = { -20, 0, 0 } } },
		{ 1.1, { Body = { 46, 0, 0, 0, 1.3, -0.5 }, Neck = { 6, 0, 0 }, Head = { 0, 0, 0 }, Jaw = { -20, 0, 0 }, FR = { 0, 0, 0, 0.1, 4.6, 1.2 }, FL = { 0, 0, 0, -0.1, 4, 1.7 }, BR = { 0, 0, 0, 0.15, 0, 0.4 }, BL = { 0, 0, 0, -0.15, 0, 0.2 } }, "out" },
		{ 1.45, { FR = { 0, 0, 0, 0.1, 4, 1.7 }, FL = { 0, 0, 0, -0.1, 4.6, 1.2 } } },
		{ 1.6, { Body = { -12, 0, 0, 0, -0.6, 0.3 }, Neck = { 20, 0, 0 }, Head = { 24, 0, 0 }, Jaw = { -30, 0, 0 }, FR = { 0, 0, 0, 0.35, 0, 0.6 }, FL = { 0, 0, 0, -0.35, 0, 0.6 } }, "in" },
		{ 2.9, { Body = { -8, 0, 0, 0, -0.4, 0.2 } } },
		{ 3.8, NOBLE },
	})
	clip("StDeath", { T = 4.2, Impact = 0, Fade = 0.2 }, {
		{ 0.6, { Body = { 0, 0, 4, 0, -0.4, -0.3 }, Neck = { -20, 14, 0 }, Head = { -10, 0, 0 } } },
		{ 1.5, { Body = { -14, 0, 0, 0, -1.5, 0 }, Neck = { 10, 8, 0 }, FR = { 0, 0, 0, 0.2, 0.1, -1.4 }, FL = { 0, 0, 0, -0.2, 0.1, -1.2 } } },
		{ 2.4, { Body = { 0, 0, 10, 0, -2.25, 0 }, Neck = { 0, 20, 0 }, BR = { 0, 0, 0, 0.6, 0.1, 1.2 }, BL = { 0, 0, 0, 0.1, 0.1, 1 } }, "inout" },
		{ 4.2, { Neck = { -40, 40, 0 }, Head = { -14, 10, 0 } } },
	})

	----------------------------------------------------------------------------
	-- NHAL: a body at the rim and two hands that go where they please
	----------------------------------------------------------------------------
	local function fist(suffix: string, curl: number): any
		local bones = {}
		for finger = 1, 4 do
			bones["Finger" .. suffix .. finger] = { -curl, 0, 0 }
			bones["Tip" .. suffix .. finger] = { -curl * 1.2, 0, 0 }
		end
		bones["Thumb" .. suffix] = { -curl * 0.5, 0, 0 }
		return bones
	end
	local function with(...): any
		local result = {}
		for _, source in { ... } do
			for name, value in source do
				result[name] = value
			end
		end
		return result
	end
	local AT, AWAY = { 0, 0, 0, 1, 0, 0 }, { 0, 0, 0, 0, 0, 0 }
	local ABSENT = with(
		{ Core = ZERO, Chest = ZERO, Head = ZERO, Eye = ZERO, Corona = ZERO, HandR = { -8, 6, 0 }, HandL = { -8, -6, 0 }, HandRAim = AWAY, HandLAim = AWAY },
		fist("R", 14),
		fist("L", 14)
	)
	clip("NIdle", { T = 6, Loop = true, Fade = 0.4 }, {
		{ 0, with(ABSENT, { Corona = { 0, 0, 0 } }) },
		{ 3, with({ Chest = { -2, 3, 0, 0, 0.7, 0 }, Head = { 3, -5, 3, 0, 0.3, 0 }, HandR = { -4, 10, 4, 0.6, 1.4, 0 }, HandL = { -4, -10, -4, -0.6, 1, 0 }, Corona = { 0, 0, 7.5 } }, fist("R", 24), fist("L", 20)) },
		{ 6, with(ABSENT, { Corona = { 0, 0, 15 } }) },
	})
	local function slam(suffix: string, at: number, finish: number): { any }
		local hand, aim = "Hand" .. suffix, "Hand" .. suffix .. "Aim"
		local side = if suffix == "R" then 1 else -1
		return {
			{ at * 0.5, with({ [aim] = { 0, 0, 0, 0.8, 0, 0 }, [hand] = { 30, 0, 0, 0, 17, 0 }, Chest = { 4, side * -8, 0 }, Head = { 4, side * 4, 0 } }, fist(suffix, 4)), "inout" },
			{ at - 0.17, with({ [aim] = AT, [hand] = { 34, 0, 0, 0, 20, 0 } }, fist(suffix, -6)) },
			{ at, with({ [hand] = { 0, 0, 0, 0, 1.2, 0 }, Chest = { -12, side * 8, 0 }, Head = { -10, 0, 0 } }, fist(suffix, 4)), "in" },
			{ at + 0.45, {} },
			{ finish, with({ [hand] = { -8, side * 6, 0 }, [aim] = AWAY, Chest = ZERO, Head = ZERO }, fist(suffix, 14)) },
		}
	end
	clip("NSlamR", { T = 2.3, Impact = 1.15, Fade = 0.2 }, slam("R", 1.15, 2.3))
	clip("NSlamL", { T = 2.3, Impact = 1.15, Fade = 0.2 }, slam("L", 1.15, 2.3))
	clip("NClap", { T = 3.6, Impact = 1.1, Hits = { 1.1, 2.2 }, Fade = 0.2 }, {
		{ 0.5, with({ HandRAim = { 0, 0, 0, 0.8, 0, 0 }, HandR = { 30, 0, 0, 0, 17, 0 }, HandL = { 10, 0, 0, 0, 10, 0 }, HandLAim = AWAY, Chest = { 4, -8, 0 }, Head = { 4, 4, 0 } }, fist("R", 4), fist("L", 10)) },
		{ 0.93, with({ HandRAim = AT, HandR = { 34, 0, 0, 0, 20, 0 } }, fist("R", -6)) },
		{ 1.1, with({ HandR = { 0, 0, 0, 0, 1.2, 0 }, Chest = { -12, 8, 0 }, HandL = { 24, 0, 0, 0, 16, 0 }, HandLAim = { 0, 0, 0, 0.4, 0, 0 } }, fist("R", 4)), "in" },
		{ 1.6, with({ HandLAim = { 0, 0, 0, 0.9, 0, 0 }, HandL = { 34, 0, 0, 0, 21, 0 } }, fist("L", -6)) },
		{ 2.03, { HandLAim = AT, HandR = { -8, 6, 0 }, HandRAim = AWAY, Chest = { 4, 8, 0 } } },
		{ 2.2, with({ HandL = { 0, 0, 0, 0, 1.2, 0 }, Chest = { -14, -8, 0 }, Head = { -12, 0, 0 } }, fist("L", 4)), "in" },
		{ 2.7, {} },
		{ 3.6, ABSENT },
	})
	-- The hand sinks to the floor at one side and drags across
	clip("NSweep", { T = 3, Impact = 1.35, Fade = 0.2 }, {
		{ 0.55, with({ HandRAim = AT, HandR = { 0, 0, -70, 60, 12, 0 }, Chest = { 0, -16, 0 }, Head = { 0, 10, 0 } }, fist("R", 0)) },
		{ 1.12, { HandR = { 0, 0, -78, 64, 4, 0 } } },
		{ 1.35, { HandR = { 0, 0, -78, 0, 3.4, 0 }, Chest = { -8, 6, 0 } }, "in" },
		{ 1.62, { HandR = { 0, 0, -78, -64, 4, 0 }, Chest = { -8, 20, 0 }, Head = { 0, -8, 0 } }, "linear" },
		{ 2, { HandR = { 0, 0, -40, -60, 14, 0 } }, "out" },
		{ 3, ABSENT },
	})
	clip("NGaze", { T = 4.6, Impact = 1.3, Fade = 0.25 }, {
		{ 0.7, with({ Chest = { -8, 0, 0, 0, -1, 0 }, Head = { -16, 0, 0 }, HandR = { 40, 30, 0, -8, 11, -4 }, HandL = { 40, -30, 0, 8, 11, -4 }, Corona = { 0, 0, 20 } }, fist("R", 40), fist("L", 40)) },
		{ 1.15, {} },
		{ 1.3, with({ Chest = { -10, 0, 0, 0, 1, 0 }, Head = { -22, 0, 0, 0, 0, 2 }, HandR = { 30, 0, 0, 5, 12, 0 }, HandL = { 30, 0, 0, -5, 12, 0 }, Corona = { 0, 0, 60 } }, fist("R", -8), fist("L", -8)), "back" },
		{ 3.9, { Corona = { 0, 0, 150 } } },
		{ 4.6, with(ABSENT, { Corona = { 0, 0, 180 } }) },
	})
	clip("NCast", { T = 3.4, Impact = 1, Fade = 0.25 }, {
		{ 0.6, with({ Chest = { 2, 0, 0, 0, 1, 0 }, HandR = { -50, 0, 0, 3, 6, 2 }, HandL = { -50, 0, 0, -3, 6, 2 }, Head = { 8, 0, 0 } }, fist("R", 50), fist("L", 50)) },
		{ 0.88, {} },
		{ 1, with({ Chest = { 6, 0, 0, 0, 2, 0 }, HandR = { -70, 0, 0, 5, 14, 2 }, HandL = { -70, 0, 0, -5, 14, 2 }, Head = { 14, 0, 0 } }, fist("R", -10), fist("L", -10)), "back" },
		{ 2.7, {} },
		{ 3.4, ABSENT },
	})
	clip("NRoar", { T = 4.2, Impact = 1.8, Fade = 0.25 }, {
		{ 0.9, with({ Chest = { -18, 0, 0, 0, -3, -2 }, Head = { -26, 0, 0, 0, -1, 0 }, HandR = { 40, 50, 0, -9, 13, 6 }, HandL = { 40, -50, 0, 9, 13, 6 } }, fist("R", 40), fist("L", 40)) },
		{ 1.62, {} },
		{ 1.8, with({ Chest = { 14, 0, 0, 0, 3, 2 }, Head = { 26, 0, 0, 0, 1, 2 }, HandR = { -20, -20, 20, 8, 14, 0 }, HandL = { -20, 20, -20, -8, 14, 0 }, Corona = { 0, 0, 90 } }, fist("R", -14), fist("L", -14)), "in" },
		{ 3.2, { Corona = { 0, 0, 130 } } },
		{ 4.2, with(ABSENT, { Corona = { 0, 0, 180 } }) },
	})
	-- Both hands close around the sun
	clip("NTotality", { T = 6, Impact = 3.8, Fade = 0.3 }, {
		{ 1.2, with({ Chest = { 8, 0, 0, 0, 3, 0 }, Head = { 22, 0, 0 }, HandR = { -60, 40, 0, -4, 28, 4 }, HandL = { -60, -40, 0, 4, 28, 4 } }, fist("R", -10), fist("L", -10)) },
		{ 3.4, with({ HandR = { -60, 60, 0, -10, 30, 4 }, HandL = { -60, -60, 0, 10, 30, 4 }, Corona = { 0, 0, 200 } }, fist("R", 40), fist("L", 40)) },
		{ 3.8, with({ Chest = { -16, 0, 0, 0, -1, 0 }, Head = { -10, 0, 0 }, HandR = { 20, -20, 0, 9, 4, -4 }, HandL = { 20, 20, 0, -9, 4, -4 }, Corona = { 0, 0, 240 } }, fist("R", -12), fist("L", -12)), "in" },
		{ 5, {} },
		{ 6, with(ABSENT, { Corona = { 0, 0, 270 } }) },
	})
	clip("NHit", { T = 0.3, Impact = 0, Fade = 0.03 }, { { 0.05, { Head = { 6, 10, 6 }, Eye = { 0, 0, 0, 0, 0, -0.4 } }, "snap" }, { 0.3, { Head = ZERO, Eye = ZERO } } })
	-- The mask comes down to where blades can reach it
	clip("NStagger", { T = 4, Impact = 0, Fade = 0.2 }, {
		{ 0.4, with({ Chest = { 16, 0, 4, 0, 2, 2 }, Head = { 24, 0, 8 }, HandR = { -30, 0, 20, 5, 10, 0 }, HandL = { -30, 0, -20, -5, 10, 0 } }, fist("R", -14), fist("L", -14)), "out" },
		{ 1, with({ Chest = { -46, 0, 0, 0, -8, 6 }, Head = { 14, 0, 0, 0, 1, 3 }, HandR = { 0, 0, 0, 0, -6.6, 2 }, HandL = { 0, 0, 0, 0, -6.6, 2 } }, fist("R", 6), fist("L", 6)), "in" },
		{ 3.2, { Chest = { -44, 2, 0, 0, -8, 6 } } },
		{ 4, ABSENT },
	})
	clip("NDeath", { T = 6, Impact = 0, Fade = 0.3 }, {
		{ 1.2, with({ Chest = { 10, 0, 6, 0, 1, 0 }, Head = { 28, 0, 10 }, HandR = { -40, 0, 20, 6, 10, 0 }, HandL = { -40, 0, -20, -6, 8, 0 } }, fist("R", -10), fist("L", -10)) },
		{ 3, with({ Chest = { -20, 0, -6, 0, -6, -2 }, Head = { -30, 0, -8 }, HandR = { 0, 0, 0, 0, -7, 0 }, HandL = { 0, 0, 0, 0, -7, 0 } }, fist("R", 30), fist("L", 30)) },
		{ 6, { Core = { 0, 0, 0, 0, -26, 4 }, HandR = { 0, 0, 0, 0, -30, 0 }, HandL = { 0, 0, 0, 0, -34, 0 }, Corona = { 0, 0, 60, 0, -10, 0 } }, "in" },
	})
end
