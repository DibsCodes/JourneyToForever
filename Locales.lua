-- Every piece of text the addon shows. English is the only language so far, and the fallback for any
-- missing line: a translation only needs to set the lines it has.
local _, ns = ...

local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

-- Bar views
L.VIEW_LEVEL = "This level"
L.VIEW_TENS = "These ten levels"
L.VIEW_JOURNEY = "The whole journey"
L.VIEW_LEVEL_DESC = "Progress to your next level, like the game's own bar."
L.VIEW_TENS_DESC = "Progress through your group of ten levels, such as 20 to 30."
L.VIEW_JOURNEY_DESC = "Progress from level 1 to the level cap."

-- Bar text
L.TEXT_LEVEL = "Level %d  %s / %s  (%s)"
L.TEXT_RANGE = "Level %d to %d  %s"
L.TEXT_MAX = "Max level"
L.RESTED = "Rested"

-- Tooltip
L.TIP_TITLE = "Journey to Forever"
L.TIP_LEVEL = "Level %d"
L.TIP_TO_NEXT = "To level %d"
L.TIP_TENS = "Levels %d to %d"
L.TIP_JOURNEY = "Levels 1 to %d"
L.TIP_XP_LEFT = "%s XP to go"
L.TIP_RESTED = "Rested XP: %s"
L.TIP_CLICK = "Click to switch view"
L.TIP_RIGHT_CLICK = "Right-click for options"
L.TIP_DRAG = "Drag to move (bar is unlocked)"
L.UNLOCKED_HINT = "Drag me"

-- Options
L.OPTIONS_TITLE = "Journey to Forever"
L.OPTIONS_SUBTITLE = "Version %s. Type /jtf to open these options anywhere."
L.SECTION_BAR = "Bar"
L.SECTION_LOOK = "Look"
L.SECTION_COLORS = "Colors"
L.LOCK = "Lock bar"
L.LOCK_TIP = "Unlock to drag the bar wherever you want it."
L.VIEW = "View"
L.TEXT = "Bar text"
L.TEXT_ALWAYS = "Always"
L.TEXT_HOVER = "On mouseover"
L.TEXT_NEVER = "Never"
L.WIDTH = "Width"
L.HEIGHT = "Height"
L.SHOW_TICKS = "Show XP bars"
L.SHOW_TICKS_TIP = "The nine small lines that split the bar into ten parts."
L.SHOW_RESTED = "Show rested XP"
L.BAR_TEXTURE = "Bar texture"
L.BORDER = "Border"
L.BORDER_SIZE = "Border size"
L.COLOR_BAR = "Bar"
L.COLOR_RESTED = "Rested XP"
L.COLOR_BORDER = "Border"
L.COLOR_BACKGROUND = "Background"
L.COLOR_TICKS = "XP bars"
L.RESET_POSITION = "Reset position"
L.RESET_ALL = "Reset all"
L.RESET_ALL_CONFIRM = "Reset every Journey to Forever setting?"
L.NONE = "None"

-- Chat
L.SLASH_HELP = "/jtf opens the options. /jtf lock, /jtf unlock, /jtf reset (puts the bar back in its starting spot)."
L.LOCKED = "Bar locked."
L.UNLOCKED_CHAT = "Bar unlocked. Drag it to move it, then /jtf lock."
L.POSITION_RESET = "Bar moved back to its starting spot."
