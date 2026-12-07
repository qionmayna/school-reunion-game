--[[
  TagConfig  (ModuleScript in ReplicatedStorage > HallwayTag)
  ---------------------------------------------------------------
  All the numbers for the Hall Monitor tag game in one place.
  Change a number here to tune the game; no other script needs editing.
]]

local Config = {}

Config.MIN_PLAYERS = 2          -- players needed on the waiting area to start a round
Config.COUNTDOWN = 10           -- seconds of countdown before a round
Config.ROUND_TIME = 180         -- seconds in a round (3:00)
Config.HEAD_START = 3           -- seconds the Hall Monitor must wait before chasing
Config.INTERMISSION = 8         -- seconds between rounds

Config.TAG_DISTANCE = 4.5       -- how close (studs) the Monitor must get to tag someone
Config.SAFE_TIME = 3            -- seconds a freed student can't be tagged again

Config.RUNNER_SPEED = 16        -- normal Roblox walking speed
Config.MONITOR_SPEED = 18
Config.MONITOR_RUSH_SPEED = 20  -- after the school bell rings
Config.RUSH_AT = 60             -- seconds left when the bell rings

Config.POINTS_TAG = 1           -- Monitor catches a student
Config.POINTS_RESCUE = 2        -- student high-fives a caught friend free
Config.POINTS_ESCAPE = 3        -- student still free when time runs out
Config.POINTS_MONITOR_WIN = 3   -- Monitor catches everyone

-- Testing alone in Studio: this many practice bots join so a round can start.
-- Bots never appear in the real game.
Config.STUDIO_TEST_BOTS = 2

return Config
