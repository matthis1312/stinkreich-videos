--!strict
--[[
	Skeleton
	Bone layouts and the maths behind every animated body in the game: players (through
	their Motor6Ds), enemies, bosses and townsfolk (through plain anchored parts).

	A bone's world frame is  parentFrame * Rest * Pose.  The humanoid layout below matches
	the joints of a default R15 character, so one clip library drives both.

	Axes: -Z forward, +X right, +Y up. For limbs that hang down, +X swings them forward.
]]

export type Bone = { Name: string, Parent: string?, Rest: CFrame }
export type Pose = { [string]: CFrame }

local Skeleton = {}

local V3 = Vector3.new
local acos, clamp = math.acos, math.clamp

local function bone(name: string, parent: string?, x: number, y: number, z: number): Bone
	return { Name = name, Parent = parent, Rest = CFrame.new(x, y, z) }
end

-- Offsets in studs relative to the parent joint. The root sits 3 studs above the ground.
Skeleton.RootHeight = 3

Skeleton.Humanoid = {
	bone("Hips", nil, 0, -1, 0),
	bone("Torso", "Hips", 0, 0.4, 0),
	bone("Head", "Torso", 0, 1.6, 0),
	bone("UpperArmR", "Torso", 1, 1.363, 0),
	bone("LowerArmR", "UpperArmR", 0.5, -0.724, 0),
	bone("HandR", "LowerArmR", 0, -0.76, 0),
	bone("UpperArmL", "Torso", -1, 1.363, 0),
	bone("LowerArmL", "UpperArmL", -0.5, -0.724, 0),
	bone("HandL", "LowerArmL", 0, -0.76, 0),
	bone("UpperLegR", "Hips", 0.5, 0, 0),
	bone("LowerLegR", "UpperLegR", 0, -0.822, 0),
	bone("FootR", "LowerLegR", 0, -0.926, 0),
	bone("UpperLegL", "Hips", -0.5, 0, 0),
	bone("LowerLegL", "UpperLegL", 0, -0.822, 0),
	bone("FootL", "LowerLegL", 0, -0.926, 0),
} :: { Bone }

-- R15 joint for each bone: the part holding the joint, and the joint's name.
Skeleton.R15 = {
	Hips = { "LowerTorso", "Root" },
	Torso = { "UpperTorso", "Waist" },
	Head = { "Head", "Neck" },
	UpperArmR = { "RightUpperArm", "RightShoulder" },
	LowerArmR = { "RightLowerArm", "RightElbow" },
	HandR = { "RightHand", "RightWrist" },
	UpperArmL = { "LeftUpperArm", "LeftShoulder" },
	LowerArmL = { "LeftLowerArm", "LeftElbow" },
	HandL = { "LeftHand", "LeftWrist" },
	UpperLegR = { "RightUpperLeg", "RightHip" },
	LowerLegR = { "RightLowerLeg", "RightKnee" },
	FootR = { "RightFoot", "RightAnkle" },
	UpperLegL = { "LeftUpperLeg", "LeftHip" },
	LowerLegL = { "LeftLowerLeg", "LeftKnee" },
	FootL = { "LeftFoot", "LeftAnkle" },
}

function Skeleton.restOf(bones: { Bone }): { [string]: CFrame }
	local rest = {}
	for _, entry in bones do
		rest[entry.Name] = entry.Rest
	end
	return rest
end

-- Orthonormal frame whose Y axis is `axis` and whose Z axis leans toward `hint`.
local function basis(axis: Vector3, hint: Vector3): CFrame
	local y = axis.Unit
	local x = y:Cross(hint)
	if x.Magnitude < 1e-4 then
		x = y:Cross(if math.abs(y.X) < 0.9 then Vector3.xAxis else Vector3.zAxis)
	end
	x = x.Unit
	return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
end
Skeleton.basis = basis

--[[
	Two-bone solver. `upper` is the vector from the first joint to the hinge, `lower` from
	the hinge to the end, both at rest. `sign` is +1 for elbows (the hinge sits behind the
	limb and bends forward) and -1 for knees. Returns the rotation of the first joint and
	the hinge rotation; targets out of reach stretch the limb toward them.
]]
function Skeleton.solveLimb(upper: Vector3, lower: Vector3, target: Vector3, pole: Vector3, sign: number): (CFrame, CFrame)
	local a, b = upper.Magnitude, lower.Magnitude
	local distance = target.Magnitude
	if distance < 1e-3 then
		target = V3(0, -1, 0)
		distance = 1e-3
	end
	local product = 2 * upper.Y * lower.Y
	local cosine = if math.abs(product) < 1e-6 then 1 else (distance * distance - a * a - b * b) / product
	local hinge = acos(clamp(cosine, -0.92, 1))
	local bend = CFrame.Angles(hinge * sign, 0, 0)
	local tip = upper + bend * lower
	local from = basis(tip, V3(0, 0, sign))
	local to = basis(target, pole)
	return to * from:Inverse(), bend
end

-- World frame of every bone. `out` is reused between frames to avoid garbage.
function Skeleton.forward(bones: { Bone }, root: CFrame, pose: Pose, out: { [string]: CFrame }, scale: number?)
	for _, entry in bones do
		local parent = if entry.Parent then out[entry.Parent] else root
		local rest = entry.Rest
		if scale and scale ~= 1 then
			rest = rest.Rotation + rest.Position * scale
		end
		local local_ = pose[entry.Name]
		if local_ then
			if scale and scale ~= 1 then
				local_ = local_.Rotation + local_.Position * scale
			end
			out[entry.Name] = parent * rest * local_
		else
			out[entry.Name] = parent * rest
		end
	end
end

return Skeleton
