--[[
  TagConfig  (ModuleScript in ReplicatedStorage > HallwayTag)
  ---------------------------------------------------------------
  All the numbers for the "Locker Hide & Seek" game in the hallway.
  Change a number here to tune the game; no other script needs editing.
]]

local Config = {}

-- joining
Config.MIN_PLAYERS = 5          -- players needed on the waiting area to start a round
Config.MAX_PLAYERS = 10         -- most players in one round (the rest wait for the next)
Config.COUNTDOWN = 5            -- "5, 4, 3, 2, 1" before a round
Config.INTERMISSION = 8         -- seconds between rounds

-- the round
Config.HIDE_TIME = 15           -- seconds students get to hide while the Guard covers their eyes
Config.ROUND_TIME = 120         -- seconds the Guard gets to search (2:00)
Config.TRIES_PER_STUDENT = 1    -- Guard's locker tries = students x this (7 students = 7 tries)
Config.OPEN_TIME = 1.5          -- seconds the Guard is stuck opening a locker (your chance to run!)
Config.TAG_DISTANCE = 4.5       -- how close the Guard must get to catch a student who is NOT in a locker
Config.RATTLE_EVERY = 12        -- every this many seconds a locker with someone inside shakes a little (a clue)

-- speeds
Config.STUDENT_SPEED = 16       -- normal Roblox walking speed
Config.GUARD_SPEED = 17

-- points (shown as "Tag Points" in the player list)
Config.POINTS_CATCH = 2         -- Guard finds or catches a student
Config.POINTS_GUARD_WIN = 3     -- Guard catches every student
Config.POINTS_ESCAPE = 3        -- student runs out through the EXIT
Config.POINTS_STAY_HIDDEN = 2   -- student is never found

-- locker sounds. 0 = not uploaded yet, so a Roblox built-in sound is used instead.
-- PLACEHOLDERS: after uploading our own sounds (project folder "sounds"), put their
-- asset ids here: locker_open.wav, locker_close.wav, locker_rattle.wav
Config.SOUND_OPEN = 0
Config.SOUND_CLOSE = 0
Config.SOUND_RATTLE = 0
Config.SOUND_VOLUME = 0.8

-- Testing alone in Studio: practice bots fill the round up to MIN_PLAYERS.
-- Bots never appear in the real game. Set to 0 to turn them off.
Config.STUDIO_TEST_BOTS = 4

return Config
