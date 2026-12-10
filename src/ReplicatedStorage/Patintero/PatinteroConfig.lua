--[[
  PatinteroConfig  (ModuleScript in ReplicatedStorage > Patintero)
  ---------------------------------------------------------------
  All the numbers for "Patintero Dash" on the covered court.
  Change a number here to tune the game; no other script needs editing.
]]

local Config = {}

-- joining
Config.MIN_PLAYERS = 1          -- players needed on the PATINTERO pad to start (bots fill the rest)
Config.MAX_PLAYERS = 10         -- most players in one match (5 vs 5)
Config.COUNTDOWN = 5            -- "5, 4, 3, 2, 1" before a match
Config.INTERMISSION = 8         -- seconds between matches

-- a match is two halves: each team runs once and guards once
Config.HALF_TIME = 75           -- seconds per half
Config.READY_TIME = 3           -- "3, 2, 1, GO!" at the start of each half (everyone frozen)
Config.TAG_DISTANCE = 3.5       -- how close a guard must get to tag a runner
Config.LINE_TOLERANCE = 2.5     -- a guard must be this close to their line for a tag to count

-- speeds
Config.RUNNER_SPEED = 16
Config.GUARD_SPEED = 15

-- points (shown as "Dash Points" in the player list)
Config.POINTS_TRIP = 3          -- runner gets to the far end and back home
Config.POINTS_TAG = 2           -- guard tags a runner
Config.POINTS_WIN = 2           -- every player on the winning team

-- The field, painted on the court. Runners start at HOME (east, +X side),
-- run past every line to the FAR end and come back. Guards stay on their line.
Config.FIELD = {
	HOME_X = 27,                -- the HOME line (runners are safe behind it)
	FAR_X = -27,                -- the FAR line (runners are safe past it)
	CENTER_Z = -120,            -- middle of the field
	HALF_WIDTH = 12,            -- the side lines are 12 studs each side of the middle
	FLOOR_Y = 0.45,             -- top of the court floor
}

-- Guard lines, in the order they are handed out. With 3 guards, lines 1-3 are used.
-- Axis "X": the line runs across the field and the guard moves sideways along it.
-- Axis "Z": the long middle line; this guard (the "patotot") runs up and down it
-- between Min and Max, so the space next to HOME and the FAR END stays safe.
Config.LINES = {
	{ Name = "Line2", Axis = "X", Value = 5.4 },
	{ Name = "Line3", Axis = "X", Value = -5.4 },
	{ Name = "Center", Axis = "Z", Value = -120, Min = -16.2, Max = 16.2 },
	{ Name = "Line1", Axis = "X", Value = 16.2 },
	{ Name = "Line4", Axis = "X", Value = -16.2 },
}

-- Bot batchmates fill the teams up to this many players, so you can play
-- alone or with 1 or 2 friends. With this many real players, no bots join.
-- Set to 0 to turn bots off (then MIN_PLAYERS real players are needed).
Config.BOT_FILL_TO = 6
Config.BOT_NAMES = { "Jun", "Aira", "Paolo", "Bea", "Migs", "Trish", "Carlo", "Joy", "Enzo", "Ria" }
-- When real players are on the pad, wait this long for more to join before starting
Config.SOLO_WAIT = 10

return Config
