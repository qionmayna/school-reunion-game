--[[
  QuietConfig  (ModuleScript in ReplicatedStorage > QuietPlease)
  ---------------------------------------------------------------
  Settings for "Quiet Please!", the library sneaking game.
  Both the server and every player's screen read this list.
  It is safe to change the numbers and words here.

  HOW IT PLAYS (like Red Light, Green Light):
  - Stand on the QUIET PLEASE mat in the library to join.
  - The Librarian walks around READING. That's your chance: sneak to the
    shelves and grab a glowing book.
  - She says "Hmm...?" and then turns around to LOOK. FREEZE!
    If she sees you moving, she sends you back to the door and you drop your book.
  - Running close behind her is noisy: she hears it and turns early.
    Hold C (or tap the Tiptoe button) to tiptoe quietly.
  - Bring books to the BOOK RETURN cart by the door. 1 point each,
    golden books are worth more. Most points when time runs out wins.
]]

local Config = {}

Config.ROUND_TIME = 120          -- seconds in one round
Config.LOBBY_COUNTDOWN = 5       -- seconds of countdown after someone steps on the mat
Config.BREAK_TIME = 8            -- seconds between rounds

Config.BOOKS_AT_ONCE = 6         -- glowing books on the shelves at the same time
Config.GOLDEN_CHANCE = 0.15      -- chance a new book is golden
Config.GOLDEN_POINTS = 3         -- points for a golden book (normal = 1)
Config.RETURN_RADIUS = 6         -- how close to the cart you must be to return a book
Config.WIN_MIN_BOOKS = 5         -- you need at least this many points to "win" a round

-- The Librarian
Config.LIBRARIAN_NAME = "Mrs. Dela Cruz"
Config.LIBRARIAN_SPEED = 6
Config.READ_TIME = { 3, 6 }      -- she reads (players can move) for 3 to 6 seconds
Config.WARN_TIME = 0.9           -- "Hmm...?" warning before she turns
Config.LOOK_TIME = { 2.5, 4 }    -- she looks around for 2.5 to 4 seconds
Config.TURN_TIME = 0.45          -- how long turning around takes
Config.GRACE = 0.3               -- a tiny moment to stop after she has turned
Config.VIEW_ANGLE = 150          -- how wide she can see (degrees)
Config.VIEW_RANGE = 60           -- how far she can see (studs)
Config.MOVE_LIMIT = 3            -- moving faster than this while she looks = caught
Config.HEAR_RANGE = 11           -- running this close behind her makes noise
Config.NOISE_SPEED = 11          -- "running" speed that makes noise (tiptoe is slower)

-- Players
Config.NORMAL_SPEED = 16
Config.TIPTOE_SPEED = 7

-- Sounds (Roblox licensed sound effects from the Creator Store:
-- ProSoundEffects and APM Music, free to use in any Roblox experience)
Config.SOUNDS = {
	PageTurn = 9118835414,   -- she turns a page while reading
	Hmm = 1840076509,        -- sneaky "Hmm...?" sting before she turns
	Caught = 9117261163,     -- short whistle when she catches someone
	Returned = 9040476898,   -- happy jingle when you return a book
}

-- Words on screen
Config.TEXT = {
	Read = "She's reading... SNEAK!",
	Warn = "Hmm...?  Get ready to FREEZE!",
	Look = "FREEZE! She's looking!",
	Caught = "Shhh! The Librarian saw you moving. Back to the door!",
	Heard = "Shhh! She heard you running. Tiptoe (hold C) near her!",
	JoinHint = "Stand on the QUIET PLEASE mat by the library door to play!",
}

return Config
