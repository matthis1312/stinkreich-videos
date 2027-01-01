--!strict
--[[
	AudioAssets
	Asset ids of the original sound pack in /audio. 0 means "not uploaded yet": the game
	then uses sounds that ship with Roblox instead (see AudioConfig.Samples).

	tools/upload_audio.py fills this file after uploading the pack to your own account.
]]

return {} :: { [string]: number }
