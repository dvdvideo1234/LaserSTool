LaserLib = LaserLib or {} -- Initialize the global variable of the library

LaserLib.__newindex = nil

local DATA = {}; setmetatable(LaserLib, LaserLib)

DATA.ENRE = true               -- Enable unit registration errors. Disable when developing
DATA.GRAT = 1.61803398875      -- Golden ratio used for panels
DATA.TOOL = "laseremitter"     -- Tool name for internal use
DATA.ICON = "icon16/%s.png"    -- Format to convert icons
DATA.NOAV = "N/A"              -- Not available as string
DATA.CATG = "Laser"            -- Category name in the entities tab
DATA.TOLD = SysTime()          -- Reduce debug function calls
DATA.RNDB = 3                  -- Decimals beam round for visibility check
DATA.RNBH = 2                  -- Dedicated rounding for black hole comparison
DATA.KWID = 5                  -- Width coefficient used to calculate power
DATA.CLMX = 255                -- Maximum value for valid coloring
DATA.CTOL = 20                 -- Color vectors and alpha comparison tolerance
DATA.NUGE = 2                  -- Nudge amount for origin vectors back-tracing
DATA.MINW = 0.05               -- Minimum width to be considered visible
DATA.DOTM = 0.01               -- Collinearity and dot product margin check
DATA.POWL = 0.001              -- Lowest bounds of laser power
DATA.BEPS = 0.0001             -- Discard branches when margin value is less than this
DATA.ZEPS = 1e-6               -- General use epsilon near zero value
DATA.BRAD = 2.5                -- How much the bounding radius is scaled for back-trace
DATA.ERAD = 1.5                -- Entity refract coefficient for back trace origins
DATA.TRWD = 0.27               -- Beam back trace width when refracting
DATA.WLMR = 10000              -- World vectors to be correctly converted to local
DATA.TRWU = 50000              -- The distance to trace for finding water surface
DATA.FMVA = "%f,%f,%f"         -- Utilized to output formatted vectors in proper manner
DATA.FNUH = "%.2f"             -- Formats number to be printed on a HUD
DATA.FPSS = "%09d#%09d"        -- Formats pass-trough sensor keys
DATA.AMAX = {-360, 360}        -- General angular limits for having min/max
DATA.KEYD  = "#"               -- The default key in a collection point to take when not found
DATA.KEYA  = "*"               -- The all key in a collection point to return the all in set
DATA.KEYX  = "~"               -- The first symbol used to disable given things
DATA.IMAT  = "*"               -- First and last symbol to match studio displacement empty mats
DATA.LSEP  = ","               -- General list separator. Used for string splits and concatenation
DATA.RADIE = 500               -- How far the ignited entity heat radiates with max damage
DATA.AZERO = Angle()           -- Zero angle used across all sources
DATA.VZERO = Vector()          -- Zero vector used across all sources
DATA.VDRFW = Vector(1, 0, 0)   -- Global forward vector used across all sources
DATA.VDRRG = Vector(0,-1, 0)   -- Global right vector used across all sources. Positive is at the left
DATA.VDRUP = Vector(0, 0, 1)   -- Global up vector used across all sources
DATA.COTMP = Color(0, 0, 0)    -- For general beam temporary color-related operations
DATA.DISID = DATA.TOOL.."_torch[%d]" -- Format to update dissolver target with entity index
DATA.EXPLP = DATA.TOOL.."_exitpair"  -- General key for storing laser portal-pair entity networking
DATA.PHKEY = DATA.TOOL.."_physprop"  -- Key used to register physical properties modifier
DATA.MTKEY = DATA.TOOL.."_material"  -- Key used to register dupe material modifier
DATA.BVKEY = DATA.TOOL.."_hoangvel"  -- Key used to register black hole and velocity
DATA.TRDGQ = (DATA.TRWD * math.sqrt(3)) / 2 -- Trace hit normal displacement
DATA.FSELF = function(arg) return arg end -- Copy-constructor for numbers and strings
DATA.FILTW = function(ent) return (ent == game.GetWorld()) end -- Trace world filter function
DATA.CAPSF = function(str) return str:gsub("^%l", string.upper) end -- Capitalize first letter
DATA.DMPAR = {}                      -- Table to store the damage parameter specific values
DATA.WDDAT = {}                      -- Stores the wavelength steps and configuration data

-- Server controlled flags for console variables
DATA.FGSRVCN = bit.bor(FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_PRINTABLEONLY, FCVAR_REPLICATED)
-- Independently controlled flags for console variables
DATA.FGINDCN = bit.bor(FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_PRINTABLEONLY)

-- Library internal variables for limits and realtime tweaks ( server controlled )
DATA.MXSPLTBC = CreateConVar(DATA.TOOL.."_maxspltbc" , 16   , DATA.FGSRVCN, "Maximum splitter output laser beams count", 0, 32)
DATA.MXBMWIDT = CreateConVar(DATA.TOOL.."_maxbmwidt" , 30   , DATA.FGSRVCN, "Maximum beam width for all laser beams", 0, 100)
DATA.MXBMDAMG = CreateConVar(DATA.TOOL.."_maxbmdamg" , 5000 , DATA.FGSRVCN, "Maximum beam damage for all laser beams", 0, 10000)
DATA.MXBMFORC = CreateConVar(DATA.TOOL.."_maxbmforc" , 25000, DATA.FGSRVCN, "Maximum beam force for all laser beams", 0, 50000)
DATA.MXBMLENG = CreateConVar(DATA.TOOL.."_maxbmleng" , 25000, DATA.FGSRVCN, "Maximum beam length for all laser beams", 0, 50000)
DATA.MBOUNCES = CreateConVar(DATA.TOOL.."_maxbounces", 10   , DATA.FGSRVCN, "Maximum surface bounces for the laser beam", 0, 1000)
DATA.MFORCELM = CreateConVar(DATA.TOOL.."_maxforclim", 25000, DATA.FGSRVCN, "Maximum force limit available to the welds", 0, 50000)
DATA.MXFRESNE = CreateConVar(DATA.TOOL.."_mxfresnel" , 2    , DATA.FGSRVCN, "Maximum fresnel effect medium traverse splits", 0, 10)
DATA.NSPLITER = CreateConVar(DATA.TOOL.."_nspliter"  , 2    , DATA.FGSRVCN, "Controls the default splitter outputs count", 0, 16)
DATA.XSPLITER = CreateConVar(DATA.TOOL.."_xspliter"  , 1    , DATA.FGSRVCN, "Controls the default splitter X direction", -1, 1)
DATA.YSPLITER = CreateConVar(DATA.TOOL.."_yspliter"  , 0    , DATA.FGSRVCN, "Controls the default splitter Y direction", -1, 1)
DATA.ZSPLITER = CreateConVar(DATA.TOOL.."_zspliter"  , 1    , DATA.FGSRVCN, "Controls the default splitter Z direction", -1, 1)
DATA.ENSOUNDS = CreateConVar(DATA.TOOL.."_ensounds"  , 1    , DATA.FGSRVCN, "Trigger this to enable or disable redirection sounds")
DATA.DAMAGEDT = CreateConVar(DATA.TOOL.."_damagedt"  , 0.1  , DATA.FGSRVCN, "The time frame to pass between the beam damage cycles", 0, 10)
DATA.VESFBEAM = CreateConVar(DATA.TOOL.."_vesfbeam"  , 150  , DATA.FGSRVCN, "Controls the beam safety velocity for player pushed aside", 0, 600)
DATA.MAXPCUTS = CreateConVar(DATA.TOOL.."_maxpcuts"  , 2    , DATA.FGSRVCN, "Maximum cut counts for a single prop. Zero disables cutting", 0, 12)
DATA.CUTSPEED = CreateConVar(DATA.TOOL.."_cutspeed"  , 50   , DATA.FGSRVCN, "Cut for one second by one point of damage. Zero cuts without waiting", 0, 10000)
DATA.CUTSMESH = CreateConVar(DATA.TOOL.."_cutsmesh"  , 1    , DATA.FGSRVCN, "Cuts produce a mesh. Zero cuts with a plane and draws with clip planes", 0, 1)
DATA.IGENTMBM = CreateConVar(DATA.TOOL.."_igentmbm"  , 10   , DATA.FGSRVCN, "Controls the beam fire hazard duration for flaming entities", 0, 60)
DATA.NRASSIST = CreateConVar(DATA.TOOL.."_nrassist"  , 1000 , DATA.FGSRVCN, "Controls the area that is searched when drawing assist", 0, 10000)
DATA.TIMEASYN = CreateConVar(DATA.TOOL.."_timeasync" , 0.2  , DATA.FGSRVCN, "Controls the time delta checked for asynchronous events", 0, 5)
DATA.BLHOLESG = CreateConVar(DATA.TOOL.."_blholesg"  , 5    , DATA.FGSRVCN, "Black hole gravity curving interpolation segment length", 0, 20)
DATA.WDHUECNT = CreateConVar(DATA.TOOL.."_wdhuecnt"  , 10   , DATA.FGSRVCN, "Hue count when using dispersion and splitting color components", 0, 50)
DATA.WDRGBMAR = CreateConVar(DATA.TOOL.."_wdrgbmar"  , 15   , DATA.FGSRVCN, "Hue compare margin for dispersion and splitting color components", 0, 100)

-- Library internal variables for limits and realtime tweaks ( independent )
DATA.MAXRAYAS = CreateConVar(DATA.TOOL.."_maxrayast" , 100  , DATA.FGINDCN, "Maximum distance to compare projection to units center", 0, 250)
DATA.LNDIRACT = CreateConVar(DATA.TOOL.."_lndiract"  , 10   , DATA.FGINDCN, "How long will the direction of output beams be rendered", 0, 50)
DATA.DRWBMSPD = CreateConVar(DATA.TOOL.."_drwbmspd"  , 8    , DATA.FGINDCN, "The speed used to render the beam in the main routine", 0, 16)
DATA.CUTSMARK = CreateConVar(DATA.TOOL.."_cutsmark"  , 1    , DATA.FGINDCN, "Draws a hot trail when cutting. Bright color means the prop will be cut", 0, 1)
DATA.CUTSFILL = CreateConVar(DATA.TOOL.."_cutsfill"  , "phoenix_storms/gear", DATA.FGINDCN, "Material used for the inside of the props being cut")
DATA.ENSYSLOG = CreateConVar(DATA.TOOL.."_ensyslog"  , 0    , DATA.FGINDCN, "Writes the library log in the data folder. Used for finding problems", 0, 1)
DATA.EFFECTDT = CreateConVar(DATA.TOOL.."_effectdt"  , 0.15 , DATA.FGINDCN, "Controls the time between effect drawing", 0, 5)

DATA.TCUST = {
  "Forward", "Right", "Up",
  H = {ID = 0, M = 0, V = 0},
  L = {ID = 0, M = 0, V = 0}
}

-- Translates color from index/key to key/index
DATA.COLID = {
  ["r"] = 1, -- Red
  ["g"] = 2, -- Green
  ["b"] = 3, -- Blue
  ["a"] = 4, -- Alpha
  "r", "g", "b", "a"
}

-- Tells the `CopyData` function how to handle types
DATA.COPYCV = {
  ["boolean"] = DATA.FSELF,
  ["number" ] = DATA.FSELF,
  ["string" ] = DATA.FSELF,
  ["Entity" ] = DATA.FSELF,
  ["Player" ] = DATA.FSELF,
  ["Vector" ] = Vector,
  ["Angle"  ] = Angle
}

DATA.UNITS = {
  -- https://wiki.facepunch.com/gmod/Structures/TraceResult
  -- There is really no point in using IMaterial as (x,y) beam hit cannot be extracted from the trace
  -- Classes existing in the hash part are laser-enabled entities `LaserLib.Configure(self)`
  -- Classes are stored in notation `[ent:GetClass()] = true` and used in `LaserLib.IsUnit(ent)`
  ["gmod_laser"          ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_crystal"  ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_reflector"] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_splitter" ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_divider"  ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_sensor"   ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_dimmer"   ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_splitterm"] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_portal"   ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_parallel" ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_filter"   ] = true, -- This is present for hot reload. You must register yours separately
  ["gmod_laser_refractor"] = true, -- This is present for hot reload. You must register yours separately
  -- These are intended for user configuration and pre-allocation. Used to create also convars
  -- [1] Actual class passed to `ents.Create` and used to actually create the proper scripted entity
  -- [2] Extension for folder and variable name indices. Stores which folder are entity specific files located
  -- [3] Contains the current model ( last path ) cashed being used for the given entity unit ID
  -- [4] Contains the current material ( texture ) cashed being used for the given entity unit ID
  -- [5] Whenever the unit is initialized successfully. Must contain nil, true or false
  {"gmod_laser"          , nil        , nil                                      , nil                                        }, -- Laser entity `ENT:EveryBeam/ENT:DoBeam`
  {"gmod_laser_crystal"  , "crystal"  , "models/props_c17/pottery02a.mdl"        , "models/dog/eyeglass"                      }, -- Laser crystal `ENT:EveryBeam/ENT:DoBeam`
  {"gmod_laser_reflector", "reflector", "models/madjawa/laser_reflector.mdl"     , "debug/env_cubemap_model"                  }, -- Laser reflectors `ACTOR`
  {"gmod_laser_splitter" , "splitter" , "models/props_c17/pottery04a.mdl"        , "models/dog/eyeglass"                      }, -- Laser splitter `ENT:EveryBeam/ENT:DoBeam`
  {"gmod_laser_divider"  , "divider"  , "models/props_c17/furnitureshelf001b.mdl", "models/dog/eyeglass"                      }, -- Laser divider `ENT:EveryBeam/ENT:DoBeam`
  {"gmod_laser_sensor"   , "sensor"   , "models/props_lab/jar01a.mdl"            , "phoenix_storms/concrete1"                 }, -- Laser sensor `ENT:EveryBeam/ENT:DoBeam`
  {"gmod_laser_dimmer"   , "dimmer"   , "models/props_c17/furnitureshelf001b.mdl", "models/dog/eyeglass"                      }, -- Laser dimmer `ACTOR`
  {"gmod_laser_splitterm", "splitterm", "models/props_c17/furnitureshelf001b.mdl", "models/dog/eyeglass"                      }, -- Laser splitterm `ENT:EveryBeam/ENT:DoBeam`
  {"gmod_laser_portal"   , "portal"   , "models/props_c17/frame002a.mdl"         , "models/props_combine/com_shield001a"      }, -- Laser portal  `ACTOR`
  {"gmod_laser_parallel" , "parallel" , "models/props_c17/furnitureshelf001b.mdl", "models/dog/eyeglass"                      }, -- Laser parallel `ACTOR`
  {"gmod_laser_filter"   , "filter"   , "models/props_c17/frame002a.mdl"         , "models/props_combine/citadel_cable"       }, -- Laser filter `ACTOR`
  {"gmod_laser_refractor", "refractor", "models/madjawa/laser_reflector.mdl"     , "models/props_combine/health_charger_glass"}  -- Laser refractor `ACTOR`
}; DATA.UNITS.Size = #DATA.UNITS

DATA.COLOR = {
  [DATA.KEYD] = "BLACK",
  ["RED"]     = Color(255,  0 ,  0 , 255),
  ["ORANGE"]  = Color(255, 165,  0 , 255),
  ["YELLOW"]  = Color(255, 255,  0 , 255),
  ["GREEN"]   = Color( 0 , 255,  0 , 255),
  ["CYAN"]    = Color( 0 , 255, 255, 255),
  ["BLUE"]    = Color( 0 ,  0 , 255, 255),
  ["VIOLET"]  = Color(127,   0, 255, 255),
  ["MAGENTA"] = Color(255,  0 , 255, 255),
  ["BACKGND"] = Color(150, 150, 255, 180),
  ["BLACK"]   = Color( 0 ,  0 ,  0 , 255),
  ["WHITE"]   = Color(255, 255, 255, 255),
  ["BACKGR"]  = Color(150, 150, 255, 190),
  ["FOREGR"]  = Color(150, 255, 150, 240)
}

DATA.WHUEMP = {
  [DATA.KEYD] = "RED",
  [1] = "RED"    ,
  [2] = "ORANGE" ,
  [3] = "YELLOW" ,
  [4] = "GREEN"  ,
  [5] = "CYAN"   ,
  [6] = "BLUE"   ,
  [7] = "VIOLET" ,
  [8] = "MAGENTA",
  ["RED"    ] = {W = {750, 625}, H = {  0,  20}},
  ["ORANGE" ] = {W = {625, 590}, H = { 20,  40}},
  ["YELLOW" ] = {W = {590, 565}, H = { 40,  90}},
  ["GREEN"  ] = {W = {565, 500}, H = { 90, 150}},
  ["CYAN"   ] = {W = {500, 485}, H = {150, 200}},
  ["BLUE"   ] = {W = {485, 450}, H = {200, 260}},
  ["VIOLET" ] = {W = {450, 380}, H = {260, 280}},
  ["MAGENTA"] = {W = {380, 300}, H = {280, 300}}
}; DATA.WHUEMP.Size = #DATA.WHUEMP

DATA.WHUECF = {
  -- The wavelength margin where color starts to fade away on conversion
  SODD = 589.29, -- General wavelength for sodium line used for dispersion
  MARG = 10,     -- General coefficient for wave to refractive index conversion
  FADE = DATA.WHUEMP[DATA.WHUEMP[DATA.WHUEMP.Size]].W[2],
  INDW = {11, 3}, -- Dispersion wavelength mapping for refractive index
  WAVE = {   -- General wavelength limits for visible light
    DATA.WHUEMP[DATA.WHUEMP[1]].W[1],
    DATA.WHUEMP[DATA.WHUEMP[DATA.WHUEMP.Size]].W[2]
  },
  HUES = { -- Mapping for wavelength to color hue conversion
    DATA.WHUEMP[DATA.WHUEMP[1]].H[1],
    DATA.WHUEMP[DATA.WHUEMP[DATA.WHUEMP.Size]].H[2]
  }
}

DATA.DISTYPE = {
  [DATA.KEYD]   = "core",
  ["energy"]    = 0,
  ["heavyelec"] = 1,
  ["lightelec"] = 2,
  ["core"]      = 3
}

DATA.REFLECT = { -- Reflection descriptor
  [1] = "cubemap", -- Cube maps textures
  [2] = "reflect", -- Has reflect in the name
  [3] = "mirror" , -- Regular mirror surface
  [4] = "chrome" , -- Chrome stuff reflect
  [5] = "shiny"  , -- All shiny reflective stuff
  [6] = "white"  , -- All general white paint
  [7] = "metal"  , -- All shiny metals reflecting
  -- Used for prop updates and checks
  [DATA.KEYD] = "debug/env_cubemap_model",
  -- User for general class control. Status: [nil] = missing, [false] = disable
  -- [1] : Surface reflection index for the material specified
  -- [2] : Which index is the material found at when it is searched in array part
  -- [3] : Reverse integer index for search for medium contents sequential order
  [""]                                     = false, -- Disable empty materials
  ["**empty**"]                            = false, -- Disable empty world materials
  ["**studio**"]                           = false, -- Disable empty prop materials
  ["cubemap"]                              = {0.999}, -- Other cube map reflective stuff
  ["reflect"]                              = {0.999}, -- It has reflect in the name
  ["mirror"]                               = {0.999}, -- It has mirror in the name
  ["chrome"]                               = {0.955}, -- Something chromed and reflective
  ["shiny"]                                = {0.915}, -- Something generally shiny
  ["white"]                                = {0.342}, -- Something white that reflects
  ["metal"]                                = {0.045}, -- General metallic surface
  -- Materials that are overridden and directly hash searched
  ["models/shiny"]                         = {0.915}, -- Some generally shiny model
  ["wtp/chrome_1"]                         = {0.955}, -- Chrome surface variation
  ["wtp/chrome_2"]                         = {0.955}, -- Chrome surface variation
  ["wtp/chrome_3"]                         = {0.955}, -- Chrome surface variation
  ["wtp/chrome_4"]                         = {0.955}, -- Chrome surface variation
  ["wtp/chrome_5"]                         = {0.955}, -- Chrome surface variation
  ["wtp/chrome_6"]                         = {0.955}, -- Chrome surface variation
  ["wtp/chrome_7"]                         = {0.955}, -- Chrome surface variation
  ["wtp/paint_1"]                          = {0.115}, -- Various reflective paints
  ["wtp/paint_2"]                          = {0.055}, -- Various reflective paints
  ["wtp/paint_3"]                          = {0.684}, -- Various reflective paints
  ["wtp/paint_4"]                          = {0.831}, -- Various reflective paints
  ["wtp/paint_5"]                          = {0.107}, -- Various reflective paints
  ["models/player/shared/ice_player"]      = {0.830}, -- Various reflective paints
  ["phoenix_storms/mat/mat_phx_metallic"]  = {0.317}, -- Various reflective paints
  ["phoenix_storms/mat/mat_phx_metallic2"] = {0.317}, -- Various reflective paints
  ["phoenix_storms/mat/mat_phx_plastic"]   = {0.547}, -- Various reflective paints
  ["phoenix_storms/mat/mat_phx_plastic2"]  = {0.547}, -- Various reflective paints
  ["models/materials/chpaint"]             = {0.576}, -- Various reflective paints
  ["phoenix_storms/window"]                = {0.897}, -- PHX window
  ["bobsters_trains/chrome"]               = {0.955}, -- Chrome from bobster trains
  ["gm_construct/color_room"]              = {0.342}, -- White room in gm_construct
  ["debug/env_cubemap_model"]              = {1.000}, -- There is no perfect mirror
  ["models/materials/chchrome"]            = {0.864}, -- Chromed materials
  ["phoenix_storms/grey_chrome"]           = {0.757}, -- Gray chrome
  ["phoenix_storms/fender_white"]          = {0.625}, -- White reflective fender
  ["sprops/textures/sprops_chrome"]        = {0.757}, -- Various PHX chrome materials
  ["sprops/textures/sprops_chrome2"]       = {0.657}, -- Various PHX chrome materials
  ["phoenix_storms/fender_chrome"]         = {0.694}, -- Various PHX chrome materials
  ["phoenix_storms/pack2/bluelight"]       = {0.734}, -- PHX blue light
  ["sprops/trans/wheels/wheel_d_rim1"]     = {0.943}, -- Shiny wheel material
  ["bobsters_trains/base"]                 = {0.741}, -- Shiny wheel material
  ["bobsters_trains/base2"]                = {0.741}, -- Shiny wheel material
  ["bobsters_trains/chrome_dirty_black"]   = {0.537}
}; DATA.REFLECT.Size = #DATA.REFLECT

DATA.REFRACT = {
  -- https://wiki.facepunch.com/gmod/Structures/TraceResult
  -- https://en.wikipedia.org/wiki/List_of_refractive_indices
  -- There is really no point in using IMaterial as (x,y) beam hit cannot be extracted from the trace
  -- Sequential keys must be ordered by contents inclusion
  -- Lower enumerator means higher priority for contents to be checked
  [1] = "air"  , -- Empty enumerator index 0
  [2] = "glass", -- Glass enumerator index 2
  [3] = "slime", -- Slime enumerator index 16
  [4] = "water", -- Water enumerator index 32
  [5] = "transparent", -- Translucent stuff 268435456
  [6] = "translucent", -- Translucent stuff 268435456
  -- Used for prop updates and checks `CheckMaterials`
  [DATA.KEYD] = "models/props_combine/health_charger_glass",
  -- User for general class control. Status: [nil] = missing, [false] = disable
  -- [1]   : Medium refraction index for the material specified by sodium line
  -- [2]   : Medium refraction rating when the beam goes through reduces its power
  -- [ID]  : Reverse integer index to search for medium contents sequential order
  -- [Key] : Which hash key material has been found when it is searched in array part
  -- [Con] : What contents does the specified index match when requested position check
  -- [Exn] : Exact name. The key is not searched as a part of the material name
  [""]                                          = false, -- Disable empty materials
  ["**empty**"]                                 = false, -- Disable empty world materials
  ["**studio**"]                                = false, -- Disable empty prop materials
  ["watermelon"]                                = false, -- Disable solid surface type containing `water`
  ["models/props_junk/watermelon01"]            = false, -- Disable solid material containing `water`
  ["air"]                                       = {1.000, 1.000, Con = CONTENTS_EMPTY , Exn = true }, -- Air refraction index
  ["water"]                                     = {1.333, 0.955, Con = CONTENTS_WATER , Exn = false}, -- Water refraction index
  ["slime"]                                     = {1.387, 0.731, Con = CONTENTS_SLIME , Exn = false}, -- Slime refraction index
  ["glass"]                                     = {1.521, 0.999, Con = CONTENTS_WINDOW, Exn = false}, -- Glass refraction index
  ["transparent"]                               = {1.437, 0.874, Con = CONTENTS_TRANSLUCENT}, -- Transparent stuff match by name
  ["translucent"]                               = {1.437, 0.455, Con = CONTENTS_TRANSLUCENT}, -- Translucent stuff match by name
  -- Materials that are overridden and directly hash searched
  ["models/error/new light1"]                   = {1.528, 0.931}, -- Mee's procedural shard
  ["models/spawn_effect"]                       = {1.153, 0.954}, -- Closer to air (pixelated)
  ["models/dog/eyeglass"]                       = {1.612, 0.955}, -- Non pure glass 2
  ["phoenix_storms/glass"]                      = {1.521, 0.999}, -- Ordinary glass
  ["models/shadertest/shader3"]                 = {1.333, 0.832}, -- Water refraction index
  ["models/shadertest/shader4"]                 = {1.385, 0.922}, -- Water with some impurities
  ["models/shadertest/predator"]                = {1.333, 0.721}, -- Water refraction index
  ["phoenix_storms/pack2/glass"]                = {1.521, 0.999}, -- Ordinary glass
  ["models/effects/vol_light001"]               = {1.000, 1.000}, -- Transparent no perfect air
  ["models/props_c17/fisheyelens"]              = {1.521, 0.999}, -- Ordinary glass
  ["models/effects/comball_glow2"]              = {1.536, 0.924}, -- Glass with some impurities
  ["models/airboat/airboat_blur02"]             = {1.647, 0.955}, -- Non pure glass 1
  ["models/props_lab/xencrystal_sheet"]         = {1.555, 0.784}, -- Amber refraction index
  ["models/props_lab/tank_glass001"]            = {1.511, 0.654}, -- Red tank glass
  ["models/props_combine/com_shield001a"]       = {1.573, 0.653}, -- Dynamically changing glass
  ["models/props_combine/combine_fenceglow"]    = {1.638, 0.924}, -- Glass with decent impurities
  ["models/props_c17/frostedglass_01a_dx60"]    = {1.521, 0.853}, -- Forged glass DirectX 6.0
  ["models/props_c17/frostedglass_01a"]         = {1.521, 0.853}, -- Forged glass
  ["models/props_combine/health_charger_glass"] = {1.552, 1.000}, -- Resembles no perfect glass
  ["models/props_combine/combine_door01_glass"] = {1.583, 0.341}, -- Bit darker glass
  ["models/props_combine/citadel_cable"]        = {1.583, 0.441}, -- Dark glass
  ["models/props_combine/citadel_cable_b"]      = {1.583, 0.441}, -- Dark glass
  ["models/props_combine/pipes01"]              = {1.583, 0.761}, -- Dark glass other
  ["models/props_combine/pipes03"]              = {1.583, 0.761}, -- Dark glass other
  ["models/props_combine/stasisshield_sheet"]   = {1.511, 0.427}  -- Blue temper glass
}; DATA.REFRACT.Size = #DATA.REFRACT

DATA.DISPERSE = {
  ["cable/cable2"]                   = { 25,  25,  25},
  ["cable/crystal_beam1"]            = {255, 255,   0},
  ["trails/plasma"]                  = {225, 225, 225},
  ["trails/electric"]                = { 30,  50, 225},
  ["trails/smoke"]                   = {100, 100, 100},
  ["trails/laser"]                   = {225, 225, 225},
  ["trails/love"]                    = {225, 225, 225},
  ["trails/lol"]                     = {225, 225, 225},
  ["effects/beam_generic01"]         = {225, 225, 225},
  ["effects/beam001_blu"]            = { 25, 150, 225},
  ["effects/beam001_red"]            = {225, 150,  25},
  ["effects/beam001_white"]          = {225, 225, 225},
  ["effects/repair_claw_trail_blue"] = {  0, 240, 255},
  ["effects/repair_claw_trail_red"]  = {255, 240,   0},
  ["effects/australiumtrail_red"]    = {255, 240,   0}
}

-- Black hole interfaces
DATA.BLHOLE = {
  ["gwater_blackhole"] = { -- Mee's Gwater 1
    GetCenter = function(ent) return ent:LocalToWorld(ent:OBBCenter()) end,
    GetRadius = function(ent) return ent:GetRadius() end,
    GetAffect = function(ent, cen, rao, pos, stp)
      local zer, eps = DATA.VZERO, DATA.ZEPS
      local kve, grs, wve = DATA.BVKEY, 10, nil
      local rav = Vector(pos); rav:Sub(cen)
      local grv, rsq = Vector(rav), rav:LengthSqr()
      local rep = 1 / (eps + rsq * math.sqrt(rsq))
      grv:Mul(-stp * ent:GetStrength() * rep)
      if(SERVER) then -- There is physics only on the server
        wve = ent:GetPhysicsObject():GetAngleVelocity()
        wve:Set(ent:LocalToWorld(wve)); wve:Sub(cen)
        ent:SetNWVector(kve, wve)
      else wve = ent:GetNWVector(kve, zer) end
      if(not wve:IsZero()) then -- D = aGM / r^3
        local drg = wve:Cross(rav) -- Stabilize the singularity
        drg:Mul(stp * rep / grs); grv:Add(drg)
      end; return grv
    end
  }
}

DATA.BLHOLE["gwater2_blackhole"] = { -- Mee's Gwater 2
  GetCenter = DATA.BLHOLE["gwater_blackhole"].GetCenter,
  GetRadius = DATA.BLHOLE["gwater_blackhole"].GetRadius,
  GetAffect = DATA.BLHOLE["gwater_blackhole"].GetAffect
}

--[[
 * Material configuration to use when override is missing
 * Acts like a reference key jump for to the REFLECT set
 * Convert all numbers to strings to prevent memory gaps
 * https://wiki.facepunch.com/gmod/Enums/MAT
]]
DATA.MATYPE = {
  [tostring(MAT_SNOW      )] = "white",
  [tostring(MAT_SLOSH     )] = "water",
  [tostring(MAT_GRATE     )] = "metal",
  [tostring(MAT_CLIP      )] = "metal",
  [tostring(MAT_METAL     )] = "metal",
  [tostring(MAT_VENT      )] = "metal",
  [tostring(MAT_GLASS     )] = "glass",
  [tostring(MAT_WARPSHIELD)] = "glass"
}

DATA.MATSRF = {
  {Sur = SURF_WARP , Nam = "water"},
  {Sur = SURF_TRANS, Nam = "translucent"}
}; DATA.MATSRF.Size = #DATA.MATSRF

DATA.TRACE = {
  filter         = nil,
  output         = nil,
  ignoreworld    = false,
  start          = Vector(),
  endpos         = Vector(),
  mins           = Vector(),
  maxs           = Vector(),
  mask           = MASK_SOLID,
  collisiongroup = COLLISION_GROUP_NONE,
  actiontype     = {[true] = "TraceHull", [false] = "TraceLine"}
}

if(CLIENT) then
  DATA.CAPB = {} -- Store functions for control panel
  DATA.TAHD = TEXT_ALIGN_CENTER -- Text alignment
  DATA.KILL = "vgui/entities/gmod_laser_killicon"
  DATA.HOVM = Material("gui/ps_hover.png", "nocull")
  DATA.HOVB = GWEN.CreateTextureBorder(0, 0, 64, 64, 8, 8, 8, 8, DATA.HOVM)
  surface.CreateFont("LaserHUD", {font = "Arial", size = 22, weight = 600})
  surface.CreateFont("LaserRAY", {font = "Trebuchet24", size = 22, weight = 600})
  surface.CreateFont("LaserOBB", {font = "Trebuchet18", size = 22, weight = 600})
  DATA.HOVP = function(pM, iW, iH) DATA.HOVB(0, 0, iW, iH, DATA.COLOR["WHITE"]) end
  DATA.REFLECT.Sort = {Size = 0, Info = {"Rate", "Type", Size = 2}, Mpos = 0}
  DATA.REFRACT.Sort = {Size = 0, Info = {"Ridx", "Rate", "Type", Size = 3}, Mpos = 0}
  killicon.Add(DATA.UNITS[1][1], DATA.KILL, DATA.COLOR["WHITE"])
else -- Server-side initialization. Put server related code here
  AddCSLuaFile("autorun/laserlib.lua")
  AddCSLuaFile(DATA.TOOL.."/cutter.lua")
  AddCSLuaFile(DATA.TOOL.."/wrapper/wire.lua")
  AddCSLuaFile(DATA.TOOL.."/wrapper/editable.lua")
  DATA.DMGI = DamageInfo() -- Create a server-side damage information class
  DATA.BURN = Sound("player/general/flesh_burn.wav") -- Burn sound for player safety
  -- User notification configuration type. Used to format notifications via string.format
  DATA.NTIF = {"notification.AddLegacy(\"%s\", NOTIFY_%s, 6)", "surface.PlaySound(\"ambient/water/drip%d.wav\")"}
end

--[[
 * Registers a hook and client/server even fill for special cases
 * Configures the hook and user message for population special cases
]]
local function ConfigureHookRegistry(set, name)
  local suid = DATA.TOOL.."_"..name
  for case, info in pairs(set) do
    info.Registry = (info.Registry or {})
  end -- Registry table is allocated
  if(SERVER) then
    util.AddNetworkString(suid.."_add")
    util.AddNetworkString(suid.."_rem")
    hook.Remove("PlayerSpawnedSENT", suid)
    hook.Add("PlayerSpawnedSENT", suid,
      function(ply, ent)
        if(not LaserLib.IsValid(ent)) then return end
        local ukey = ent:GetClass()
        local info = set[ukey]
        if(not info) then return end
        info.Registry[ent] = true
        net.Start(suid.."_add")
          net.WriteEntity(ent)
        net.Broadcast()
        ent:CallOnRemove(suid, function(erm)
          if(not LaserLib.IsValid(erm)) then return end
          info.Registry[erm] = nil
          net.Start(suid.."_rem")
            net.WriteEntity(erm)
          net.Broadcast()
        end)
      end)
  else
    local function setEntity(arg)
      local ent = net.ReadEntity()
      if(not LaserLib.IsValid(ent)) then return end
      local ukey = ent:GetClass()
      local info = set[ukey]
      if(not info) then return end
      info.Registry[ent] = arg
    end
    net.Receive(suid.."_add", function() setEntity(true) end)
    net.Receive(suid.."_rem", function() setEntity( nil) end)
  end
end

--[[
 * Checks and setups the material set of type reflect or refract
 * data > Data set for reflect or refract being validated
 * size > Search array size that is being forced on the check
]]
local function CheckMaterials(data, size)
  -- Validate default key
  local key, set = data[DATA.KEYD]
  -- Check forced size and compare with internal
  local siz = (tonumber(size) or data.Size)
  -- Check default key and raise error
  if(key == nil) then -- Check default key presence
    error("Default key index missing: "..tostring(key))
  else -- Check default key configuration
    if(data[key] == nil) then -- Key not present
      error("Default key entry missing: "..tostring(key)) end
  end -- Default key is configured correctly
  -- There is data in the sequential part
  if(data.Size and data.Size > 0) then
    if(siz < 0) then -- Size is invalid
      error("Search array length negative: "..tostring(siz)) end
    if(math.ceil(siz) ~= math.floor(siz)) then
      error("Search array length fractional: "..tostring(siz)) end
    if(siz ~= data.Size) then
      error("Search array length mismatch: "..tostring(siz)) end
    -- Configure refract sequential entries
    for idx = 1, siz do
      key = data[idx]; if(not key) then
        error("Dataset key missing: "..tostring(idx)) end
      set = data[key]; if(not set) then
        error("Dataset set missing: "..tostring(key)) end
      if(not istable(set)) then
        error("Dataset ent missing: "..tostring(key)) end
      set.Key = key; set.ID = idx
    end
  end
end

--[[
 * Performs CAP dedicated traces. Will return result
 * only when CAP hits its dedicated entities
 * origin > Trace origin as world position vector
 * direct > Trace direction as world aim vector
 * length > Trace length in source units
 * filter > Trace filter as standard config
 * https://github.com/RafaelDeJongh/cap/pull/108
 * https://github.com/RafaelDeJongh/cap/blob/master/lua/stargate/shared/tracelines.lua
]]
local function TraceCAP(origin, direct, length, filter)
  if(StarGate) then
    local g_trace = DATA.TRACE
    g_trace.start:Set(origin) -- By default CAP uses origin position ray
    g_trace.endpos:Set(direct) -- By default CAP uses direction ray length
    if(length and length > 0) then -- Length is available. Use it instead
      g_trace.endpos:Normalize() -- Normalize ending position
      g_trace.endpos:Mul(length) -- Scale using the external length
    end -- The data is ready as the CAP trace accepts it and call the thing
    local tr = StarGate.Trace:New(g_trace.start, g_trace.endpos, filter)
    if(StarGate.Trace.Entities[tr.Entity]) then return tr end
    -- If CAP specific entity is hit return and override the trace
  end; return nil -- Otherwise use the regular trace for refraction control
end

--[[
 * Performs general traces according to the parameters passed
 * origin > Trace origin as world position vector (mandatory)
 * direct > Trace direction as world aim vector (mandatory)
 * length > Trace length in source units (If missing direction is used)
 * filter > Trace filter as standard config (optional)
 * mask   > Trace mask as standard config (optional)
 * colgrp > Trace collision group as standard config (optional)
 * iworld > Trace ignore world as standard config (optional)
 * width  > When larger than zero will run a hull trace instead (optional)
 * result > Trace output destination table as standard config (optional)
]]
local function TraceBeam(origin, direct, length, filter, mask, colgrp, iworld, width, result)
  local g_trace = DATA.TRACE
  local width   = (tonumber(width) or 0)
  local length  = (tonumber(length) or 0)
  local actype  = g_trace.actiontype[width > 0]
  g_trace.start:Set(origin)
  g_trace.endpos:Set(direct)
  if(length > 0) then -- Length argument
    g_trace.endpos:Normalize()
    g_trace.endpos:Mul(length)
  end -- Utilize direction length when not provided
  g_trace.endpos:Add(origin)
  g_trace.filter = filter -- Filter entity array or function
  g_trace.action = util[actype] -- Index original action routine
  g_trace.ignoreworld = tobool(iworld) -- Ignore world default boolean
  g_trace.mask = (tonumber(mask) or MASK_SOLID) -- Trace hit mask
  g_trace.collisiongroup = (tonumber(colgrp) or COLLISION_GROUP_NONE)
  if(SeamlessPortals) then -- Mee's Seamless-Portals. Change action
    g_trace.action = (SeamlessPortals[actype] or g_trace.action)
  end -- In case of seamless portals the original will be replaced
  if(width > 0) then -- Trace hull is used for internal reflection
    local m = (width / 2)
    g_trace.mins:SetUnpacked(-m, -m, -m)
    g_trace.maxs:SetUnpacked( m,  m,  m)
  end
  if(result) then
    g_trace.output = result
    g_trace.action(g_trace)
    g_trace.output = nil
    return result
  else
    g_trace.output = nil
    return g_trace.action(g_trace)
  end
end

--[[
 * This is used for validating the library to prevent
 * Any unnecessary returns that remove various functions
]]
function LaserLib.IsInit()
  local idx = LaserLib.__newindex
  local typ, ret = type(idx), "function"
  return (idx ~= nil and typ == ret)
end

--[[
 * Checks if the content is present in binary
 * Complementary content exists in base content
 * Returns true when content persists in trace
 * base > Base content including all properties
 * comp > Complementary property being checked
]]
function LaserLib.InBinary(base, comp)
  if(base == comp) then return true end
  return (bit.band(base, comp) == comp)
end

--[[
 * Checks if content is present in the position
 * Returns true when content persists in trace
 * cpos > Origin content position being checked
 * comp > Complementary property being checked
]]
function LaserLib.IsContent(cpos, comp)
  return LaserLib.InBinary(util.PointContents(cpos), comp)
end

--[[
 * This is designed to compare contents to the refract list
 * It will compare the trace contents to the medium content
 * On success will return the content ID to update trace
 * cont > The trace contents being checked and matched
]]
function LaserLib.GetContentsID(cont)
  local g_refract = DATA.REFRACT
  for idx = 1, g_refract.Size do -- Check contents
    local key = g_refract[idx] -- Index content key
    local row = g_refract[key] -- Index entry row
    if(row) then local conr = row.Con -- Read row contents
      if(conr ~= nil) then -- Row contents exists check it
        if(conr ~= 0) then -- Row contents is non-zero
          if(LaserLib.InBinary(cont, conr)) then return idx end
        else -- Compare directly when zero to avoid mismatch
          if(cont == conr) then return idx end -- Air contents
        end -- Contents are compared and index is extracted
      end -- Contents have been specified successfully
    end -- Check if we have the corresponding bit or be equal
  end; return nil -- The contents did not get matched to entry
end

--[[
 * Checks when the entity has interactive material
 * Cashes the incoming request for the material index
 * Used to pick data when reflecting or refracting
 * mat > Direct material to check for. Missing uses `ent`
 * set > The dedicated parameters setting to check
 * Returns: Material entry from the given set
]]
local function GetMaterialEntry(mat, set)
  if(not mat) then return nil end
  if(not set) then return nil end
  local mat = tostring(mat):lower()
  -- Read the first entry from table
  local key, val = mat, set[mat]
  -- Check for overriding with default
  if(mat == DATA.KEYD) then return set[val], val end
  -- Check for element overrides found
  if(val) then return val, key end
  -- Check for disabled entry (false)
  if(val ~= nil) then return nil end
  -- Check for miss element category (nil)
  for idx = 1, set.Size do -- Cache the material
    local key = set[idx] -- Material search index
    local row = set[key] -- Material search config
    -- Many solid ones contain `hair`, `chair` and `stairs`
    if(row and not row.Exn and mat:find(key, 1, true)) then
      set[mat] = row; return row, key -- Compare the entry
    end -- Read and compare the next entry
  end; set[mat] = false -- Undefined material
  return nil -- Return nothing when not found
end

--[[
 * Searches for a material in the definition set
 * When material is not passed returns the default
 * When material is passed indexes and returns it
]]
local function GetInteractIndex(iK, set)
  if(iK == DATA.KEYA) then return set end
  if(not iK) then return set[DATA.KEYD] end
  return set[iK] -- Index the row
end

--[[
 * Calculates a Gauss bell curve distribution
 * Center and deviation are not mandatory
 * xin > X axis to calculate the distribution for
 * cen > Distribution center. Maximum location
 * oev > Distribution deviation. Value spread on value 0.5
 * Returns
 * [1] > The calculated standard Gaussian distribution
]]
function LaserLib.Gauss(xin, cen, oev)
  return 1 / math.exp((xin - (cen or 0))^2 / (2 * (oev or 0.5)^2))
end

--[[
 * Project a position onto ray defined as origin and direction
 * pos > Position being projected onto a ray
 * org > Ray origin that we are projecting onto
 * dir > Ray direction that we are projecting onto
 * Returns
 * [1] > Projected position onto the ray
 * [2] > Position ray margin as dot product
]]
function LaserLib.ProjectPointRay(pos, org, dir)
  local dir = dir:GetNormalized()
  local vrs = Vector(pos); vrs:Sub(org)
  local mar = vrs:Dot(dir); vrs:Set(dir)
        vrs:Mul(mar); vrs:Add(org)
  return vrs, mar
end

--[[
 * Checks when the given position is inside the entity
 * pos > Position origin being checked
 * ent > Entity being used as an AABB cube
 * https://wiki.facepunch.com/gmod/Vector:WithinAABox
]]
function LaserLib.InEntity(pos, ent)
  local vmin = ent:OBBMins()
  local vmax = ent:OBBMaxs()
  local vpos = ent:WorldToLocal(pos)
  return vpos:WithinAABox(vmax, vmin)
end

--[[
 * Calculates the beam exit entity responsible for drawing beam
 * When exit entity is only available at server side network the ID
 * This is mainly used for link-pair portals. Exit may be invalid
 * base > Base entity acting as a portal entrance
 * from > The way to retrieve the exit entity on the server
 * hash > Networking hash to store the exit entity ID
 * Returns the exit entity for the beam to traverse from
]]
function LaserLib.GetBeamExit(base, from)
  local hash, exit = DATA.EXPLP, from -- Exit portal pair hash
  if(SERVER) then -- Locating open pair is server-side
    if(LaserLib.IsValid(exit)) then -- Validate portal
      base:SetNWInt(hash, exit:EntIndex()) -- Store pair
    else base:SetNWInt(hash, 0); return end -- No linked pair
    return exit -- Return the refreshed exit entity
  else -- Client takes entity form networking
    exit = (exit or ents.GetByIndex(base:GetNWInt(hash, 0)))
    if(not LaserLib.IsValid(exit)) then return end -- No linked pair
    return exit -- Exit portal will have the same surface offset
  end
end

--[[
 * Calculates the beam position and direction when entity is a portal
 * This assumes that the beam enters the +X and exits at +X
 * Doing so will lead to correct beam representation across portal Y axis
 * base    > Base entity acting as a portal entrance
 * exit    > Exit entity acting as a portal beam output location
 * origin  > Hit location vector placed on the first entity surface
 * direct  > Direction that the beam goes inside the first entity
 * forigin > Origin custom modifier function. Negates X, Y by default
 * fdirect > Direction custom modifier function. Negates X, Y by default
 * Returns the output beam ray position and direction
]]
function LaserLib.GetBeamPortal(base, exit, origin, direct, forigin, fdirect)
  if(not (base and base:IsValid())) then return origin, direct end
  if(not (exit and exit:IsValid())) then return origin, direct end
  local pos, dir, wmr = Vector(origin), Vector(direct), DATA.WLMR
  pos:Set(base:WorldToLocal(pos)); dir:Mul(wmr)
  if(forigin) then local suc, err = pcall(forigin, pos)
    if(not suc) then ErrorNoHaltWithStack("Origin: "..err) end
  else pos.x, pos.y = -pos.x, -pos.y end
  pos:Set(exit:LocalToWorld(pos))
  dir:Add(base:GetPos())
  dir:Set(base:WorldToLocal(dir))
  if(fdirect) then local suc, err = pcall(fdirect, dir)
    if(not suc) then ErrorNoHaltWithStack("Direct: "..err) end
  else dir.x, dir.y = -dir.x, -dir.y end
  dir:Rotate(exit:GetAngles()); dir:Div(wmr)
  return pos, dir
end

--[[
 * Projects beam direction onto portal forward and retrieves
 * portal beam margin visuals to be displayed correctly in
 * render target surface. Returns incorrect results when
 * portal position is not located on the render target surface
 * entity > The portal entity to calculate margin for
 * origin > Hit location vector placed on the first entity surface
 * direct > Direction that the beam goes inside the first entity
 * normal > Surface normal vector. Usually portal:GetForward()
 * Returns the output beam ray margin transition
]]
function LaserLib.GetMarginPortal(entity, origin, direct, normal)
  local normal = (normal or entity:GetForward())
  local pos, mav = entity:GetPos(), Vector(direct)
  local wvc = Vector(origin); wvc:Sub(pos)
  local mar = math.abs(wvc:Dot(normal)) -- Project entrance vector
  local vsm = mar / math.cos(math.asin(normal:Cross(direct):Length()))
  vsm = 2 * vsm; mav:Mul(vsm); mav:Add(origin)
  return mav, vsm
end

--[[
 * Checks if The given vectors are orthogonal
 * vFw > Forward axis vector as direction
 * vUp > Up axis vector finishing the plane
 * Returns true when vectors are orthogonal
]]
function LaserLib.IsOrtho(vFw, vUp)
  return (math.abs(vFw:Dot(vUp)) <= DATA.DOTM)
end

--[[
 * Makes the up direction vector orthogonal
 * to the forward one. Uses forced cross product
 * Stores data into the up direction vector
 * vFw > Forward axis vector as direction
 * vUp > Up axis vector finishing the plane
 * bNu > Enable normalizing the result
 * bNr > Enable normalizing the result
 * Returns reference to up direction vector
]]
function LaserLib.SetOrtho(vFw, vUp, bNu, bNr)
  local vRg = vFw:Cross(vUp)
  vUp:Set(vRg:Cross(vFw))
  if(bNu) then vUp:Normalize() end
  if(bNr) then vRg:Normalize() end
  return vUp, vRg
end

function LaserLib.GetEmpty(str)
  local str = tostring(str or "")
  return (str == "" and DATA.NOAV or str)
end

function LaserLib.GetSign(arg)
  return arg / math.abs(arg)
end

-- https://wiki.facepunch.com/gmod/Silkicons
-- https://heyter.github.io/js-famfamfam-search/
function LaserLib.GetIcon(icon)
  return DATA.ICON:format(tostring(icon or ""))
end

function LaserLib.GetData(key)
  if(not key) then return end
  return DATA[key]
end

function LaserLib.GetTool()
  return DATA.TOOL
end

function LaserLib.GetZeroVector()
  return DATA.VZERO
end

function LaserLib.GetZeroAngle()
  return DATA.AZERO
end

function LaserLib.GetZeroTransform()
  return DATA.VZERO, DATA.AZERO
end

--[[
 * Reads entity unit value from the list
 * iR > Row index. Same as the entity unit ID
 * iC > Column index. Same as value requested
]]
function LaserLib.GetClass(iR)
  local tU = DATA.UNITS[tonumber(iR) or 0]
  return (tU and tU[1] or nil)
end

function LaserLib.GetSuffix(iR)
  local tU = DATA.UNITS[tonumber(iR) or 0]
  return (tU and tU[2] or nil)
end

function LaserLib.GetModel(iR, vR)
  local tU = DATA.UNITS[tonumber(iR) or 0]
  if(tU and vR) then tU[3] = vR end
  return (tU and tU[3] or nil)
end

function LaserLib.GetMaterial(iR, vR)
  local tU = DATA.UNITS[tonumber(iR) or 0]
  if(tU and vR) then tU[4] = vR end
  return (tU and tU[4] or nil)
end

--[[
 * Validates entity or physics object
 * arg > Entity or physics object
]]
function LaserLib.IsValid(arg)
  if(arg == nil) then return false end
  if(arg == NULL) then return false end
  if(not arg.IsValid) then return false end
  return arg:IsValid()
end

--[[
 * Pick a valid entity form a list
 * {...} > Items list to pick the first valid from
]]
function LaserLib.GetValid(...)
  for iD = 1, select("#", ...) do
    local oE = select(iD, ...)
    local vE = LaserLib.IsValid(oE)
    if(vE) then return oE end
  end
end
--[[
 * Compared when given time interval is passed
 * Returns true when the interval is passed
 * tim > Time point to compare against
 * cur > External current time
]]
function LaserLib.IsTime(tim, cur)
  local cmp = DATA.TIMEASYN:GetFloat()
  local cur = (cur or CurTime())
  return ((cur - tim) > cmp) -- Time has passed
end

--[[
 * Validates entity and checks for something else
 * arg > Entity object to be checked
]]
function LaserLib.IsOther(arg)
  if(arg:IsNPC()) then return true end
  if(arg:IsWorld()) then return true end
  if(arg:IsPlayer()) then return true end
  if(arg:IsWeapon()) then return true end
  if(arg:IsWidget()) then return true end
  if(arg:IsVehicle()) then return true end
  if(arg:IsRagdoll()) then return true end
  if(arg:IsDormant()) then return true end
  return false
end

--[[
 * Checks whenever an entity is a character ( ragdoll, NPC or player )
 * Their models have many materials, so the first one does not show what is hit
]]
function LaserLib.IsCharacter(arg)
  if(not LaserLib.IsValid(arg)) then return false end
  if(arg:IsNPC() or arg:IsPlayer() or arg:IsRagdoll()) then return true end
  return (arg.IsNextBot ~= nil and arg:IsNextBot())
end

--[[
 * Checks whenever an entity is a player
]]
function LaserLib.IsPlayer(arg)
  if(not LaserLib.IsValid(arg)) then return false end
  if(not arg.IsPlayer) then return false end
  return arg:IsPlayer()
end

--[[
 * Extracts the first available number in a list
 * num   > Amount of item to check for number
 * {...} > Variable arguments list of numbers
 * Returns the fist number found or nil
]]
function LaserLib.GetNumber(n, ...)
  local arg, out = {...}
  for i = 1, n do
    out = out or tonumber(arg[i])
    if(out) then return out end
  end; return out
end

--[[
 * Default value to a known one in case empty
 * aV > Any type of value being checked
 * eV > The value to return in case empty
]]
function LaserLib.GetDefault(aV, eV)
  if(aV == nil) then return eV end
  return aV -- Original value
end

--[[
 * Extracts the color components from RGBA arguments when valid
 * In case not being valid the max component luminosity is returned
 * Automatically handles the input arguments in range of [0-255]
 * mr  > Red component of the picked color channel
 * mg  > Green component of the picked color channel
 * mb  > Blue component of the picked color channel
 * ma  > Alpha component of the picked color channel
]]
function LaserLib.GetColorRGBA(mr, mg, mb, ma)
  local m = DATA.CLMX
  if(istable(mr)) then -- Color object or table
    return math.Clamp(LaserLib.GetNumber(3, mr["r"], mr[1], m), 0, m),
           math.Clamp(LaserLib.GetNumber(3, mr["g"], mr[2], m), 0, m),
           math.Clamp(LaserLib.GetNumber(3, mr["b"], mr[3], m), 0, m),
           math.Clamp(LaserLib.GetNumber(3, mr["a"], mr[4], m), 0, m)
  else -- Everything else
    return math.Clamp(LaserLib.GetNumber(2, mr, m), 0, m),
           math.Clamp(LaserLib.GetNumber(2, mg, m), 0, m),
           math.Clamp(LaserLib.GetNumber(2, mb, m), 0, m),
           math.Clamp(LaserLib.GetNumber(2, ma, m), 0, m)
  end
end

function LaserLib.GetColorPower(...)
  local m, n = DATA.CLMX, 3 -- RGB only
  local cr, cg, cb = LaserLib.GetColorRGBA(...)
  return (math.Clamp((cr + cg + cb) / n, 0, m) / m)
end

--[[
 * Clears an array table from specified index
 * arr > Array to be cleared
 * idx > Start clear index (not mandatory)
]]
function LaserLib.Clear(arr, idx)
  if(not arr) then return end
  local idx = math.floor(tonumber(idx) or 1)
  if(idx <= 0) then return end
  while(arr[idx]) do idx, arr[idx] = (idx + 1), nil end
end

--[[
 * Returns the entity owner when defined
 * Uses various entity fields and methods
]]
function LaserLib.GetOwner(ent)
  if(not LaserLib.IsValid(ent)) then return nil end
  local set, own = ent.OnDieFunctions
  -- Use CPPI first when installed. If fails search down
  own = ((CPPI and ent.CPPIGetOwner) and ent:CPPIGetOwner() or nil)
  if(LaserLib.IsPlayer(own)) then return own end
  -- Try the direct entity methods. Extract owner from functions
  own = (ent.GetOwner and ent:GetOwner() or nil)
  if(LaserLib.IsPlayer(own)) then return own end
  own = (ent.GetCreator and ent:GetCreator() or nil)
  if(LaserLib.IsPlayer(own)) then return own end
  -- Try various entity internal key values
  own = ent.player; if(LaserLib.IsPlayer(own)) then return own end
  own = ent.Owner; if(LaserLib.IsPlayer(own)) then return own end
  own = ent.owner; if(LaserLib.IsPlayer(own)) then return own end
  if(set) then -- Duplicator die functions are registered
    set = set.GetCountUpdate; own = (set.Args and set.Args[1] or nil)
    if(LaserLib.IsPlayer(own)) then return own end
    set = set.undo1; own = (set.Args and set.Args[1] or nil)
    if(LaserLib.IsPlayer(own)) then return own end
  end; return nil -- No owner is found. Nothing is returned
end

--[[
 * This setups the beam kill crediting
 * Updates the kill credit player for specific entity
 * To obtain the creator player use `ent:GetCreator()`
 * https://github.com/Facepunch/garrysmod/blob/master/garrysmod/lua/includes/extensions/entity.lua#L69
]]
function LaserLib.SetPlayer(ent, user)
  if(not LaserLib.IsValid(ent)) then return end
  if(not LaserLib.IsPlayer(user)) then return end
  ent.ply, ent.player = user, user -- Used for PPs and wire
  ent:SetVar("Player", user) -- Used in sandbox on spawn
end

-- https://wiki.facepunch.com/gmod/Enums/NOTIFY
function LaserLib.Notify(user, text, mtyp)
  if(LaserLib.IsValid(user)) then
    if(SERVER) then local ran = math.random(1, 4)
      user:SendLua(DATA.NTIF[1]:format(text, mtyp))
      user:SendLua(DATA.NTIF[2]:format(ran))
    end
  end
end

function LaserLib.ConCommand(user, name, value)
  local key = DATA.TOOL.."_"..name
  if(LaserLib.IsValid(user)) then
    user:ConCommand(key.." \""..tostring(value or "").."\"\n")
  else RunConsoleCommand(key, tostring(value or "")) end
end

function LaserLib.ToString(tav)
  local a = tonumber(tav[1] or tav.x or tav.p) or 0
  local b = tonumber(tav[2] or tav.y or tav.y) or 0
  local c = tonumber(tav[3] or tav.z or tav.r) or 0
  return DATA.FMVA:format(a, b, c)
end

function LaserLib.ByString(str)
  local str = tostring(str or ""):Trim()
  local tav = DATA.LSEP:Explode(str)
  local a = (tonumber(tav[1]) or 0)
  local b = (tonumber(tav[2]) or 0)
  local c = (tonumber(tav[3]) or 0)
  return a, b, c
end

function LaserLib.GetTransform(user)
  local prefix = (LaserLib.GetTool().."_")
  local tran, amax = {0, "", "", 0}, DATA.AMAX
  if(not LaserLib.IsValid(user)) then return tran end
  tran[1] = math.Clamp(user:GetInfoNum(prefix.."angle", 0), amax[1], amax[2])
  tran[2], tran[3] = user:GetInfo(prefix.."origin"), user:GetInfo(prefix.."direct")
  tran[4] = math.max(math.floor(user:GetInfoNum(prefix.."skin", 0)), 0)
  if(not tran[2] or tran[2] == "") then tran[2] = nil -- Origin
  else tran[2] = Vector(LaserLib.ByString(tran[2])) end
  if(not tran[3] or tran[3] == "") then tran[3] = nil -- Direction
  else tran[3] = Vector(LaserLib.ByString(tran[3])) end
  tran[4] = math.max(math.floor(tonumber(tran[4]) or 0), 0)
  return tran -- Return the converted transform
end

--[[
 * Applies the final positional and angular offsets to the laser spawned
 * Adjusts the custom model angle and calculates the touch position
 * base  > The laser entity to perform the operation for
 * trace > The trace that player is aiming for
 * tran  > Transform information setup array
]]
function LaserLib.ApplySpawn(base, trace, tran)
  if(tran[2] and tran[3]) then
    LaserLib.SnapCustom(base, trace, tran[2], tran[3])
  else
    LaserLib.SnapNormal(base, trace, tran[1])
  end
end

--[[
 * Retrieves the splitter lean control angle
 * F/U vectors are locals angle will be local also
 * F/U vectors are world angle will be world also
 * forwd > Forward vector for angle calculation
 * upwrd > Upwards vector for angle calculation
 * marbx > Angle axis offset margin for X
 * marby > Angle axis offset margin for Y
 * marbz > Angle axis offset margin for Z
]]
function LaserLib.GetLeanAngle(forwd, upwrd, marbx, marby, marbz)
  local marbx = math.Clamp(tonumber(marbx) or 0, -1, 1)
  local marby = math.Clamp(tonumber(marby) or 0, -1, 1)
  local marbz = math.Clamp(tonumber(marbz) or 0, -1, 1)
  local angle = forwd:AngleEx(upwrd)
  local aup   = angle:Up(); aup:Mul(marbz)
  local arg   = angle:Right(); arg:Mul(marby)
  local afw   = angle:Forward(); afw:Mul(marbx)
  afw:Add(arg); afw:Add(aup)
  return afw:AngleEx(upwrd)
end

--[[
 * Check when the entity is laser library unit
]]
function LaserLib.IsUnit(ent)
  if(LaserLib.IsValid(ent)) then
    return DATA.UNITS[ent:GetClass()]
  else return false end
end

--[[
 * Defines when the entity can produce output beam
]]
function LaserLib.IsBeam(ent)
  if(LaserLib.IsValid(ent)) then
    return (ent.DoBeam ~= nil)
  else return false end
end

--[[
 * Defines when the entity has primary laser settings
]]
function LaserLib.IsPrimary(ent)
  if(LaserLib.IsValid(ent)) then
    return (ent.GetDissolveType ~= nil)
  end; return false
end

--[[
 * Defines when the entity is actual beam source
]]
function LaserLib.IsSource(ent)
  if(LaserLib.IsValid(ent)) then
    return (ent.DoBeam ~= nil and ent.GetDissolveType ~= nil)
  else return false end
end

--[[
 * Allocates entity data tables and adds entity to `LaserLib.IsPrimary`
 * ent > Entity to initialize as primary laser source. Usually dominants
 * nov > Enable initializing empty value. Used for sensors and configuration
]]
function LaserLib.SetPrimary(ent, nov)
  if(not LaserLib.IsValid(ent)) then return end
  local dissolve = list.Get("LaserDissolveTypes")
  local material = list.Get("LaserEmitterMaterials")
  local comxbool = list.GetForEdit("LaserEmitterComboBools")
  ent:EditableSetVector("OriginLocal" , "General")
  ent:EditableSetVector("DirectLocal" , "General")
  if(nov) then
    material["<Empty>"] = {name = "", icon = "stop"}
    dissolve["<Empty>"] = {name = "", icon = "stop"}
    ent:EditableSetIntCombo("ForceCenter" , "General" , comxbool, "name")
    ent:EditableSetIntCombo("ReflectRatio", "Material", comxbool, "name")
    ent:EditableSetIntCombo("RefractRatio", "Material", comxbool, "name")
  else
    ent:EditableSetBool("ForceCenter" , "General")
    ent:EditableSetBool("ReflectRatio", "Material")
    ent:EditableSetBool("RefractRatio", "Material")
  end
  ent:EditableSetBool ("InPowerOn"   , "Internals")
  ent:EditableSetFloat("InBeamWidth" , "Internals", 0, DATA.MXBMWIDT:GetFloat())
  ent:EditableSetFloat("InBeamLength", "Internals", 0, DATA.MXBMLENG:GetFloat())
  ent:EditableSetFloat("InBeamDamage", "Internals", 0, DATA.MXBMDAMG:GetFloat())
  ent:EditableSetFloat("InBeamForce" , "Internals", 0, DATA.MXBMFORC:GetFloat())
  ent:EditableSetStringCombo("InBeamMaterial", "Internals", material, "name")
  if(nov) then
    ent:EditableSetIntCombo("InNonOverMater", "Internals", comxbool, "name")
    ent:EditableSetIntCombo("InBeamSafety"  , "Internals", comxbool, "name")
    ent:EditableSetIntCombo("InBeamIgnite"  , "Internals", comxbool, "name")
    ent:EditableSetIntCombo("InBeamFresnel" , "Internals", comxbool, "name")
    ent:EditableSetIntCombo("InBeamDisperse", "Internals", comxbool, "name")
    ent:EditableSetIntCombo("EndingEffect"  , "Visuals"  , comxbool, "name")
  else
    ent:EditableSetBool("InNonOverMater", "Internals")
    ent:EditableSetBool("InBeamSafety"  , "Internals")
    ent:EditableSetBool("InBeamIgnite"  , "Internals")
    ent:EditableSetBool("InBeamFresnel" , "Internals")
    ent:EditableSetBool("InBeamDisperse", "Internals")
    ent:EditableSetBool("InBeamCutting" , "Internals")
    ent:EditableSetBool("EndingEffect"  , "Visuals")
  end
  ent:EditableSetVectorColor("BeamColor", "Visuals")
  ent:EditableSetFloat("BeamAlpha", "Visuals", 0, DATA.CLMX)
  ent:EditableSetStringCombo("DissolveType", "Visuals", dissolve, "name")
end

--[[
 * Register unit configuration index as unit ID
 * uent > Unit entity class source folder `ENT`
 * mdef > Default convar model value
 * vdef > Default convar material value
 * conv > When provided used for convar prefix
]]
function LaserLib.RegisterUnit(uent, mdef, vdef, conv)
  -- Is index is provided populate model and create convars
  local index = math.floor(tonumber(uent.UnitID) or 0); if(index <= 1) then
    ErrorNoHaltWithStack("Index invalid: "..tostring(uent.UnitID)) end
  local usrc = tostring(uent.Folder or ""); if(usrc == "") then
    ErrorNoHaltWithStack("Name invalid: "..tostring(uent.Folder)) end
  local ocas = LaserLib.GetClass(1); if(ocas == "") then
    ErrorNoHaltWithStack("Base empty: "..tostring(ocas)) end
  local ucas = usrc:match(ocas..".+$", 1); if(not ucas or ucas == "") then
    ErrorNoHaltWithStack("Class invalid: "..tostring(usrc)) end
  local udrr = ucas:gsub(ocas.."%A+", ""); if(udrr == "") then
    ErrorNoHaltWithStack("Suffix empty: "..tostring(usrc)) end
  local vset = (DATA.UNITS[index] or {}); if(DATA.ENRE and vset and vset[5]) then
    ErrorNoHaltWithStack("Unit present ["..index.."]["..tostring(vset[1]).."]: "..ucas) end
  local uset = vset[1]; if(uset and uset ~= ucas) then
    ErrorNoHaltWithStack("Unit mismatch ["..index.."]["..tostring(vset[1]).."]: "..ucas) end
  -- Allocate class configuration. Make it accessible to the library
  local vidx = tostring(conv or udrr):lower() -- Extract variable suffix
  vset[1], vset[2], vset[3], vset[4], vset[5] = ucas, vidx, mdef, vdef, true
  -- Configure arrays and corresponding console variables
  local vmod = tostring(mdef or ""):lower()
  local vmat = tostring(vdef or ""):lower()
  local vaum, vauv = ("mu"..vidx), ("vu"..vidx)
  local varm = CreateConVar(DATA.TOOL.."_"..vaum, vmod, DATA.FGSRVCN, "Controls the "..udrr.." model")
  local varv = CreateConVar(DATA.TOOL.."_"..vauv, vmat, DATA.FGSRVCN, "Controls the "..udrr.." material")
  -- Store convar objects
  DATA[vaum:upper()], DATA[vauv:upper()], DATA.UNITS[index] = varm, varv, vset
  -- Configure model visual
  local vanm = varm:GetName()
  cvars.RemoveChangeCallback(vanm, vanm)
  cvars.AddChangeCallback(vanm, function(name, o, n)
    local m = tostring(n or ""):Trim()
    local o = (m:sub(1,1) ~= DATA.KEYD and file.Exists(m, "GAME") and not IsUselessModel(m))
    if(o) then LaserLib.GetModel(index, m) else
      varm:SetString(LaserLib.GetModel(index, varm:GetDefault()))
    end -- Update current model at index [4]
  end, vanm); LaserLib.GetModel(index, varm:GetString():lower())
  -- Configure material visual
  local vanv = varv:GetName()
  cvars.RemoveChangeCallback(vanv, vanv)
  cvars.AddChangeCallback(vanv, function(name, o, n)
    local v = tostring(n or ""):Trim()
    local o = (v:sub(1,1) ~= DATA.KEYD and v:len() >= 1)
    if(o) then LaserLib.GetMaterial(index, v) else
      varv:SetString(LaserLib.GetMaterial(index, varv:GetDefault()))
    end -- Update current material at index [5]
  end, vanv); LaserLib.GetMaterial(index, varv:GetString():lower())
  -- Return the class extracted from folder
  return ucas -- This is passed to `ents.Create`
end

--[[
 * Clears entity internal order info for the editable wrapper
 * Registers the entity to the units list on CLIENT/SERVER
 * unit > Entity to register as primary laser source unit
]]
function LaserLib.Configure(unit)
  if(not LaserLib.IsValid(unit)) then return end
  local uas, cas = unit:GetClass(), LaserLib.GetClass(1)
  if(not uas:find(cas)) then ErrorNoHaltWithStack("Invalid unit: "..uas) end
  -- Delete temporary order info and register unit
  if(unit.EditableRemoveOrder) then unit:EditableRemoveOrder() end
  DATA.UNITS[uas] = true -- Add the unit to the list for searching

  ------ INSTANCE SPECIFIC CONFIGURATION ------

  if(SERVER) then -- Do server configuration finalizer
    if(unit.OverrideOnRemove) then
      function unit:OnRemove(...) self:OverrideOnRemove(...) end
    else function unit:OnRemove(...) self:WireRemove(...) end end
    if(unit.OverrideOnRestore) then
      function unit:OnRestore(...) self:OverrideOnRestore(...) end
    else function unit:OnRestore(...) self:WireRestored(...) end end
    if(unit.OverridePreEntityCopy) then
      function unit:PreEntityCopy() self:OverridePreEntityCopy() end
    else function unit:PreEntityCopy() self:WirePreEntityCopy() end end
    if(unit.OverridePostEntityPaste) then
      function unit:PostEntityPaste(...) self:OverridePostEntityPaste(...) end
    else function unit:PostEntityPaste(...) self:WirePostEntityPaste(...) end end
    if(unit.OverrideApplyDupeInfo) then
      function unit:ApplyDupeInfo(...) self:OverrideApplyDupeInfo(...) end
    else function unit:ApplyDupeInfo(...) self:WireApplyDupeInfo(...) end end
  else -- Do client configuration finalizer
    language.Add(uas, unit.Information)
    if(uas ~= cas) then -- Setup the same kill icon
      killicon.AddAlias(uas, cas)
    end
  end

  ------ GENERAL FRAME MANAGER ------

  if(SERVER) then
    if(LaserLib.IsSource(unit)) then
      --[[
       * Extract the parameters needed to create a beam
       * Takes the values from the argument and updated source
       * beam  > Dominant laser beam reference being extracted
       * color > Beam color for override. Not mandatory
      ]]
      function unit:SetDominant(beam, color)
        local src = beam:GetSource()
        -- We set the same non-addable properties
        if(not LaserLib.IsSource(src)) then return self end
        -- The most powerful source (biggest damage/width)
        self:SetStopSound(src:GetStopSound())
        self:SetKillSound(src:GetKillSound())
        self:SetStartSound(src:GetStartSound())
        self:SetBeamSafety(src:GetBeamSafety())
        self:SetBeamIgnite(src:GetBeamIgnite())
        self:SetForceCenter(src:GetForceCenter())
        self:SetBeamFresnel(src:GetBeamFresnel())
        self:SetBeamDisperse(src:GetBeamDisperse())
        self:SetBeamCutting(src:GetBeamCutting())
        self:SetBeamMaterial(src:GetBeamMaterial())
        self:SetDissolveType(src:GetDissolveType())
        self:SetEndingEffect(src:GetEndingEffect())
        self:SetReflectRatio(src:GetReflectRatio())
        self:SetRefractRatio(src:GetRefractRatio())
        self:SetNonOverMater(src:GetNonOverMater())
        self:SetBeamColorRGBA(color or beam:GetColorRGBA(true))
        -- Write down the dominant
        self:WireWrite("Dominant", src)
        -- Update the player for kill crediting
        LaserLib.SetPlayer(self, (src.ply or src.player))
        -- Use coding effective API
        return self
      end
    end
  else
    --[[
     * This is used for stubborn units that does not update their beam
     * bounds view. The beam simply disappears when render bounds are
     * not updated. Places a point in player view to make it always seen
     * emin > External wold-space OBBMins
     * emax > External wold-space OBBMaxs
    ]]
    function unit:UpdateViewRB(emin, emax)
      local vpos, vmin, vmax = LaserLib.GetPlayerView(20)
      if(emin) then vmin = emin else -- External MAXS
        vmin = self:LocalToWorld(self:OBBMins()) end
      if(emax) then vmax = emax else -- External MINS
        vmax = self:LocalToWorld(self:OBBMaxs()) end
      LaserLib.UpdateBounds(vmin, vmax, vpos)
      self:SetRenderBoundsWS(vmin, vmax)
    end
  end

  --[[
   * Calculates dot product between entity normal local
   * and beam target local to make sure the beam hits
   * the entity surface. The second value is the dot
   * product with the current beam to determine the skew
   * norm  > Entity local normal vector to be checked
   * beam  > Current beam object being checked
   * trace > Trace used to extract hit normal
   * bmln  > Retrieve the skew as a linear angle margin
   * skip  > Skips the normal check. Surface does not matter
  ]]
  function unit:GetHitPower(norm, trace, beam, bmln, skip)
    local norm, dotm = Vector(norm), DATA.DOTM; norm:Rotate(self:GetAngles())
    local dotv = (beam and math.abs(norm:Dot(beam.VrDirect)) or nil)
    if(bmln and dotv) then dotv = 1 - 2 * math.acos(math.min(dotv, 1)) / math.pi end
    if(skip and norm:LengthSqr() < dotm) then return true, dotv end
    local dott = math.abs(norm:Dot(trace.HitNormal))
    return (dott > (1 - dotm)), dotv
  end

  --[[
   * Effects draw handling decides whenever
   * the current tick has to draw the effects
   * Flag is automatically reset in every call
   * then becomes true when it meets requirements
  ]]
  function unit:UpdateInit()
    local time = CurTime()
    self.crBeamID, self.crSorsID = 0, 0
    if(SERVER) then -- Damage exists only on the server
      LaserLib.CutUpdate(self) -- Cut what the beam has left
      self.isDamage = false -- Reset the frame damage
      if(not self.nxDamage or time > self.nxDamage) then
        self.isDamage = true -- Time to deal damage now
        self.nxDamage = time + DATA.DAMAGEDT:GetFloat()
      end
    end
    self.isEffect = false -- Reset the frame effects
    if(not self.nxEffect or time > self.nxEffect) then
      self.isEffect = true -- Time to draw effect now
      self.nxEffect = time + DATA.EFFECTDT:GetFloat()
    end
  end

  --[[
   * Checks for infinite loops when the source `ent`
   * is powered by other generators powered by `self`
   * self > The root of the tree propagated
   * ent  > The entity of the source checked
   * set  > Contains the already processed items
  ]]
  function unit:IsInfinite(ent, set)
    local set = (set or {}) -- Allocate pass-through entity registration table
    if(not LaserLib.IsValid(ent)) then return false end -- Invalid ents cannot do infinite loops
    if(set[ent]) then return false end -- This has already been checked for infinite loops
    if(ent == self) then return true else set[ent] = true end -- Check entity and register
    if(not (LaserLib.IsBeam(ent) and ent.meSources)) then return false end -- Output and sources
    for src, hit in pairs(ent.meSources) do -- Other hits and we are in its sources
      if(hit and LaserLib.IsValid(src)) then -- Crystal has been hit by other valid crystal
        if(self:IsInfinite(src, set)) then return true end -- Check the valid ents only
      end -- Cascades propagate through the crystal sources from `self`
    end; return false -- The entity does not persist in itself
  end

  ------ HIT REPORTS MANAGER ------

  --[[
   * Returns hit report stack size
  ]]
  function unit:GetHitReportMax()
    local ros = self.mrReports
    if(not ros) then return 0 end
    return (ros.Size or 0)
  end

  --[[
   * Removes hit reports from the list according to new size
   * rovr > When remove overhead is provided
       [number]    > Trims the array to the input size
       [true]      > Trims the array to report ID
       [false]     > Trims the array to report size
       [nil]       > Clears the array and removes all
   * wipe > Forced wiping control on size change def. true
   * Data is stored in notation: self.mrReports[ID]
  ]]
  function unit:SetHitReportMax(rovr, wipe)
    if(self.mrReports) then
      local ros = self.mrReports
      local wipe = (wipe or wipe == nil)
      if(rovr ~= nil) then -- Overhead mode
        local conv = tonumber(rovr)
        if(conv) then -- A number as size
          conv = math.max(conv, 0)
          conv = math.floor(conv)
          ros.Size = conv
        else -- Treat as boolean
          if(rovr) then -- Trim to report ID
            ros.Size = self.crBeamID
          end -- Trim to report size
        end -- Clears all from array
      else ros.Size = 0 end
      if(wipe) then -- Wipe selected items
        LaserLib.Clear(ros, ros.Size + 1)
      end -- Array has been refreshed
    end; return self
  end

  --[[
   * Checks whenever the entity `ent` beam report hits us `self`
   * self > Target entity to be checked
   * ent  > Reporter entity to be checked
   * idx  > Forced index to check for hit report. Not mandatory
   * bri  > Search from `idx` as start hit report index. Not mandatory
   * Data is stored in notation: self.mrReports[ID]
  ]]
  function unit:GetHitSourceID(ent, idx, bri)
    if(not LaserLib.IsUnit(ent)) then return nil end -- Invalid
    if(ent == self) then return nil end -- Cannot be source to itself
    if(not self.meSources[ent]) then return nil end -- Not source
    if(not ent:GetOn()) then return nil end -- Unit is not powered on
    local ros = ent.mrReports -- Retrieve and localize hit reports
    if(not ros) then return nil end -- No hit reports. Exit at once
    if(idx and not bri) then -- Retrieve the report requested by ID
      local beam = ent:GetHitReport(idx) -- Retrieve beam report
      if(beam) then local trace = beam:GetTarget()
        if(trace and trace.Hit and self == trace.Entity) then return idx end end
    else local anc = (bri and idx or 1) -- Check all the entity reports for possible hits
      for cnt = anc, ros.Size do local beam = ent:GetHitReport(cnt)
        if(beam) then local trace = beam:GetTarget()
          if(trace and trace.Hit and self == trace.Entity) then return cnt end end
      end -- The hit report list is scanned and no reports are found hitting us `self`
    end; return nil -- Tell requestor we did not find anything that hits us `self`
  end

  --[[
   * Retrieves hit reports array from a unit
  ]]
  function unit:GetHitReports()
    local ros = self.mrReports
    if(not ros) then return nil end
    return ros
  end

  --[[
   * Retrieves hit report trace and beam for specified index
   * idx > Hit report index to read. Checked for empty
  ]]
  function unit:GetHitReport(idx)
    if(not idx) then return nil end
    local ros = self.mrReports
    if(not ros) then return nil end
    return ros[idx]
  end

  --[[
   * Registers a trace hit report under automatic index
   * This is done only for units that have beam output
   * Make sure to provide unique beam identification ID
   * This is called only for units that run `DoBeam`
   * Unit: My [idx]-th beam passed trough there and hit that
   * beam  > Beam structure to register
  ]]
  function unit:SetHitReport(beam)
    local ros, idx = self.mrReports, (self.crBeamID + 1)
    if(not ros) then self.mrReports = {Size = 0}; ros = self.mrReports end
    ros[idx] = beam; ros.Size, self.crBeamID = idx, idx; return self -- Coding effective API
  end

  --[[
   * Processes the sources table for a given entity
   * using a custom local scope function routine.
   * Runs a dedicated routine to define how the
   * source `ent` affects our `self` behavior.
   * self > Entity base item that is being issued
   * ent  > Entity hit reports getting checked
   * proc > Scope function per-beam handler. Arguments:
   *      > entity > Hit report active source
   *      > index  > Hit report active index
   *      > beam   > Hit report active beam
   * each > Scope function per-source handler. Arguments:
   *      > entity > Hit report active source
   *      > index  > Hit report active index
   * apre > Action taken for pre-processing
   *      > entity > Source entity
   * post > Action taken for post-processing
   *      > entity > Source entity
   * Returns flag indicating presence of hit reports
  ]]
  function unit:ProcessReports(ent, proc, each, apre, post)
    if(not LaserLib.IsValid(ent)) then return false end
    if(apre) then local suc, err = pcall(apre, self, ent)
      if(not suc) then self:Remove(); ErrorNoHaltWithStack(err); return false end
    end -- When the have dedicated method to apply on each source
    local idx = self:GetHitSourceID(ent)
    if(idx) then local siz = ent.mrReports.Size
      if(each) then local suc, err = pcall(each, self, ent, idx)
        if(not suc) then self:Remove(); ErrorNoHaltWithStack(err); return false end
      end -- When the have dedicated method to apply on each source
      if(proc) then -- Trigger the beam processing routine
        while(idx and idx <= siz) do -- First index always hits when present
          local beam = ent:GetHitReport(idx) -- When the report hits us
          local suc, err = pcall(proc, self, ent, idx, beam) -- Call process
          if(not suc) then self:Remove(); ErrorNoHaltWithStack(err); return false end
          idx = self:GetHitSourceID(ent, idx + 1, true) -- Prepare for the next report
        end -- When the have dedicated method to apply on each source
      end -- Trigger the post-processing routine
      if(post) then local suc, err = pcall(post, self, ent)
        if(not suc) then self:Remove(); ErrorNoHaltWithStack(err); return false end
      end; return true -- At least one report is processed for the current entity
    end; return false -- The entity hit reports do not hit us `self`
  end

  --[[
   * Processes the sources table for all entities
   * using a custom local scope function routine.
   * Runs the dedicated routines to define how the
   * sources `ent` affect our `self` behavior.
   * Automatically removes the non related reports
   * self > Entity base item that is being issued
   * proc > Scope function per-beam handler. Arguments:
   *      > entity > Hit report active source
   *      > index  > Hit report active index
   *      > beam   > Hit report active beam
   * each > Scope function per-source handler. Arguments:
   *      > entity > Hit report active source
   *      > index  > Hit report active index
   * apre > Action taken for pre-processing
   *      > entity > Source entity
   * post > Action taken for post-processing
   *      > entity > Source entity
   * Process how `ent` hit reports affects us `self`. Remove when no hits
  ]]
  function unit:ProcessSources(proc, each, apre, post)
    local proc, each = (proc or self.EveryBeam ), (each or self.EverySource)
    local apre, post = (apre or self.PreProcess), (post or self.PostProcess)
    if(not self.meSources) then return false end
    for ent, hit in pairs(self.meSources) do -- For all registered source entities
      if(hit and LaserLib.IsValid(ent)) then -- Process only valid hits from the list
        if(not self:ProcessReports(ent, proc, each, apre, post)) then -- Proceed sources
          self.meSources[ent] = nil -- Remove the entity from the list
        end -- Check when there is any hit report that is processed correctly
      else self.meSources[ent] = nil end -- Delete the entity when force skipped
    end; return true -- There are hit reports and all are processed correctly
  end

  ------ INTERNAL ARRAY MANGER ------

  --[[
   * Initializes array definitions and creates a list
   * that is derived from the string arguments.
   * Pass `false` as name to skip the wire output
  ]]
  function unit:InitArrays(...)
    local arg = {...}
    local num = #arg
    if(num <= 0) then return self end
    self.maSetup = {Size = num}
    for idx = 1, num do local nam = arg[idx]
      self.maSetup[idx] = {Name = nam, Data = {}}
    end; return self
  end

  --[[
   * Clears the output arrays according to the hit size
   * Removes the residual elements from wire outputs
   * Designed to be called at the end of sources process
  ]]
  function unit:UpdateArrays()
    local set = self.maSetup
    if(not set) then return self end
    local idx = (tonumber(self.crSorsID) or 0)
    for cnt = 1, set.Size do local wsr = set[cnt]
      if(wsr and wsr.Data) then LaserLib.Clear(wsr.Data, idx + 1) end
    end
    return self -- Use coding effective API
  end

  --[[
   * Registers the argument values in the setup arrays
   * The argument order must be the same as initialization
   * The first array must always hold valid source entities
  ]]
  function unit:SetArrays(...)
    local set = self.maSetup
    if(not set) then return self end
    local arg, top = {...}, set[1].Data
    local idx = (tonumber(self.crSorsID) or 0)
    for cnt = 1, idx do -- Register every source only once
      if(top[cnt] == arg[1]) then return self end
    end; idx = idx + 1
    for cnt = 1, set.Size do
      local wsr = set[cnt]
      wsr.Data[idx] = arg[cnt]
    end; self.crSorsID = idx
    return self
  end

  --[[
   * Triggers all the dedicated arrays in one call
  ]]
  function unit:WireArrays()
    if(CLIENT) then return self end
    local set = self.maSetup
    if(not set) then return self end
    local idx = (tonumber(self.crSorsID) or 0)
    self:WireWrite("Count", idx)
    for cnt = 1, set.Size do -- Copy values to arrays
      local wsr = set[cnt]
      local nam, dat  = wsr.Name, wsr.Data
      local arr = (idx > 0 and dat or nil)
      if(wsr and dat) then LaserLib.Clear(dat, idx + 1) end
      if(wsr and nam) then self:WireWrite(nam, arr) end
    end; return self
  end
end

function LaserLib.GetTransformUnit(ent)
  if(not LaserLib.IsValid(ent)) then return end
  local org = (ent.GetOriginLocal and ent:GetOriginLocal() or ent:OBBCenter())
  local dir = (ent.GetDirectLocal and ent:GetDirectLocal() or nil)
  if(not dir) then  dir = (ent.GetNormalLocal and ent:GetNormalLocal() or nil) end
  if(not (org and dir)) then return end
  local pos, ang = ent:GetPos(), ent:GetAngles()
  local vor = Vector(org); vor:Rotate(ang); vor:Add(pos)
  local vdr = Vector(dir); vdr:Rotate(ang)
  return vor, vdr
end

--[[
 * Generates a position in front of player view
 * It is used to be provided to render bounds
 * mar > Margin to extent the aim vector
]]
function LaserLib.GetPlayerView(mar)
  if(SERVER) then return end -- Server can go out now
  local user = LocalPlayer()
  local vpos = user:GetAimVector()
        vpos:Mul(mar or 0); vpos:Add(user:EyePos())
  return vpos
end

--[[
 * Draws OBB projected iteration for a single ray
 * vbb > Bounding box center being drawn
 * org > Origin ray start position vector
 * dir > Direction ray beam aiming vector (normalized)
 * nar > Threshold to compare the distance OBB to projection
 * rev > Reverse the drawing colors when available
]]
function LaserLib.DrawAssistOBB(vbb, org, dir, nar, rev)
  if(SERVER) then return end -- Server can go out now
  if(not (org and dir)) then return end
  local ctr = LaserLib.GetColor("GREEN")
  local csr = LaserLib.GetColor("YELLOW")
  local vrs, mar = LaserLib.ProjectPointRay(vbb, org, dir)
  local amr = vbb:DistToSqr(vrs)
  if(rev and mar < 0) then return end
  local so, sv = vbb:ToScreen(), vrs:ToScreen()
  if(so.visible) then
    if(rev) then surface.DrawCircle(so.x, so.y, 3, ctr)
    else surface.DrawCircle(so.x, so.y, 3, ctr) end
  end
  if(amr < nar and so.visible and sv.visible) then
    if(rev) then
      surface.DrawCircle(sv.x, sv.y, 5, csr)
      surface.SetDrawColor(ctr)
    else
      surface.DrawCircle(sv.x, sv.y, 5, csr)
      surface.SetDrawColor(csr)
    end
    surface.DrawLine(so.x, so.y, sv.x, sv.y)
    surface.SetFont("LaserOBB")
    surface.SetTextPos(sv.x, sv.y)
    if(rev) then surface.SetTextColor(csr)
    else surface.SetTextColor(ctr) end
    surface.DrawText(("%.2f"):format(math.sqrt(amr)))
  end
end

function LaserLib.DrawAssistReports(vbb, erp, nar, rev)
  if(SERVER) then return end -- Server can go out now
  if(not LaserLib.IsValid(erp)) then return end
  local wave = true -- Draw only the first assist for wave
  for idx = 1, erp.mrReports.Size do
    local beam = erp:GetHitReport(idx)
    if(beam) then -- Beam object is present
      local wln = beam.BmWaveLn
      if(wln == 0 or (wln > 0 and wave)) then
        local tvp, siz = beam:GetPoints(); wave = false
        for idp = 2, siz do -- Assist with unit placement
          local org, nxt = tvp[idp - 1], tvp[idp - 0]
          local dir = (nxt[1] - org[1]); dir:Normalize()
          LaserLib.DrawAssistOBB(vbb, org[1], dir, nar, rev)
        end
      end
    end
  end
end

function LaserLib.DrawAssist(org, dir, ray, tre, ply)
  if(SERVER) then return end -- Server can go out now
  if(ray <= 0) then return end -- Ray assist disabled
  local mray = DATA.MAXRAYAS:GetFloat()
  local nasr = DATA.NRASSIST:GetFloat()
  local vndr = Vector(nasr, nasr, nasr)
  local vmax = Vector(org); vmax:Add(vndr)
  local vmin = Vector(org); vmin:Sub(vndr)
  local ncst = math.Clamp(ray, 0, mray)^2
  local teun = ents.FindInBox(vmin, vmax)
  for idx = 1, #teun do local ent = teun[idx]
    if(LaserLib.IsValid(ent) and
      LaserLib.IsUnit(ent) and tre ~= ent)
    then -- Move targets to the trace entity beam
      local vbb = ent:LocalToWorld(ent:OBBCenter())
      local ros = (tre and tre.mrReports or nil)
      if(ros and ros.Size and ros.Size > 0) then
        LaserLib.DrawAssistReports(vbb, tre, ncst)
      else
        LaserLib.DrawAssistOBB(vbb, org, dir, ncst)
      end
    end
  end
  if(tre and ply) then
    local cas = LaserLib.GetClass(1)
    local vbb = tre:LocalToWorld(tre:OBBCenter())
    local org, dir = ply:EyePos(), ply:GetAimVector()
    for idx = 1, #teun do
      local ent = teun[idx]
      local ecs = ent:GetClass()
      if(tre ~= ent and not ecs ~= cas and
         LaserLib.IsValid(ent) and ecs:find(cas, 1, true))
      then -- Move trace entity to the targets beam
        local ros = (ent and ent.mrReports or nil)
        if(ros and ros.Size and ros.Size > 0) then
          LaserLib.DrawAssistReports(vbb, ent, ncst, true)
        else
          local org, dir = LaserLib.GetTransformUnit(ent)
          LaserLib.DrawAssistOBB(vbb, org, dir, ncst, true)
        end
      end
    end
  end
end

--[[
 * Draws the HUD on the tool screen that is the bottom
 * line information for reflection surfaces and refraction mediums
 * txt > The text being drawn at the bottom of the screen
]]
function LaserLib.DrawTextHUD(txt)
  if(SERVER) then return end
  if(not txt) then return end
  local arn, rat = DATA.TAHD, DATA.GRAT
  local blk = LaserLib.GetColor("BLACK")
  local bkg = LaserLib.GetColor("BACKGND")
  local w = surface.ScreenWidth()
  local h = surface.ScreenHeight()
  local sx, sy = (w / rat), (h / (15 * rat))
  local px = (w / 2) - (sx / 2)
  local py = h - sy - (rat - 1) * sy
  local tx, ty = (px + (sx / 2)), (py + (sy / 2))
  draw.RoundedBox(16, px, py, sx, sy, bkg)
  draw.SimpleText(txt, "LaserHUD", tx, ty, blk, arn, arn)
end

-- Draw a position on the screen
function LaserLib.DrawPoint(pos, mar, col, idx, msg)
  if(SERVER) then return end
  local crw = LaserLib.GetColor(col or "YELLOW")
  render.SetColorMaterial()
  render.DrawSphere(pos, mar / 10, 25, 25, crw)
  if(idx or msg) then
    local txt, mrg, fnt = "", 6, "LaserRAY"
    if(idx) then txt = txt..tostring(idx)
      if(msg) then txt = txt..": " end end
    if(msg) then txt = txt..tostring(msg) end
    local ang = LocalPlayer():EyeAngles()
    ang:RotateAroundAxis(ang:Up(), 180)
    local cbk = LaserLib.GetColor("BLACK")
    local cbg = LaserLib.GetColor("BACKGR")
    ang:RotateAroundAxis(ang:Up(), 90)
    ang:RotateAroundAxis(ang:Forward(), 90)
    cam.Start3D2D(pos, ang, 0.16)
      surface.SetFont(fnt)
      local w, h = surface.GetTextSize(txt)
      draw.RoundedBox(8, -(w/2)-mrg, -(h/2)-mrg/1.5, w+2*mrg, h+2*mrg, cbg)
      draw.SimpleText(txt,fnt,0,0,cbk,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
    cam.End3D2D()
  end
end

-- Draw a position on the screen
function LaserLib.DrawVector(pos, dir, mag, col, idx, msg)
  if(SERVER) then return end
  local ven = pos + (dir * (tonumber(mag) or 1))
  local crw = LaserLib.GetColor(col or "YELLOW")
  render.SetColorMaterial()
  render.DrawSphere(pos, mag / 10, 25, 25, crw)
  render.DrawLine(pos, ven, crw, false)
  if(idx or msg) then
    local txt, mrg, fnt = "", 6, "LaserRAY"
    if(idx) then txt = txt..tostring(idx)
      if(msg) then txt = txt..": " end end
    if(msg) then txt = txt..tostring(msg) end
    local ang = dir:AngleEx(DATA.VDRUP)
    local cbk = LaserLib.GetColor("BLACK")
    local cbg = LaserLib.GetColor("BACKGR")
    ang:RotateAroundAxis(ang:Up(), 90)
    ang:RotateAroundAxis(ang:Forward(), 90)
    cam.Start3D2D(pos, ang, 0.16)
      surface.SetFont(fnt)
      local w, h = surface.GetTextSize(txt)
      draw.RoundedBox(8, -(w/2)-mrg, -(h/2)-mrg/1.5, w+2*mrg, h+2*mrg, cbg)
      draw.SimpleText(txt,fnt,0,0,cbk,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
    cam.End3D2D()
  end
end

--[[
 * Creates ordered sequence set for use with
 * The `Type` key is last and not mandatory
 * It is used for materials found with indexing match
 * https://wiki.facepunch.com/gmod/table.sort
]]
function LaserLib.GetSequenceData(set)
  if(SERVER) then return end
  local ser = set.Sort
  if(not ser) then return end
  local inf = ser.Info
  if(not inf) then return end
  for key, val in pairs(set) do -- Check database
    if(not ser[key]) then -- Entry is not present
      if(type(val) == "table" and tostring(key):find("/")) then
        row = {Key = key, Draw = true}; ser[key] = true
        table.insert(ser, row) -- Insert data entry
        ser.Size = ser.Size + 1 -- Increment size
        for iD = 1, inf.Size do row[inf[iD]] = val[iD] end
      end -- Store info and return sequential table
    end -- Entry is added to the sequential list
  end; return ser
end

--[[
 * Extracts information for a given sorted row
 * Returns the information as a string
]]
function LaserLib.GetSequenceInfo(row, info)
  local res = "" -- Temporary storage
  for iD = 1, info.Size do local dat = row[info[iD]]
    if(dat) then res = res.."|"..tostring(dat) end
  end; return "{"..res:sub(2, -1).."}"
end

--[[
 * Handles disperse color sorting
]]
function LaserLib.SortDisperse(pnMat, fCoa, bRev)
  local g_disperse = DATA.DISPERSE
  local function matSort(u, v)
    local mu, mv = u.Value, v.Value
    local cu = g_disperse[mu]
    local cv = g_disperse[mv]
    if((cu or cv) and fCoa) then
      if(not cu) then return true end
      if(not cv) then return false end
      local su = fCoa(cu[1], cu[2], cu[3])
      local sv = fCoa(cv[1], cv[2], cv[3])
      if(su == sv) then return mu < mv end
      return su < sv
    else return mu < mv end
  end
  if(bRev) then
    table.sort(pnMat.List.Items, function(u, v) return (not matSort(u, v)) end)
  else
    table.sort(pnMat.List.Items, function(u, v) return matSort(u, v) end)
  end
  pnMat.List:PerformLayout()
end

--[[
 * Automatically adjusts the material size
 * Materials button will always be square
]]
function LaserLib.SetMaterialSize(pnMat, iRow)
  if(SERVER) then return end
  local nRat = DATA.GRAT
  local scrW = surface.ScreenWidth()
  local scrH = surface.ScreenHeight()
  local nRaw, nRah = (scrW / nRat), (scrH / nRat)
  local iW = (((nRaw - 2*3 - 1) / iRow) / nRaw)
  local iH = (((nRah - 2*3 - 1) / iRow) / nRah)
  pnMat:SetItemWidth(iW)
  pnMat:SetItemHeight(iH)
end

--[[
 * Clears the material selector from any content
 * This is used for sorting and filtering
]]
function LaserLib.ClearMaterials(pnMat)
  if(SERVER) then return end
  -- Clear all entries from the list
  for key, val in pairs(pnMat.Controls) do
    val:Remove(); pnMat.Controls[key] = nil
  end -- Remove all remaining image panels
  pnMat.List:CleanList()
  pnMat.SelectedMaterial = nil
  pnMat.OldSelectedPaintOver = nil
end

--[[
 * Changes the selected material paint over function
 * When other one is clicked reverts the last change
]]
function LaserLib.SetPaintOver(pnMat, pnImg)
  if(SERVER) then return end
  -- Remove the current overlay
  if(pnMat.SelectedMaterial) then
    pnMat.SelectedMaterial.PaintOver = pnMat.OldSelectedPaintOver
  end
  -- Add the overlay to this button
  pnMat.OldSelectedPaintOver = pnImg.PaintOver
  pnImg.PaintOver = DATA.HOVP
  pnMat.SelectedMaterial = pnImg
end

--[[
 * Stores the sidebar value so it can be later utilized
 * pnMat > Reference to side materials frame list
 * tSort > Structure to update bar position
]]
function LaserLib.UpdateVBar(pnMat, tSort)
  if(SERVER) then return end
  local pnBar = pnMat.List.VBar
  if(not IsValid(pnBar)) then return end
  pnBar.Dragging = false
  pnBar.DraggingCanvas = nil
  pnBar:MouseCapture(false)
  pnBar.btnGrip.Depressed = false
  tSort.Mpos = pnBar:GetScroll()
  return tSort.Mpos
end

--[[
 * Triggers save request for the material select
 * scroll bar and reads it on the next panel open
 * Animates the slider to the last remembered position
 * pnMat > Reference to side materials frame list
 * tSort  > Structure to update bar position
]]
function LaserLib.SetMaterialScroll(pnMat, tSort)
  if(SERVER) then return end
  local pnBar = pnMat.List.VBar
  if(not IsValid(pnBar)) then return end
  function pnBar:OnMouseReleased()
    LaserLib.UpdateVBar(pnMat, tSort)
  end -- Release mouse on the mar to accept
  pnBar:AnimateTo(tSort.Mpos, 0.05)
end

--[[
 * Preforms material selection panel update for the requested entries
 * Clears the content and remembers the last panel view state
 * Called recursively when sorting or filtering is requested
]]
function LaserLib.UpdateMaterials(pnFrame, pnMat, tSort)
  if(SERVER) then return end
  -- Update material selection content
  LaserLib.ClearMaterials(pnMat)
  -- Read the controls table and create index
  local tCont, iC, sTool = pnMat.Controls, 0, DATA.TOOL
  -- Update material panel with ordered values
  for iD = 1, tSort.Size do
    local tRow, pnImg = tSort[iD]
    if(tRow.Draw) then -- Drawing is enabled
      local sCon = LaserLib.GetSequenceInfo(tRow, tSort.Info)
      local sInf, sKey = sCon.." "..tRow.Key, tRow.Key
      pnMat:AddMaterial(sInf, sKey); iC = iC + 1; pnImg = tCont[iC]
      function pnImg:DoClick()
        LaserLib.UpdateVBar(pnMat, tSort)
        LaserLib.SetPaintOver(pnMat, self)
        LaserLib.ConCommand(nil, tSort.Sors, sKey)
        pnFrame:SetTitle(tSort.Name.." > "..sInf)
      end
      function pnImg:DoRightClick()
        LaserLib.UpdateVBar(pnMat, tSort)
        local pnMenu, pMenu, pOpts = DermaMenu(false, pnFrame)
        if(not IsValid(pnMenu)) then return end
        -- Attach sub-menu to the menu items ( copy )
        pMenu, pOpts = pnMenu:AddSubMenu(language.GetPhrase("tool."..sTool..".openmanager_copy"))
        if(not IsValid(pMenu)) then return end
        if(not IsValid(pOpts)) then return end
        pOpts:SetImage(LaserLib.GetIcon("page_copy"))
        pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_copym"),
          function() SetClipboardText(sKey) end):SetImage(LaserLib.GetIcon("lightning"))
        pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_copys"),
          function() SetClipboardText(sCon) end):SetImage(LaserLib.GetIcon("note"))
        pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_copya"),
          function() SetClipboardText(sInf) end):SetImage(LaserLib.GetIcon("asterisk_yellow"))
        -- Attach sub-menu to the menu items ( sort )
        pMenu, pOpts = pnMenu:AddSubMenu(language.GetPhrase("tool."..sTool..".openmanager_sort"))
        if(not IsValid(pMenu)) then return end
        if(not IsValid(pOpts)) then return end
        pOpts:SetImage(LaserLib.GetIcon("table_sort"))
        -- Sort the data by the entry key
        if(tRow.Key) then
          pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_mepmn").." (<)",
            function()
              table.SortByMember(tSort, "Key", true)
              LaserLib.UpdateMaterials(pnFrame, pnMat, tSort)
            end):SetImage(LaserLib.GetIcon("arrow_down"))
          pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_mepmn").." (>)",
            function()
              table.SortByMember(tSort, "Key", false)
              LaserLib.UpdateMaterials(pnFrame, pnMat, tSort)
            end):SetImage(LaserLib.GetIcon("arrow_up"))
        end
        -- Sort the data by the absorption rate
        if(tRow.Rate) then
          pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_meppr").." (<)",
            function()
              table.SortByMember(tSort, "Rate", true)
              LaserLib.UpdateMaterials(pnFrame, pnMat, tSort)
            end):SetImage(LaserLib.GetIcon("basket_remove"))
          pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_meppr").." (>)",
            function()
              table.SortByMember(tSort, "Rate", false)
              LaserLib.UpdateMaterials(pnFrame, pnMat, tSort)
            end):SetImage(LaserLib.GetIcon("basket_put"))
        end
        -- Sorted members by the medium refraction index
        if(tRow.Ridx) then
          pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_mepri").." (<)",
            function()
              table.SortByMember(tSort, "Ridx", true)
              LaserLib.UpdateMaterials(pnFrame, pnMat, tSort)
            end):SetImage(LaserLib.GetIcon("ruby_get"))
          pMenu:AddOption(language.GetPhrase("tool."..sTool..".openmanager_mepri").." (>)",
            function()
              table.SortByMember(tSort, "Ridx", false)
              LaserLib.UpdateMaterials(pnFrame, pnMat, tSort)
            end):SetImage(LaserLib.GetIcon("ruby_put"))
        end
        pnMenu:Open()
      end
      -- When the variable value is the same as the key
      if(sKey == tSort.Conv:GetString()) then
        pnFrame:SetTitle(tSort.Name.." > "..sInf)
        LaserLib.SetPaintOver(pnMat, pnImg)
      end
    end
  end
  -- Update material panel scroll bar
  LaserLib.SetMaterialScroll(pnMat, tSort)
end

--[[
 * Used to debug and set random stuff  in an interval
 * Good for preventing spam of printing traces for example
]]
function LaserLib.Call(time, func, ...)
  local tnew, suc, out = SysTime()
  if((tnew - DATA.TOLD) > time) then
    DATA.TOLD = tnew -- Update time
    suc, out = pcall(func, ...)
    if(not suc) then ErrorNoHaltWithStack(out) end
  end; return out
end

function LaserLib.PrintOn()
  DATA.PRDY = true
end

function LaserLib.PrintOff()
  DATA.PRDY = false
end

function LaserLib.PrintEn(en)
  DATA.PRDY = tobool(en)
end

function LaserLib.Print(...)
  if(not DATA.PRDY) then return end
  print(...)
end

function LaserLib.PrintTable(...)
  if(not DATA.PRDY) then return end
  PrintTable(...)
end

--[[
 * Writes a message in the library log when it is enabled
 * The server and the client have separate files. The file is closed after every
 * message, so the last one is available even when the game hangs
 * form > Message format the same as in `string.format`
]]
function LaserLib.Log(form, ...)
  if(not DATA.ENSYSLOG:GetBool()) then return end
  local text = (select("#", ...) > 0) and tostring(form):format(...) or tostring(form)
  file.CreateDir(DATA.TOOL)
  file.Append(DATA.TOOL.."/laserlib_"..(SERVER and "sv" or "cl")..".txt",
    ("[%s][%.4f] %s\n"):format(os.date("%Y-%m-%d %H:%M:%S"), SysTime(), text))
end

--[[
 * Creates welds between laser and base
 * Applies and controls surface weld flag
 * weld  > Surface weld flag
 * laser > Laser entity to be welded
 * trace > Trace entity to be welded or world
]]
function LaserLib.Weld(laser, trace, weld, noco, flim)
  if(not LaserLib.IsValid(laser)) then return nil end
  local tren, bone = trace.Entity, trace.PhysicsBone
  local trva = (LaserLib.IsValid(tren) and not tren:IsWorld())
  local anch, encw, encn = (trva and tren or game.GetWorld())
  if(weld) then
    local fmax = DATA.MFORCELM:GetFloat()
    local flim = math.Clamp(tonumber(flim) or 0, 0, fmax)
    encw = constraint.Weld(laser, anch, 0, bone, flim)
    if(encw and encw:IsValid()) then
      laser:DeleteOnRemove(encw) -- Remove the weld with the laser
      if(trva) then anch:DeleteOnRemove(encw) end
    end
  end
  if(noco and trva) then -- Otherwise falls through the ground
    encn = constraint.NoCollide(laser, anch, 0, bone)
    if(encn and encn:IsValid()) then
      laser:DeleteOnRemove(encn) -- Remove the NC with the laser
      anch:DeleteOnRemove(encn)  -- Remove the NC with the anchor
    end -- Skip no-collide when world is anchor
  end; return encw, encn -- Do not call this for the world
end

--[[
 * Returns the yaw angle for the spawn function
 * ply > Player to calculate the angle for
 * Returns the calculated yaw result angle
]]
function LaserLib.GetAngleSF(ply)
  local amx = DATA.AMAX[2]
  local avc = ply:GetAimVector()
  local yaw = (avc:Angle().y + amx / 2) % amx
  local ang = Angle(0, yaw, 0); ang:Normalize()
  return ang -- Player spawn angle
end

--[[
 * Reflects a beam from a surface with material override
 * Works regardless of which side the surface normal points
 * Standard surface normal: [r = d - 2 * n:dot(d) * n]
 * direct > The incident direction vector
 * normal > Surface normal vector trace.HitNormal ( normalized )
 * Return the refracted ray and beam status
  [1] > The refracted ray direction vector
]]
function LaserLib.GetReflected(direct, normal)
  local ref = normal:GetNormalized()
  local inc = direct:GetNormalized()
  local mul = (-2 * ref:Dot(inc))
  ref:Mul(mul); ref:Add(inc); return ref
end

--[[
 * Calculates the refract interface critical angle
 * between two mediums. Returns angles in range
 * from (-pi/2) to (pi/2)
 * source > Source refraction index
 * destin > Destination refraction index
 * outarg > [true]  : Return the result in degrees
 *          [false] : Return the result in radians
 *          [nil]   : Return the result as cosine
]]
function LaserLib.GetRefractAngle(source, destin, outarg)
  local eta = (source / destin) -- Calculate ref ratio
  if(math.abs(eta) > 1) then eta = 1 / eta end -- Reverse
  if(outarg == nil) then return eta end -- Return ratio
  local arg = math.asin(eta) -- Calculate sine argument
  if(not outarg) then return arg end -- Return radians
  return math.deg(arg) -- Do some extra work for degrees
end

--[[
 * Implements Snell's law for light ray refraction
 * https://en.wikipedia.org/wiki/Refraction
 * Refracts a beam across two mediums by returning the refracted vector
 * Direction formula: [r = eta * d + (sqrt(1 - eta^2 * (1 - cos^2)) - eta * cos) * n]
 * direct > The incident direction vector from the first medium to the second
 * normal > The surface normal vector from the first medium to the second
 * source > Refraction index of the source medium
 * destin > Refraction index of the destination medium
 * Return the refracted ray and beam status
 *    [1] > The refracted ray direction vector
 *    [2] > Will the beam traverse to the next medium
 *    [3] > Mediums have the same refractive index
]]
function LaserLib.GetRefracted(direct, normal, source, destin)
  local ref = direct:GetNormalized() -- Read normalized copy or incident
  local nrm, eta = normal:GetNormalized(), (source / destin)  -- Copy-constructor
  local cos = math.min(math.max(nrm:Dot(ref), -1), 1) -- Clamp the cosine
  if(cos < 0) then nrm:Negate(); cos = -cos end -- Flip the boundary normal
  if(eta == 1) then return ref, true, true, cos end -- Continue out medium
  local sin = eta * eta * (1 - cos * cos) -- Calculate sin squared
  if(sin > 1) then return LaserLib.GetReflected(direct, normal), false, false, cos end
  local mar = math.sqrt(1 - sin) - eta * cos -- Calculate trig margin
  nrm:Mul(mar); ref:Mul(eta); ref:Add(nrm); ref:Normalize() -- Adjust direction
  return ref, true, false, cos
end

--[[
 * Updates render bounds vector by calling min/max
 * vmin > Minimum bound being adjusted
 * vmax > Maximum bound being adjusted
 * vmrg > Location margin to update with
]]
function LaserLib.UpdateBounds(vmin, vmax, vmrg)
  local xmi, ymi, zmi = vmin:Unpack()
  local xmx, ymx, zmx = vmax:Unpack()
  local xmr, ymr, zmr = vmrg:Unpack()
  -- Apply minimum and maximum margin
  xmi, xmx = math.min(xmi, xmr), math.max(xmx, xmr)
  ymi, ymx = math.min(ymi, ymr), math.max(ymx, ymr)
  zmi, zmx = math.min(zmi, zmr), math.max(zmx, zmr)
  -- Update minimum and maximum margin
  vmin:SetUnpacked(xmi, ymi, zmi)
  vmax:SetUnpacked(xmx, ymx, zmx)
end

--[[
 * Makes the width visible when different than zero
 * width > The value to apply beam transformation
]]
function LaserLib.GetWidth(width)
  if(SERVER) then return width end
  local out = math.max(width, DATA.MINW)
  return ((width > 0) and out or 0)
end

--[[
 * Calculates the laser trigger power
 * width  > Laser beam width
 * damage > Laser beam damage
]]
function LaserLib.GetPower(width, damage)
  return (DATA.KWID * width + damage)
end

--[[
 * Returns true whenever the width is still visible
 * width  > Value to check beam visibility
 * damage > Complete the power damage formula
]]
function LaserLib.IsPower(width, damage)
  local power = LaserLib.GetPower(width, damage)
  return (math.Round(power, DATA.RNDB) > DATA.MINW)
end

function GetCollectionData(key, set)
  local idx = DATA.KEYD
  local def = set[set[idx]]
  if(not key) then return def end
  if(key == idx) then return def end
  local out = set[key] -- Try to index
  if(not out) then return def end
  return out -- Return indexed OK
end

-- https://developer.valvesoftware.com/wiki/Env_entity_dissolver
function LaserLib.GetDissolveID(idx)
  return GetCollectionData(idx, DATA.DISTYPE)
end

function LaserLib.GetColor(idx)
  return GetCollectionData(idx, DATA.COLOR)
end

function LaserLib.DataReflect(iK)
  return GetInteractIndex(iK, DATA.REFLECT)
end

function LaserLib.DataRefract(iK)
  return GetInteractIndex(iK, DATA.REFRACT)
end

--[[
 * Calculates the local beam origin offset
 * according to the base entity and direction provided
 * base   > Base entity to calculate the vector for
 * direct > Local direction vector according to `base`
 * Returns the local entity origin offset vector
 * obcen  > Beam origin as a local offset vector
 * kmulv  > Width relative to the given local direction
]]
function LaserLib.GetBeamOrigin(base, direct)
  if(not LaserLib.IsValid(base)) then return Vector(DATA.VZERO) end
  local vbeam, obcen = Vector(direct), base:OBBCenter()
  local obdir = base:OBBMaxs(); obdir:Sub(base:OBBMins())
  local kmulv = math.abs(obdir:Dot(vbeam))
        vbeam:Mul(kmulv / 2); obcen:Add(vbeam)
  return obcen, kmulv
end

--[[
 * Apply material on an entity
 * ent > Entity to modify
 * mat > Override material to apply
]]
function LaserLib.SetMaterial(ent, mat)
  if(not LaserLib.IsValid(ent)) then return end
  local tab = {MaterialOverride = tostring(mat or "")}
  ent:SetMaterial(tab.MaterialOverride)
  duplicator.StoreEntityModifier(ent, DATA.MTKEY, tab)
end

--[[
 * Apply physical properties on an entity
 * ent > Entity to modify
 * mat > Physical properties to apply
]]
function LaserLib.SetProperties(ent, mat)
  if(not LaserLib.IsValid(ent)) then return end
  local phy = ent:GetPhysicsObject()
  if(not LaserLib.IsValid(phy)) then return end
  local tab = {Material = tostring(mat or "")}
  construct.SetPhysProp(nil, ent, 0, phy, tab)
  duplicator.StoreEntityModifier(ent, DATA.PHKEY, tab)
end

--[[
 * Calculates the beam direction according to the
 * angle provided as a regular number. Rotates around Y
 * base  > Base entity to calculate the direction for
 * angle > Amount to rotate the entity angle in degrees
]]
function LaserLib.GetBeamDirection(base, angle)
  if(not LaserLib.IsValid(base)) then return Angle(DATA.AZERO) end
  local aent = base:GetAngles()
  local rang, arot = aent:Right(), (tonumber(angle) or 0)
        aent:RotateAroundAxis(rang, arot)
  local pent = base:GetPos(); pent:Add(aent:Forward())
  local dent = base:WorldToLocal(pent)
        dent:Normalize(); return dent
end

--[[
 * Projects the OBB onto the ray defined by position and direction
 * base  > Base entity to calculate the snapping for
 * trrs  > The trace result structure being used
 * angle > The model offset beam angling parameterization
]]
function LaserLib.SnapNormal(base, trrs, angle)
  local ang = trrs.HitNormal:Angle()
        ang:RotateAroundAxis(ang:Right(), -angle)
  local dir = LaserLib.GetBeamDirection(base, angle); dir:Negate()
  local org = LaserLib.GetBeamOrigin(base, dir); org:Negate()
  dir:Rotate(ang); org:Rotate(ang); org:Add(trrs.HitPos)
  base:SetPos(org); base:SetAngles(ang)
end

--[[
 * Generates a custom local angle for lasers
 * Defines value bases on a dominant direction
 * base   > Entity to calculate for
 * direct > Local direction for beam align
]]
function LaserLib.GetCustomAngle(base, direct)
  local tab = base:GetTable(); if(tab.anCustom) then
    return tab.anCustom else tab.anCustom = Angle() end
  local az, mt = DATA.AZERO, DATA.TCUST
  local th, tl = mt.H, mt.L; th.ID, tl.ID = 0, 0 -- Wipe ID
  for idx = 1, #mt do -- Pick up min/max projection lengths
    local vec = az[mt[idx]](az) -- Read primal direction vector
    local vmr = direct:Dot(vec)
    local mar = math.abs(vmr) -- Calculate margin
    if(th.ID == 0 or mar >= th.M) then
      th.ID, th.M = idx, mar
      th.V = ((mar ~= 0) and vmr or 1)
      tl.V = LaserLib.GetSign(tl.V)
    end
    if(tl.ID == 0 or mar <= tl.M) then
      tl.ID, tl.M = idx, mar
      tl.V = ((mar ~= 0) and vmr or 1)
      tl.V = LaserLib.GetSign(tl.V)
    end
  end -- Forward is max projection up is min projection
  local f = az[mt[th.ID]](az); f:Mul(th.V) -- Primary forward (orthogonal)
  local u = az[mt[tl.ID]](az); u:Mul(tl.V) -- Primary up (orthogonal)
  tab.anCustom:Set(f:AngleEx(u)) -- Transfer and apply angle pitch
  tab.anCustom:RotateAroundAxis(f:Cross(u), -90) -- Cache angle
  return tab.anCustom
end

--[[
 * Projects the OBB onto the ray defined by position and direction
 * base   > Base entity to calculate the snapping for
 * trrs   > The trace result structure being used
 * origin > The model offset beam origin parameterization
 * direct > The model offset beam direct parameterization
]]
function LaserLib.SnapCustom(base, trrs, origin, direct)
  local dir = Vector(direct); dir:Negate()
  local ang, tra = Angle(), trrs.HitNormal:Angle()
  local pos = LaserLib.GetBeamOrigin(base, dir)
  ang:Set(LaserLib.GetCustomAngle(base, direct))
  tra:RotateAroundAxis(tra:Right(), -90)
  ang:Set(base:AlignAngles(base:LocalToWorldAngles(ang), tra))
  pos:Rotate(ang); pos:Negate(); pos:Add(trrs.HitPos)
  base:SetPos(pos); base:SetAngles(ang)
end

if(SERVER) then
  --[[
   * Configures visuals material and model for a unit
   * ply > Entity class unit owner or the player
   * ent > The actual entity class unit spawned
   * trc > Reference to trace result structure
  ]]
  function LaserLib.SetVisuals(ply, ent, trc)
    local vmo = false
    local tre, idx = trc.Entity, ent.UnitID
    if(ply:KeyDown(IN_USE)) then -- When replacing
      local own = LaserLib.GetOwner(tre)
      if(LaserLib.IsValid(tre) and not -- Use valid stuff
         LaserLib.IsOther(tre) and -- Use valid physics
         (own == ply or own == NULL)) -- Use your own stuff
      then vmo = true end -- Update the conditions flag
    end -- Check the conditions flag and apply changes
    if(vmo) then -- Use the trace valid model as a unit
      ent:SetPos(tre:GetPos()) -- Use trace position
      ent:SetAngles(tre:GetAngles()) -- Use trace angle
      ent:SetModel(tre:GetModel()); tre:Remove()
      LaserLib.SetMaterial(ent, LaserLib.GetMaterial(idx))
    else -- Conditions are not met so work normally
      ent:SetModel(LaserLib.GetModel(idx))
      LaserLib.SetMaterial(ent, LaserLib.GetMaterial(idx))
    end
  end

  function LaserLib.NewLaser(user        , pos       , ang         , model      , trandata   ,
                             key         , width     , length      , damage     , material   ,
                             dissolveType, startSound, stopSound   , killSound  , runToggle  ,
                             startOn     , pushForce , endingEffect, reflectRate, refractRate,
                             forceCenter , frozen    , enOverMater , enSafeBeam , enIgneBeam , rayColor )

    if(not LaserLib.IsValid(user)) then return end
    if(not user:IsPlayer()) then return end
    if(not user:CheckLimit(DATA.TOOL.."s")) then return end

    local laser = ents.Create(LaserLib.GetClass(1))
    if(not (LaserLib.IsValid(laser))) then return end

    laser:SetCollisionGroup(COLLISION_GROUP_NONE)
    laser:SetSolid(SOLID_VPHYSICS)
    laser:SetMoveType(MOVETYPE_VPHYSICS)
    laser:SetNotSolid(false)
    laser:SetPos(pos)
    laser:SetAngles(ang)
    laser:SetModel(LaserLib.GetModel(1, Model(model)))
    laser:SetSkin(math.max(math.floor(tonumber(trandata[4]) or 0), 0))
    laser:Spawn()
    laser:SetCreator(user)
    laser:Setup(width      , length      , damage    , material   , dissolveType,
                startSound , stopSound   , killSound , runToggle  , startOn     ,
                pushForce  , endingEffect, trandata  , reflectRate, refractRate ,
                forceCenter, enOverMater , enSafeBeam, enIgneBeam , rayColor    , false)

    local phys = laser:GetPhysicsObject()
    if(LaserLib.IsValid(phys)) then
      phys:EnableMotion(not frozen)
    end

    numpad.OnUp  (user, key, "Laser_Off", laser)
    numpad.OnDown(user, key, "Laser_On" , laser)

    -- Setup the laser kill crediting
    LaserLib.SetPlayer(laser, user)

    -- Apply proper laser emiter material
    LaserLib.SetProperties(laser, "metal")

    -- These do not change when laser is updated
    table.Merge(laser:GetTable(), {key = key, frozen = frozen})

    return laser
  end
end

--[[
 * Converts beam wavelength to a dedicated hue/intensity using the wavelength map
 * nW > Wavelength of the input beam traversing the medium
 * Returns: [1]: Color wheel hue [2]: Color intensity ( alpha value ) 0-1
]]
function LaserLib.WaveToHue(nW)
  local g_hue = DATA.WHUEMP -- Hue map settings
  local g_cnf = DATA.WHUECF -- Configuration
  local wav, hue = g_cnf.WAVE, g_cnf.HUES
  local WF, W1, W2 = g_cnf.FADE, wav[1], wav[2]
  local nW = math.max((tonumber(nW) or 0), 0)
  if(nW > W1) then -- Out of visible. Color fades for infrared
    return hue[1], math.max(math.Remap(nW, W1, W1+WF, 1, 0), 0) end
  if(nW < W2) then -- Out of visible. Color fades for ultraviolet
    return hue[2], math.max(math.Remap(nW, W2, W2-WF, 1, 0), 0) end
  for iD = 1, g_hue.Size do -- In visible. Find the region
    local key = g_hue[iD] -- Sequential key for the region
    local map = g_hue[key] -- Region configuration
    local w, h = map.W, map.H -- Region remap limits
    if(nW <= w[1] and nW >= w[2]) then
      return math.Remap(nW, w[1], w[2], h[1], h[2]), 1
    end -- Will most likely never ever happen
  end; return nil
end

--[[
 * Converts hue to beam wavelength using the wavelength map
 * nH > Hue of the input color wheel HSV
 * Returns: Wavelength mapped to a hue
]]
function LaserLib.HueToWave(nH)
  local g_hue = DATA.WHUEMP -- Hue map settings
  local g_cnf = DATA.WHUECF -- Configuration
  local wav, hue = g_cnf.WAVE, g_cnf.HUES
  local W1, W2 = wav[1], wav[2]
  local H1, H2 = hue[1], hue[2]
  local nH = math.max((tonumber(nH) or 0), 0)
  if(nH < hue[1]) then return wav[1] end
  if(nH > hue[2]) then return wav[2] end
  for iD = 1, g_hue.Size do
    local key = g_hue[iD]
    local map = g_hue[key]
    local w, h = map.W, map.H
    if(nH >= h[1] and nH <= h[2]) then
      return math.Remap(nH, h[1], h[2], w[1], w[2])
    end -- Will most likely never ever happen
  end; return nil
end

--[[
 * Remaps refraction index according to material sodium line
 * Returns the dynamic refraction index based on wavelength
 * This is mainly used for calculating component light dispersion
 * wave > Wavelength of the input beam traversing the medium
 * nidx > Refractive index for the sodium line according to the material
 * https://en.wikipedia.org/wiki/List_of_refractive_indices
 * http://hyperphysics.phy-astr.gsu.edu/hbase/geoopt/dispersion.html#c1
]]
function LaserLib.WaveToIndex(wave, nidx)
  local cnf, eps = DATA.WHUECF, DATA.ZEPS
  local mr, ms, fw = cnf.INDW, cnf.MARG, cnf.FADE
  local wm1, wm2 = cnf.WAVE[1]+fw, cnf.WAVE[2]-fw
  local s = math.max(math.Remap(cnf.SODD, wm1, wm2, mr[1], mr[2]), eps)
  local x = math.max(math.Remap(wave, wm1, wm2, mr[1], mr[2]), eps)
  local so = (-math.log(s) / ms) -- Sodium line index
  return (-math.log(x) / ms - so) + nidx
end

--[[
 * Converts beam wavelength to a color
 * This is mainly used for calculating component light dispersion
 * wave > Wavelength of the input beam traversing the medium
 * bobc > Return a color object instead of 4 numbers
 * https://en.wikipedia.org/wiki/HSL_and_HSV#/media/File:Hsl-hsv_models.svg
 * https://wiki.facepunch.com/gmod/Global.HSVToColor
]]
function LaserLib.WaveToColor(wave, bobc)
  local cmx, ctmp = DATA.CLMX, DATA.COTMP
  local hue, mrg = LaserLib.WaveToHue(wave)
  local hsv = HSVToColor(hue, 1, 1); hsv.a = (mrg * cmx)
  if(bobc) then -- Return the temporary color
    ctmp.r, ctmp.g = hsv.r, hsv.g
    ctmp.b, ctmp.a = hsv.b, hsv.a; return ctmp
  end; return hsv.r, hsv.g, hsv.b, hsv.a
end

function LaserLib.ColorToWave(...)
  local ctmp = DATA.COTMP
  local r, g, b, a = LaserLib.GetColorRGBA(...)
        ctmp.r, ctmp.g = r, g
        ctmp.b, ctmp.a = b, a
  local mh, ms, mv = ColorToHSV(ctmp)
  return LaserLib.HueToWave(mh)
end

--[[
 * Implements visible lights color calculation splits
 * tW > Color wavelengths placeholder. Specific or default
 * iN > Amount of beams to be allocated. Zero to clear automatically
 * nM > Margin to be compared for wavelength extraction
 * nS > HSV color space start wavelength hue in degrees ( RED )
 * nE > HSV color space end wavelength hue in degrees ( VIOLET )
 * wS > Start wavelength corresponding to nS or default
 * wE > End wavelength corresponding to nE or default
]]
function LaserLib.SetWaveArray(tW, iN, nM, nS, nE, wS, wE)
  local tW, cN = (tW or DATA.WDDAT)
  local iN = (iN or DATA.WDHUECNT:GetFloat())
        iN = math.max(math.floor(tonumber(iN) or 0), 0)
  local nM = (nM or DATA.WDRGBMAR:GetFloat())
        nM, cN = math.max(tonumber(nM) or 0), tW.Size
  if(iN <= 0) then if(cN) then table.Empty(tW) end; return nil end
  if(iN == (tonumber(cN) or 0)) then return tW end
  local g_wm, g_um = DATA.WHUECF.WAVE, DATA.WHUECF.HUES
  local nS, nE = (nS or g_um[1]), (nE or g_um[2])
  local wS, wE = (wS or g_wm[1]), (wE or g_wm[2])
  table.Empty(tW) -- Clears the data and prepare for the change
  tW.Size = iN    -- Amount of entries the decomposition has
  tW.Step = (wE - wS) / (iN - 1)  -- Hue adjustment step components
  tW.Marg = nM    -- Color compare margin for component check
  tW.HS, tW.HE = nS, nE -- HUE interval in degrees
  tW.WS, tW.WE = wS, wE -- Mapped wavelength interval
  tW.PC = 0       -- Power the function receives form the input color
  tW.PT = 0       -- Total power sum of every color component
  tW.PM = 0       -- Power multiplier converted scaled for comparison
  tW.PX = 0       -- Individual component power for non-white light part
  tW.PN = 0       -- Individual component power for white light part
  tW.IS = 0       -- Index start for the component extraction
  tW.IE = 0       -- Index end for the component extraction
  for iS = 0, (iN - 1) do -- On every step retrieve the delta
    local vW = wS + iS * tW.Step -- Calculate wavelength
    local vH, vM = LaserLib.WaveToHue(vW) -- Map wavelength to hue
    local vC = HSVToColor(vH, 1, 1) -- Produce and cache the RGBA color
    table.insert(tW, {C = vC, P = 0, H = vH, M = vM, W = vW, B = false})
  end; return tW
end

--[[
 * Splits a color to color components with intensity
 * Used the wavelength configuration stored in tW
 * cB > Color being split to component wavelengths
]]
function LaserLib.GetWaveArray(cB, ...)
  if(not cB) then return nil end
  local tW = LaserLib.SetWaveArray(...)
  if(not tW) then return nil end
  local comx, weco = DATA.CLMX, DATA.COTMP
  local coax = math.max(cB.r, cB.g, cB.b)
  local coan = math.min(cB.r, cB.g, cB.b)
  local marg = -tW.Marg; tW.PT = 0
  tW.IS, tW.IE = 1, tW.Size
  tW.PC = LaserLib.GetColorPower(cB)
  if(coan > 0 and coan < coax) then
    coax  = (coax - coan)
    tW.PN = (coan / comx)
    tW.PX = (coax / comx)
    tW.PM = (comx / coax)
    weco.r = tW.PM * (cB.r - coan)
    weco.g = tW.PM * (cB.g - coan)
    weco.b = tW.PM * (cB.b - coan)
  else
    tW.PM = (comx / coax)
    tW.PX, tW.PN = (coax / comx), 0
    weco.r = (tW.PM * cB.r)
    weco.g = (tW.PM * cB.g)
    weco.b = (tW.PM * cB.b)
  end
  for iH = 1, tW.Size do
    local wav = tW[iH]
    local mr = (weco.r - wav.C.r)
    local mg = (weco.g - wav.C.g)
    local mb = (weco.b - wav.C.b)
    wav.P, wav.B = 0, false
    if(mr >= marg and mg >= marg and mb >= marg) then
      -- Dominating component in the source color
      if(coan <= 0) then tW.IE = iH
        if(tW.IS == 0) then tW.IS = iH end
      end -- Calculate the start-end indices
      wav.P = tW.PX; wav.B = true
    end
    if(coan > 0) then -- Base white component
      if(wav.B) then -- Adjust the dominant component
        wav.P = wav.P + tW.PN -- Non white
      else -- Insert a gray component in the list
        wav.P = tW.PN -- White only power
      end -- Apply individual color power
    end -- Total power of all components
    tW.PT = tW.PT + wav.P -- Includes zeros
  end; return tW
end

--[[
 * This implements beam OOP with all its specifics
]]
local mtBeam = {} -- Object metatable for class methods
      mtBeam.__type  = "BeamData" -- Store class type here
      mtBeam.__trace = {} -- Temporary trace result to fill
      mtBeam.__index = mtBeam -- If not found in self search here
      -- Fast access to air and water refraction configuration
      mtBeam.__meair = {DATA.REFRACT["air"  ], "air"  } -- General air info
      mtBeam.__mewat = {DATA.REFRACT["water"], "water"} -- General water info
      mtBeam.__xcopy =  {   -- For pass-trough copy of current beam is needed
        ONLY = {  -- Beam copy ONLY the specified fields
          ["NvWidth" ] = true, -- Copy beam width
          ["NvDamage"] = true, -- Copy beam damage
          ["NvForce" ] = true, -- Copy beam force
          ["NvLength"] = true, -- Copy beam length
          ["BmWaveLn"] = true, -- Copy beam wavelength
          ["NvColor" ] = true, -- Copy beam color
          ["VrOrigin"] = true, -- Copy last trace origin
          ["VrDirect"] = true, -- Copy last trace direction
          ["BmTarget"] = true, -- Copy current trace data
          ["BoSource"] = true, -- Copy reference to external source
          ["BmSource"] = true -- Copy reference to current source
        }, -- Copy only the needed fields. Nothing else
        ASGN = { -- Uses direct assignment. Reference equals value
          ["BoSource"] = true, -- Copy external source as pointer
          ["BmSource"] = true  -- Copy current source as pointer
        }, -- Direct assignment of beam source entity
        COPY = { -- Use table.Copy to provide the data
          ["NvColor"]  = true, -- Copy current color
          ["BmTarget"] = true  -- Copy current trace data
        }
      } -- Configure how node data is being copied
function LaserLib.Beam(origin, direct, length)
  local self = {}; setmetatable(self, mtBeam)
  self.VrOrigin = Vector(origin) -- Create local copy for origin not to modify it
  self.VrDirect = Vector(direct) -- Copy direction and normalize when present
  self.BmLength = math.max(tonumber(length) or 0, 0) -- Initial start beam length
  if(self.BmLength == 0) then self.BmLength = self.VrDirect:Length() end -- Use direct
  self.VrDirect:Normalize() -- Ray is configured. Normalize the direction after transfer
  self.TsWater  = {P = Vector(), N = Vector()} -- Water surface storage specific
  self.TrMedium = {} -- Contains information for the mediums being traversed
  -- Trace data node points notation row for a given node ID
  --   [1] > Node location in 3D space position (vector)
  --   [2] > Node beam current width automatic (number)
  --   [3] > Node beam current damage automatic (number)
  --   [4] > Node beam current force automatic (number)
  --   [5] > Whenever to draw or not beam line (boolean)
  --   [6] > Color updated by various filters (color)
  self.BmHoleLn = math.max(DATA.BLHOLESG:GetFloat(), 0) -- Black hole curve interpolation
  self.NvFresne = math.max(DATA.MXFRESNE:GetInt(), 0) -- Allowed fresnel splits count
  self.IsHoleGv = false -- Is is currently affected by gravity wells
  self.NvHoleLn = 0 -- Trace length used in case of gravity wells
  self.TvPoints = {Size = 0} -- Create empty vertices array for the client
  self.BmTarget = {} -- Stores the trace result when the beam is run
  self.BmWaveLn = 0  -- Nonzero wavelength the beam is monochromatic with no dispersion
  self.BmBranch = {Size = 0} -- In case this beam is branched stores the branch objects
  self.NvDamage = 0 -- Initial current beam damage
  self.NvWidth  = 0 -- Initial current beam width
  self.NvForce  = 0 -- Initial current beam force
  self.DmRfract = 0 -- Diameter trace-back dimensions of the entity
  self.TrRfract = 0 -- Full length for traces not being bound by hit events
  self.BmTracew = 0 -- Make sure beam is zero width during the initial trace hit
  self.BmPoarzn = Vector() -- Beam polarization axis tracking. The orientation does not matter
  self.BmNoover = false -- Use the original entity material when no override is present
  self.BmDisper = false -- Enable decomposing upcoming beam to wavelengths
  self.BmFresne = false -- Enable fresnel effect interface reflection when refracting
  self.BrReflec = false -- The beam power decreases with every reflection
  self.BrRefrac = false -- The beam power decreases with every refraction
  self.IsTrace  = true  -- Library is still tracing the beam and calculating nodes
  self.StRfract = false -- Start tracing the beam inside a medium boundary
  self.TrFActor = false -- Trace filter was updated by actor and must be cleared
  self.NvIWorld = false -- Ignore world flag to make it hit the other side
  self.IsRfract = false -- The beam is refracting inside and entity or world solid
  self.NxRgnode = true  -- Enables adding a node to the direction change nodes stack
  self.NvMask   = MASK_ALL -- Trace mask. When not provided negative one is used
  self.NvCGroup = COLLISION_GROUP_NONE -- Collision group. Missing then COLLISION_GROUP_NONE
  self.RaLength = self.BmLength -- Range of the length. Just like wire ranger
  self.NvLength = self.BmLength -- The actual beam lengths subtracted after iterations
  return self
end

--[[
 * Validates the beam object
]]
function mtBeam:IsValid()
  if(not self.VrOrigin) then
    ErrorNoHaltWithStack("Origin missing!"); return false end
  if(not self.VrDirect) then
    ErrorNoHaltWithStack("Direction missing!");  return false end
  if(self.VrDirect:LengthSqr() == 0) then
    ErrorNoHaltWithStack("Direction is zero!"); return false end
  if(not self.BmLength) then
    ErrorNoHaltWithStack("Length missing!"); return false end
  if(self.BmLength <= 0) then
    ErrorNoHaltWithStack("Length invalid!");  return false end
  if(self.NvBounce == nil) then
    ErrorNoHaltWithStack("Bounces missing!"); return false end
  if(self.MxBounce == nil) then
    ErrorNoHaltWithStack("Max bounce missing!"); return false end
  if(not LaserLib.IsValid(self.BmSource)) then
    ErrorNoHaltWithStack("Source missing!"); return false end
  if(not LaserLib.IsValid(self.BoSource)) then
    ErrorNoHaltWithStack("Primary missing!"); return false end
  return true
end

--[[
 * Returns the decremented fresnel branches
 * bD > Decrement the count before returning it
]]
function mtBeam:GetFresnel(bD)
  if(bD) then self.NvFresne = (self.NvFresne - 1) end
  return self.NvFresne
end

--[[
 * Implements Schlick’s approximation
 * https://en.wikipedia.org/wiki/Fresnel_equations
 * Fresnel uses module N for refractive indices
 * Fixes negative index case infinite power
 * The signed indices are handled by Snell's law
 * Cosine must be in range [0-1] for 5-power
 * nS > Source medium refractive index
 * nD > Destination medium refractive index
 * nC > Incident ray angle cosine
]]
function mtBeam:GetRatioSchlick(nS, nD, nC)
  local nC = math.max(0, math.min(1, nC))
  local nS, nD = math.abs(nS), math.abs(nD)
  local nM, nP = (nS - nD), (nS + nD)
  if(nM == 0 or nP == 0) then return 0 end
  local nR = (nM / nP); nR = (nR * nR)
  if(nC > 1 - DATA.ZEPS) then return nR end
  local nF = (1 - nC); nF = (nF * nF * nF * nF * nF)
  return nR + (1 - nR) * nF
end

--[[
 * Implements a proper S/P polymerization rate
 * https://en.wikipedia.org/wiki/Fresnel_equations
 * Fresnel uses module N for refractive indices
 * Fixes negative index case infinite power
 * The signed indices are handled by Snell's law
 * Cosine must be in range [0-1] for 5-power
 * nS > Source medium refractive index
 * nD > Destination medium refractive index
 * nC > Incident ray angle cosine
 * Returns
 * [1] > The magnitude of the S polarized light
 * [2] > The magnitude of the P polarized light
]]
function mtBeam:GetRatioFresnel(nS, nD, nC)
  local nC = math.max(0, math.min(1, nC))
  local nS, nD = math.abs(nS), math.abs(nD)
  local nE, nR = (nS / nD), 0.5
  local nSo = nE * nE * (1 - nC * nC)
  if(nSo >= 1) then return nR, nR end
  local nCo = math.sqrt(1 - nSo)
  local nRS = (nS * nC - nD * nCo) /
              (nS * nC + nD * nCo)
  local nRP = (nD * nC - nS * nCo) /
              (nD * nC + nS * nCo)
  local nSS = (nRS * nRS) * nR
  local nSP = (nRP * nRP) * nR
  return nSS, nSP
end

--[[
 * Applies the polarization axis for S or P
 * vD > The incident vector direction
 * vN > The normal surface of the refraction
 * bP > Proceed to using the P-polarization
]]
function mtBeam:SetPolarize(vD, vN, bP)
  local vS = vD:Cross(vN); vS:Normalize()
  if(not bP) then self.BmPoarzn:Set(vS); return self end
  local vP = vS:Cross(vD); vP:Normalize()
  self.BmPoarzn:Set(vP); return self
end

--[[
 * Returns when there is polarization
 * direction tracking. Polarization is present
 * when its direction vector is not a zero vector
]]
function mtBeam:IsPolarize()
  return self.BmPoarzn:IsZero()
end

--[[
 * Returns a reference to the polarization vector
]]
function mtBeam:GetPolarize()
  local vP = self.BmPoarzn
  return (not vP:IsZero() and vP or nil)
end

--[[
 * Applies the fresnel count to the triggered beam
]]
function mtBeam:SetFresnel(nF)
  self.NvFresne = (tonumber(nF) or 0)
  return self
end

--[[
 * Returns the beam branch
 * nB > Branch index for the specific branch
        Otherwise gets the current beam branching
]]
function mtBeam:GetBranch(nB)
  local nB, pB = tonumber(nB), self.BmBranch
  if(not nB) then return pB end
  if(pB.Size <= 0) then return nil end
  return pB[nB] -- Index the desired branch
end

--[[
 * Pushes a beam as a branch
 * tB > Branch to push to the stack
]]
function mtBeam:SetBranch(oB)
  if(getmetatable(oB) ~= mtBeam) then return self end
  local pB = self.BmBranch -- Pointer to branches
  table.insert(pB, oB); pB.Size = (pB.Size + 1)
  return self
end

--[[
 * Returns the beam target
 * nT > Target index for the specific branch
        Otherwise gets the current beam target
]]
function mtBeam:GetTarget(nT)
  local nT = tonumber(nT)
  if(not nT) then return self.BmTarget end
  local pT = self:GetBranch(nT)
  if(not pT) then return nil end
  return pT.BmTarget
end

--[[
 * Returns the current beam wavelength
]]
function mtBeam:GetWavelength()
  return self.BmWaveLn
end

--[[
 * Updates the current beam wavelength
]]
function mtBeam:SetWavelength(nWav)
  self.BmWaveLn = math.max(0, (tonumber(nWav) or 0))
  return self
end

--[[
 * Returns the current beam flags
]]
function mtBeam:GetFgTexture()
  return self.BmNoover, self.BmDisper, self.BmFresne
end

--[[
 * Updates the current beam flags
]]
function mtBeam:SetFgTexture(bNov, bDsp, bFre)
  if(bNov ~= nil) then self.BmNoover = tobool(bNov) end -- No override material flag. Try to extract original material
  if(bDsp ~= nil) then self.BmDisper = tobool(bDsp) end -- Dispersion enable flag. Split white light to its components
  if(bFre ~= nil) then self.BmFresne = tobool(bFre) end -- Fresnel effect interface enable flag. Reflect from medium interface
  return self
end

--[[
 * Returns the current beam flags
]]
function mtBeam:GetFgDivert()
  return self.BrReflec, self.BrRefrac
end

--[[
 * Updates the current beam flags
]]
function mtBeam:SetFgDivert(bRfl, bRfr)
  if(bRfl ~= nil) then self.BrReflec = tobool(bRfl) end -- Reflection ratio flag. Reduce beam power when reflecting
  if(bRfr ~= nil) then self.BrRefrac = tobool(bRfr) end -- Refraction ratio flag. Reduce beam power when refracting
  return self
end

--[[
 * Returns the current beam force
]]
function mtBeam:GetForce()
  return self.NvForce
end

--[[
 * Updates the current beam force
]]
function mtBeam:SetForce(nF)
  self.NvForce = math.max(tonumber(nF) or 0, 0)
  return self
end

--[[
 * Returns the current beam damage
]]
function mtBeam:GetDamage()
  return self.NvDamage
end

--[[
 * Updates the current beam damage
]]
function mtBeam:SetDamage(nD)
  self.NvDamage = math.max(tonumber(nD) or 0, 0)
  return self
end

--[[
 * Returns the current beam width
]]
function mtBeam:GetWidth()
  return self.NvWidth
end

--[[
 * Updates the current beam width
]]
function mtBeam:SetWidth(nW)
  self.NvWidth  = math.max(tonumber(nW) or 0, 0)
  return self
end

--[[
 * Calculates the beam trigger power
]]
function mtBeam:GetPower()
  return LaserLib.GetPower(self.NvWidth, self.NvDamage)
end

--[[
 * Returns true if the beam is still visible
]]
function mtBeam:IsPower()
  return LaserLib.IsPower(self.NvWidth, self.NvDamage)
end

--[[
 * Forces max bounces count
 * bS > Original bounces otherwise current bounces
]]
function mtBeam:GetBounces(bS)
  if(bS) then
    return (self.NvBounce or self.MxBounce)
  else
    return (self.MxBounce or self.NvBounce)
  end
end

--[[
 * Forces max bounces count
 * iB > Maximum bounces used during run
]]
function mtBeam:SetBounces(iB)
  if(iB) then -- These is forced bounce count
    self.MxBounce = math.max(tonumber(iB) or 0, 0)
  else -- Use the global convar value
    self.MxBounce = DATA.MBOUNCES:GetInt()
  end -- Amount of bounces to control the loop
  self.NvBounce = self.MxBounce
  return self
end

--[[
 * Reads draw color from the beam object when needed
]]
function mtBeam:GetColorRGBA(bcol)
  local c = self.NvColor -- Else source color
  if(not c) then -- Allocate current color
    local src = self:GetSource()
    if(LaserLib.IsValid(src)) then
      c = src:GetBeamColorRGBA(true) -- Get the color
    else c = Color(255, 255, 255, 255) end -- White
    self.NvColor = c -- Ignore retrieving the color
  end -- No forced colors are present use source
  if(bcol) then return c end -- Return object
  return c.r, c.g, c.b, c.a -- Numbers
end

--[[
 * Cashes the currently used beam color when needed
]]
function mtBeam:SetColorRGBA(mr, mg, mb, ma)
  if(mr or mg or mb or ma) then
    local m, c = DATA.CLMX, nil -- Localize max
    if(self.NvColor) then c = self.NvColor
    else c = Color(0,0,0,0); self.NvColor = c end
    c.r, c.g, c.b, c.a = LaserLib.GetColorRGBA(mr, mg, mb, ma)
  end; return self -- We do not have input parameter
end

--[[
 * Returns the beam disperse decomposition color
 * The base color according to material selected
 * mco > Forced color value being used
]]
function mtBeam:GetColorBase(mco)
  local src, g_disperse = self.BoSource, DATA.DISPERSE
  if(not LaserLib.IsValid(src)) then return nil end
  local cov = g_disperse[src:GetInBeamMaterial()]
  if(not cov) then return nil end
  local g_cotmp, g_clmx = DATA.COTMP, DATA.CLMX
  local cor = (mco or self:GetColorRGBA(true))
  local r = ((cov[1] or 255) / g_clmx) * cor.r
  local g = ((cov[2] or 255) / g_clmx) * cor.g
  local b = ((cov[3] or 255) / g_clmx) * cor.b
  local a = ((cov[4] or 255) / g_clmx) * cor.a
  r, g, b, a = LaserLib.GetColorRGBA(r, g, b, a)
  g_cotmp.r, g_cotmp.g = r, g
  g_cotmp.b, g_cotmp.a = b, a
  return g_cotmp
end

--[[
 * Returns the beam current active source entity
 * bS > Original source otherwise the current source
]]
function mtBeam:GetSource(bS)
  if(bS) then
    return (self.BmSource or self.BoSource)
  else
    return (self.BoSource or self.BmSource)
  end
end

--[[
 * Updates the beam source according to the current entity
 * entity > Reference to the current entity
 * former > Reference to the source from last split
]]
function mtBeam:SetSource(base, ...)
  if(LaserLib.IsValid(base)) then
    self.BmSource = base end
  for idx, ent in pairs({...}) do
    if(LaserLib.IsPrimary(ent)) then
      self.BoSource = ent; break
    end -- Source is found. Store it
  end; return self -- No source is found
end

--[[
 * Returns the beam current active length
 * bS > Original length otherwise current length
]]
function mtBeam:GetLength(bS)
  if(bS) then
    return (self.BmLength or self.BoLength)
  else
    return (self.BoLength or self.BmLength)
  end
end

--[[
 * Makes the laser trace loop use pre-defined length
 * This is done so the next unit will know the
 * actual length when SIMO entities are used
 * nB > Base length according to this entity
 * nO > Origin length according to source
 * bS > Swap length priority
]]
function mtBeam:SetLength(nB, nO, bS)
  local nB = math.max(tonumber(nB) or 0, 0)
  if(nB > 0) then self.BmLength = nB end
  if(nO) then -- Assign source origin length
    local nO = math.max(tonumber(nO) or 0, 0)
    if(nO > 0) then self.BoLength = nO end
  end -- Range of the length. Just like wire ranger
  self.RaLength = self:GetLength(bS)
  -- The actual beam length subtracted after iterations
  self.NvLength = self:GetLength(bS)
end

--[[
 * Creates a beam snapshot copy
 * Snapshots have the same property as original
 * They represent dedicated beam copy at a time
 * tDs > Destination table when provided
 * tCn > Copy configuration or none
]]
function mtBeam:GetCopy(tDs, tCn)
  local cpBeam = (tDs or {})
  local cpConf = (tCn or self.__xcopy)
  local tO, tS = cpConf.ONLY, cpConf.SKIP
  local tC, tA = cpConf.COPY, cpConf.ASGN
  for nam, vsm in pairs(self) do
    if((not tO or (tO and tO[nam])) and
       (not tS or (tS and not tS[nam]))
    ) then -- Field is selected to be copied
      local typ = type(vsm) -- Read data type
      local fcn = DATA.COPYCV[typ] -- Create
      if(fcn) then -- Copy-conversion exists
        cpBeam[nam] = fcn(vsm) -- Copy-convert
      elseif(tA and tA[nam]) then
        cpBeam[nam] = vsm -- Assign enable for field
      elseif(tC and tC[nam]) then
        cpBeam[nam] = table.Copy(vsm) -- General copy table
      else -- Unhanded field. Report error to the user
        ErrorNoHaltWithStack("Mismatch ["..typ.."]["..nam.."]: "..tostring(vsm))
      end -- The snapshot is completed
  end; end; setmetatable(cpBeam, mtBeam); return cpBeam
end

--[[
 * Validates beam nodes
 * When not valid returns nil
 * Returns validated beam nodes
]]
function mtBeam:GetPoints()
  local tvp = self.TvPoints
  local szv = tvp.Size
  return tvp, szv
end

--[[
 * Clears all the data from the beam
]]
function mtBeam:Clear(key)
  if(key) then
    self[key] = nil
  else
    for k, v in pairs(self) do
      self[k] = nil end
  end; return self
end

--[[
 * Reads a water member
]]
function mtBeam:GetWater(key)
  local wat = self.TsWater
  return (key and wat[key] or wat)
end

--[[
 * Returns the desired node information
 * idx > Node index to be used. Defaults to node size
]]
function mtBeam:GetNode(idx)
  local tvp, siz = self:GetPoints()
  return idx and tvp[idx] or tvp[siz]
end

--[[
 * Passes some of the dedicated distance
]]
function mtBeam:Pass(extern, trace)
  local trace = (trace and trace or self.BmTarget)
  -- By default we are hitting something with fraction
  local decrm = (extern and extern or trace.LengthFR)
  -- We have to register that the beam has passed trough a medium
  self.NvLength = (self.NvLength - decrm)
  return self -- Coding effective API
end

--[[
 * Makes the beam skip the entity and continue traversing
 * Setups entity actor filter and applies the actor flag
]]
function mtBeam:SetActor(entity)
  self.TeFilter = entity -- Register the entity actor filter
  self.TrFActor = (entity ~= nil) -- Actor existence boolean
  return self -- Coding effective API
end

--[[
 * Issues a finish command to the traced laser beam
]]
function mtBeam:Bounce()
  -- We are neither hitting something nor still tracing or hit dedicated entity
  self.NvBounce = self.NvBounce - 1 -- Refresh medium pass trough information
  return self -- Coding effective API
end

--[[
 * Checks when water base medium is not activated
]]
function mtBeam:IsAir()
  return self:GetWater().N:IsZero()
end

--[[
 * Calculates dot product with beam direction and
 * the water surface and. Use to check when the
 * beam goes deep or tries to go up and out
 * Uses beam's direction when the parameter is missing
 * Returns various conditions for beam ray in water
 * nil      > Margin unavailable. No water surface
 * zero     > Ray glides on water surface
 * positive > Ray goes out of water
 * negative > Ray goes in the water
]]
function mtBeam:GetWaterDirect(dir)
  if(self:IsAir()) then return nil end
  local wat = self:GetWater()
  local dir = (dir or self.VrDirect)
  return dir:Dot(wat.N)
end

--[[
 * Checks whenever the given position is located
 * above or below the water surface defined
 * pos > World-space position to be checked
 * Uses beam's origin when the parameter is missing
 * Returns various conditions for point in water
 * nil      > Water surface is undefined
 * zero     > Point is on the water
 * positive > Point is above water
 * negative > Point is below water
]]
function mtBeam:GetWaterOrigin(pos)
  if(self:IsAir()) then return nil end
  local wat = self:GetWater()
  local org = Vector(pos or self.VrOrigin)
  org:Sub(wat.P); return org:Dot(wat.N)
end

--[[
 * Runs a ray trace to find the water surface
 * origin > Trace ray origin position
 * direct > Trace ray origin direction
 * length > External forced length being searched
]]
function mtBeam:SetWaterSurface(origin, direct, length, filter)
  local len = (tonumber(length) or DATA.TRWU)
  local dir = Vector(direct or DATA.VDRUP)
  local org = Vector(origin or self.VrOrigin)
  if(len <= 0) then len = dir:Length() end; dir:Normalize()
  local wat, tr = self:GetWater(), self:GetTrace(org, dir, len, filter, MASK_ALL)
  wat.P:Set(tr.Normal); wat.P:Mul(tr.FractionLeftSolid * len)
  wat.P:Add(org); wat.N:Set(dir); return self
end

--[[
 * Updates the water surface in the last iteration of entity refraction
 * Exit point is water and water is not registered. Register
 * Exit point is air and water surface is present. Clear water
 * vncon > Content enumerator value for current medium definition
]]
function mtBeam:UpdateWaterSurface(vncon)
  if(LaserLib.InBinary(vncon, CONTENTS_WATER)) then -- Point in the water
    if(self:IsAir()) then -- No water surface defined. Traverse to water
      self:SetWaterSurface()
      self.NvMask = MASK_SOLID -- Start traversing below the water
    end
  else -- Source engine returns that position is not water
    if(not self:IsAir()) then -- Water surface is available. Clear it
      self:ClearWater() -- Clear the water surface. Beam goes out
      self.NvMask = MASK_ALL -- Beam in the air must hit everything
    end -- Beam exits in air. The water surface mist be cleared
  end; return self
end

--[[
 * Clears the water surface normal
]]
function mtBeam:ClearWater()
  self:GetWater().N:Zero() -- Clear water flag
  return self -- Coding effective API
end

--[[
 * Checks the condition for the beam loop to terminate
 * Returns boolean when the beam must continue
]]
function mtBeam:IsFinish()
  return (not self.IsTrace or
              self.NvBounce <= 0 or
              self.NvLength <= 0)
end

--[[
 * Checks whenever the beam runs the first iteration
 * Returns boolean when the beam runs the first iteration
]]
function mtBeam:IsFirst()
  return (self.NvBounce == self.MxBounce)
end

--[[
 * Issues a finish command to the traced laser beam
 * arg > Empty default to false ( stop trace )
 *       Otherwise passes inverted argument
]]
function mtBeam:Finish(arg)
  self.IsTrace = ((arg ~= nil) and (not tobool(arg)) or false)
  return self -- Coding effective API
end

--[[
 * Nudges and adjusts the temporary vector
 * using the direction and origin with a margin
 * Returns the adjusted temporary
 * nM > Margin to adjust the temporary with
]]
function mtBeam:GetNudge(nM)
  local nM = (tonumber(nM) or DATA.NUGE)
  local vO = Vector(self.VrDirect); vO:Mul(nM)
  vO:Add(self.VrOrigin); return vO
end

--[[
 * Moves the start recursive beam origin away
 * so that the recursive beam can be run properly
 * vO > Base origin beam start location
 * vD > Base direction beam start location
 * nM > Margin amount to move along the ray
]]
function mtBeam:GetMove(vO, vD, nM)
  local nM = (tonumber(nM) or DATA.NUGE)
  local nL = (self.NvLength - nM) -- Stabilize
  local oD = (vD or self.VrDirect):GetNormalized()
  local oO = Vector(oD); oO:Mul(nM); oO:Add(vO)
  return oO, oD, nL
end

--[[
 * Checks for memory refraction start-refract
 * from the last medium stored in memory and
 * ignores the beam start entity. Checks when
 * the given position is inside the beam source
]]
function mtBeam:IsMemory(index, pos, ent)
  local cnm = (index ~= self.TrMedium.M[1][1])
  if(not pos) then return cnm end
  local src = (ent or self:GetSource())
  return (cnm and not LaserLib.InEntity(pos, src))
end

--[[
 * Registers a medium in the dedicated list
]]
function mtBeam:SetMedium(index, data, mkey, norm, opos)
  if(not index) then return self end
  local merum = self.TrMedium -- Localize beam mediums
  local info = merum[index] -- Index the desired medium by key
  if(info) then -- Entry is present for this cached medium
    info[1], info[2] = (data or info[1]), (mkey or info[2])
    info[3], info[4] = (norm or info[3]), (opos or info[4])
  else -- Entry for this cached medium is unavailable
    local meair = mtBeam.__meair; merum[index] = {}
    local info = merum[index] -- Index the desired medium by key
    info[1], info[2] = (data or meair[1]), (mkey or meair[2])
    info[3], info[4] = (norm or Vector()), (opos or Vector())
  end; return self
end

--[[
 * Updates medium data assigned to a given name
 * Functions using this assume that the name exists
 * name   > Medium name being updated ( mandatory )
 * medium > Reference to medium data ( mandatory )
 * key    > Medium key from the set
 * normal > Normal vector being used
]]
function mtBeam:SetMediumName(name, medium, key, normal, origin)
  local info = self.TrMedium[name]
  if(not info) then return self end
  if(key) then
    info[1] = medium -- Apply medium info
    info[2] = key    -- Apply medium key
  else
    info[1] = medium[1] -- Apply medium info
    info[2] = medium[2] -- Apply medium key
  end
  if(normal) then info[3]:Set(normal) end
  if(origin) then info[4]:Set(origin) end
  return self -- Coding effective API
end
--[[
 * Changes the source medium. Source is the medium that
 * surrounds all objects and acts line their environment
 * medium > Medium information ( mandatory )
 * key    > Registry key
]]
function mtBeam:SetMediumSours(medium, key)
  return self:SetMediumName("S", medium, key) -- Coding effective API
end

--[[
 * Changes the destination medium. Destination is the
 * medium that the beam continues its trajectory trough
 * medium > Medium information ( mandatory )
 * key    > Registry key
]]
function mtBeam:SetMediumDestn(medium, key)
  return self:SetMediumName("D", medium, key) -- Coding effective API
end

--[[
 * Changes the memory medium. Memory is the medium that
 * memorizes the last environment beam goes trough
 * medium > Medium information ( mandatory )
 * key    > Registry key
 * normal > Hit normal
]]
function mtBeam:SetMediumMemory(medium, key, normal)
  return self:SetMediumName("M", medium, key, normal) -- Coding effective API
end

--[[
 * Clears configuration parameters for trace medium
 * origin > Beam exit position
 * direct > Beam exit direction
]]
function mtBeam:Divert(origin, direct, reset)
  -- Apply origin and direction when beam exits the medium
  if(origin) then self.VrOrigin:Set(origin) end
  if(direct) then self.VrDirect:Set(direct) end
  -- Lower the refraction flag ( Not full internal reflection )
  if(reset) then
    self.BmTracew = 0 -- Use zero width beam traces
    self.NvIWorld = false -- Revert ignoring world
    self.IsRfract = false -- Has to stop refracting
    -- Restore the filter and hit world for tracing something else
    self.TeFilter = nil -- We prepare to hit something else anyway
    self.StRfract = false -- We are changing mediums and refraction is complete
  end; return self -- Coding effective API
end

--[[
 * Update trace length fractions and use it in the run method
 * trace > The trace result structure being expanded
 * Initial trace requested length for the current iteration
]]
function mtBeam:SetTraceLength(trace, length)
  local trace = (trace and trace or self.BmTarget)
  -- In this case the value of node register length is calculated
  trace.LengthBS = length -- Actual trace beam user requested length
  trace.LengthFR = length * trace.Fraction -- Length fraction in units
  trace.LengthLS = length * trace.FractionLeftSolid -- Length fraction LS
  trace.LengthDM = (self.DmRfract - trace.LengthFR) -- Refractive length
  trace.LengthNR = self.IsRfract and trace.LengthDM or trace.LengthFR
  return self -- Coding effective API
end

--[[
 * Updates the hit texture if the trace contents
 * mcont > Medium content entry matched to `REFRACT[ID]`
 * trace > Trace structure of the current iteration
 * Returns a flag when the trace is updated
]]
function mtBeam:SetRefractContent(mcont, trace)
  local g_refract = DATA.REFRACT
  local idx = LaserLib.GetContentsID(mcont)
  if(not idx) then return false end
  local nam = g_refract[idx]
  if(not nam) then return false end
  if(trace) then -- Force zero the fraction
    trace.Fraction = 0
    trace.Contents = mcont
    trace.HitTexture = nam
    trace.HitPos:Set(self.VrOrigin)
    self:SetTraceLength(trace, 0)
  end; self:SetMediumSours(g_refract[nam], nam)
  return true, idx, nam
end

--[[
 * Account for the trace width cube half diagonal
 * trace  > Trace result to be modified
 * length > Actual iteration beam length
]]
function mtBeam:SetTraceWidth(trace, length)
  if(trace and  -- Check if the trace is available
     trace.Hit and -- Trace must hit something
     self.IsRfract and -- Library must be refracting
     self.BmTracew and -- Beam width is available
     self.BmTracew > 0) then -- Beam width is present
    local nor = Vector(trace.HitNormal) -- Normal scale
    nor:Mul(-DATA.TRDGQ * self.BmTracew)trace.HitPos:Add(nor)
  end -- At this point we know exactly how long will the trace be
  self:SetTraceLength(trace, length)
  return trace, trace.Entity
end

--[[
 * Registers a node when beam traverses from medium [1] to medium [2]
 * origin > The node position to be registered
 * nbulen > Update the length according to the new node
 *   [number] > It is directly used for length
 *   [true]   > Update the node with distance
 *   [false]  > Completely ignore length updates
 * bedraw > Enable draw beam node on the CLIENT
 *          Use this for portals when skip gap is needed
]]
function mtBeam:RegisterNode(origin, nbulen, bedraw)
  local info, size = self:GetPoints() -- Reference to stack
  local node, width = Vector(origin), self.NvWidth
  local damage, force = self.NvDamage , self.NvForce
  local cnlen = math.max((tonumber(nbulen) or 0), 0)
  if(cnlen > 0) then -- Subtract the path trough the medium
    self:Pass(cnlen) -- Direct length
  else -- Read node stack size and use distance for travel
    if(size > 0 and nbulen) then -- Length is not provided
      local prev = info[size][1]  -- Relative to previous
      local vdir = Vector(node); vdir:Sub(prev)
      self:Pass(vdir:Length()) -- Slower but correct
    end -- Use the nodes and make sure previous exists
  end -- Register the new node to the stack
  if(self.NxRgnode) then -- Register the node in stack
    local row = {node, width, damage, force}
    table.insert(info, row); info.Size = (info.Size + 1)
    if(CLIENT) then -- Client must allocate draw color
      row[5] = ((bedraw or bedraw == nil) and true or false)
      if(info.Size == 1) then row[6] = {0,0,0,0}
        local ro, rc = self:GetColorRGBA(true), row[6]
        rc[1], rc[2], rc[3], rc[4] = ro.r, ro.g, ro.b, ro.a
      else row[6] = info[size][6] end -- Client only
    end
  else -- Skip registering this node and write the next one
    self.NxRgnode = true -- Mark the next node for insertion
  end; return self -- Coding effective API
end

--[[
 * Setups the beam power ratio when requested for the last
 * node on the stack. Applies power ratio and calculates
 * whenever the total beam is absorbed to be stopped
 * Returns node reference indexed internally and current power
 * rate   > The ratio to apply on the last node
]]
function mtBeam:SetPowerRatio(rate)
  local info, size = self:GetPoints() -- Localize stack
  local node = self:GetNode(size)     -- Index top element
  if(rate and size > 0) then -- There is sanity with adjusting
    self.NvDamage = rate * self.NvDamage
    self.NvForce  = rate * self.NvForce
    self.NvWidth  = rate * self.NvWidth
    -- Update the parameters used for drawing the beam trace
    node[2] = self.NvWidth -- Adjusts visuals for width
    node[3] = self.NvDamage -- Adjusts visuals for damage
    node[4] = self.NvForce -- Adjusts visuals for force
  end -- Check out power rating so the trace absorbed everything
  local power = LaserLib.GetPower(self.NvWidth, self.NvDamage)
  if(power < DATA.POWL) then self:Finish() end -- Absorbs remaining light
  return node, power -- It is indexed anyway then return it to the caller
end

--[[
 * Checks whenever the last node location
 * belongs on the laser beam and adjusts if not
]]
function mtBeam:IsNode()
  local nve = self.NvLength
  local rnn = math.Round(nve, DATA.RNDB)
  if(math.min(rnn, 0) >= 0) then return true end
  local set, siz = self:GetPoints() -- Set of nodes
  if(siz < 2) then return true end
  local nxt = set[siz][1]
  local dir = Vector(self.VrDirect)
  dir:Mul(nve); nxt:Add(dir)
  self.NvLength = 0; return false
end

--[[
 * Checks whenever the material is studio
 * Either **studio**, **displacement**, **empty**
 * Includes empty strings as well
]]
function mtBeam:IsMaterial(mat)
  if(not mat) then return false end
  if(mat == "") then return false end
  local g_mtc = DATA.IMAT
  local ms, me = mat:sub(1,1), mat:sub(-1,-1)
  return (ms ~= g_mtc and me ~= g_mtc)
end

--[[
 * Defines how the default material is filled when one is missing
 * Overrides material when `GetSurfaceData` fails to provide values
 * https://wiki.facepunch.com/gmod/Enums/SURF
 * https://wiki.facepunch.com/gmod/Structures/TraceResult
]]
function mtBeam:GetMaterialMiss(mat, trace)
  local mat = (mat or trace.HitTexture)
  local g_mat, g_srf = DATA.MATYPE, DATA.MATSRF
  if(not self:IsMaterial(mat)) then -- String is not material
    mat = g_mat[tostring(trace.MatType)] -- Material lookup
    if(not self:IsMaterial(mat)) then -- No valid material
      local sur = trace.SurfaceFlags -- Read surface flags
      for idx = 1, g_srf.Size do local v = g_srf[idx] -- Index
        -- Use surface assignment. Check surface binary
        mat = (LaserLib.InBinary(sur, v.Sur) and v.Nam or nil)
        -- Lowest indices are taken with priority
        if(self:IsMaterial(mat)) then return mat end
      end -- Check surface. when found exit
    end -- Material has not been fount via lookup
  end; return mat -- Material lookup
end

--[[
 * Auto fills the material using various methods
 * Uses the hit texture and overrides it in case if *
 * https://wiki.facepunch.com/gmod/util.GetSurfaceData
 * https://wiki.facepunch.com/gmod/Structures/TraceResult
]]
function mtBeam:GetMaterialAuto(trace)
  local mat, g_mat = trace.HitTexture, DATA.MATYPE
  if(not self:IsMaterial(mat)) then -- String is not material
    local sur = util.GetSurfaceData(trace.SurfaceProps)
    if(sur) then mat = (sur.name or g_mat[tostring(sur.material)])
      -- In case the surface data exists and returns invalid mat
      if(not self:IsMaterial(mat)) then -- String is not material
        mat = self:GetMaterialMiss(mat, trace) end -- Trigger miss
    else mat = self:GetMaterialMiss(mat, trace) end -- Material lookup
  end; return mat -- Return the override material
end

--[[
 * https://wiki.facepunch.com/gmod/Enums/MAT
 * Retrieves material override for a trace or use the default
 * Toggles material original selection when not available
 * When flag is disabled uses the material type for checking
 * The value must be available for client and server sides
 * trace > Reference to trace result structure
 * Returns: Material extracted from the entity on server and client
]]
function mtBeam:GetMaterialID(trace)
  if(not trace) then return nil end
  if(not trace.Hit) then return nil end
  if(trace.HitWorld) then -- Use trace material type
    -- Trace material type is unavailable. Use the surface
    return self:GetMaterialAuto(trace) -- Use auto fill
  else -- The trace is hitting a prop. Read the material
    local ent = trace.Entity -- Trace entity object
    if(not LaserLib.IsValid(ent)) then return nil end
    local mat = ent:GetMaterial() -- Entity may not have override
    if(not self:IsMaterial(mat)) then -- Empty then use the original material
      if(self.BmNoover and not LaserLib.IsCharacter(ent)) then mat = ent:GetMaterials()[1]
      else -- Option is disabled or a character is hit. Return the original surface
        mat = self:GetMaterialAuto(trace) -- Use surface type
      end -- Physics object has a single surface type related to model
    end; return mat
  end
end

--[[
 * Samples the medium ahead in given direction
 * This aims to hit a solids of the map or entities
 * On success will return the refraction surface entry
 * Must update custom special case `gmod_laser_refractor`
 * origin > Refraction medium boundary origin
 * direct > Refraction medium boundary surface direct
]]
function mtBeam:GetSolidMedium(origin, direct, filter)
  local tr = self:GetTrace(origin, direct, DATA.NUGE, filter)
  if(not (tr or tr.Hit)) then return nil end -- Nothing traces
  if(tr.Fraction > 0) then return nil end -- Has physical air gap
  local ent, mat = tr.Entity, self:GetMaterialID(tr)
  local refract, key = GetMaterialEntry(mat, DATA.REFRACT)
  if(LaserLib.IsValid(ent)) then
    if(ent:GetClass() == LaserLib.GetClass(12)) then
      if(not refract) then return nil end
      return ent:GetRefractInfo(refract), key
    else -- Return the initial key
      return refract, key -- Return texture behavior
    end -- Entity is valid being refactor or not
  else -- Return whatever is found for this material
    return refract, key -- Invalid entity
  end
end

--[[
 * Prepares the beam for the next general trace
 * This makes the hit-back entity from the other side
 * origin > Refraction medium boundary origin
 * direct > Refraction medium boundary surface direct
]]
function mtBeam:SetTraceNext(origin, direct)
  self.VrDirect:Set(direct)
  self.VrOrigin:Set(direct)
  self.VrOrigin:Mul(self.DmRfract)
  self.VrOrigin:Add(origin)
  self.VrDirect:Negate()
  return self -- Coding effective API
end

--[[
 * Requests a beam reflection
 * ratio > Reflection ratio value
 * trace > The current trace result
]]
function mtBeam:Reflect(trace, ratio)
  local trace = (trace and trace or self.BmTarget)
  local redir = LaserLib.GetReflected(self.VrDirect, trace.HitNormal)
  self.VrDirect:Set(redir); self.VrOrigin:Set(trace.HitPos)
  if(self.BrReflec) then self:SetPowerRatio(ratio) end
  return self -- Coding effective API
end

--[[
 * Returns the trace entity valid flag and class
 * Updates the actor exit flag when found
 * target > The entity being the target
]]
function mtBeam:GetActorID(target)
  -- If filter was a special actor and the clear flag is enabled
  -- Make sure to reset the filter if needed to enter actor again
  if(self.TrFActor) then self:SetActor() end -- Custom filter clear
  -- Filter is present and we have request to clear the value
  -- Validate trace target and extract its class if available
  local suc, cas = LaserLib.IsValid(target), nil -- Validate target
  if(suc) then cas = target:GetClass() end; return suc, cas
end

--[[
 * Performs library dedicated beam trace with custom configuration
 * Stores the result in a dedicated beam trace table output
 * This is internal class wrapper for running `TraceBeam`
 * origin > Trace origin.        Mandatory vector
 * direct > Trace direction.     Mandatory vector
 * length > Trace length.        Default `direction:Length()`
 * filter > Trace filter.        Directly assigned value
 * mask   > Trace hit mask.      Default `MASK_SOLID`
 * colgrp > Trace collide group. Default `COLLISION_GROUP_NONE`
 * iworld > Trace ignore world.  Default `false`
 * width  > Trace beam width.    Default `0`
]]
function mtBeam:GetTrace(origin, direct, length, filter, mask, colgrp, iworld, width)
  local origin, direct = (origin or self.VrOrigin), (direct or self.VrDirect)
  return TraceBeam(origin, direct, length, filter, mask, colgrp, iworld, width, mtBeam.__trace)
end

--[[
 * Performs library dedicated beam trace. Runs a
 * CAP trace. When it fails runs a general trace
 * result > Trace output destination table as standard config
]]
function mtBeam:Trace(result)
  local destin, tr, ta = (result or self.BmTarget), nil, nil
  local length = (self.IsHoleGv and self.NvHoleLn or self.NvLength)
        length = (self.IsRfract and self.TrRfract or length)
  if(not self.IsRfract) then -- CAP trace is not needed when we are refracting
    tr = TraceCAP(self.VrOrigin, self.VrDirect, length, self.TeFilter)
    if(tr) then -- Return CAP currently hit and fill up destination
      if(destin) then -- Merge CAP result into the beam result
        tr, ta = self:SetTraceWidth(table.Merge(destin, tr), length)
      else tr, ta = self:SetTraceWidth(tr, length) end
      return tr, ta -- Return what has been provided by CAP
    end -- Traces done by CAP did not register anything
  end -- When the trace is not specific CAP entity continue
  tr, ta = self:SetTraceWidth(TraceBeam( -- Otherwise use the standard trace
    self.VrOrigin, self.VrDirect, length       , self.TeFilter,
    self.NvMask  , self.NvCGroup, self.NvIWorld, self.BmTracew, destin), length)
  return tr, ta
end

--[[
 * Calculates where the beam exits from the source
 * origin  > Beam origin location vector
 * direct  > Beam ray direction vector
 * target  > Entity target being checked
 * util.IntersectRayWithOBB
]]
function mtBeam:SetTraceExit()
  if(self.BmRecuLS > 0) then return self end
  local ent, len = self:GetSource(), self:GetLength()
  local mib, mab = ent:OBBMins(), ent:OBBMaxs()
  local anb, psb = ent:GetAngles(), ent:GetPos()
  local org = Vector(self.VrOrigin)
  local dir = Vector(self.VrDirect); dir:Mul(len)
  local rox = util.IntersectRayWithOBB(org, dir, psb, anb, mib, mab)
  if(not rox) then return self end
  local ren = (DATA.BRAD * ent:BoundingRadius())
  local nor = dir:GetNormalized(); nor:Mul(ren)
  rox:Add(nor); nor:Negate(); nor:Normalize(); nor:Mul(ren * DATA.ERAD)
  local roe = util.IntersectRayWithOBB(rox, nor, psb, anb, mib, mab)
  if(not roe) then return self end; self.VrOrigin:Set(roe)
  self:RegisterNode(roe, false, true); return self
end

--[[
 * Prepares the laser beam structure for entity refraction
 * origin  > New beam origin location vector
 * direct  > New beam ray direction vector
 * target  > New entity target being switched
 * refract > Refraction descriptor entry
 * key     > Refraction descriptor key
]]
function mtBeam:SetRefractEntity(origin, direct, target, refract, key)
  -- Register destination medium and raise calculate refraction flag
  if(refract) then self:SetMediumDestn(refract, key) end -- Change medium boundary
  -- Get the trace ready to check the other side and point and register the location
  self.DmRfract = (DATA.BRAD * target:BoundingRadius()) -- Diameter with a bit of margin
  if(direct) then self.VrDirect:Set(direct) end -- Forced direction available
  self.VrOrigin:Set(self.VrDirect)
  self.VrOrigin:Mul(self.DmRfract)
  self.VrOrigin:Add(origin)
  self.VrDirect:Negate()
  -- Must hit only this entity otherwise it is invalid
  self.TeFilter = function(ent) return (ent == target) end
  self.NvIWorld = true -- We are interested only in the refraction entity
  self.IsRfract = true -- Raise the bounce off refract flag
  self.BmTracew = DATA.TRWD -- Increase the beam width for back track
  self.TrRfract = (DATA.ERAD * self.DmRfract) -- Scale again to make it hit
  return self -- Coding effective API
end

--[[
 * Handles refraction of water to air
 * Diverts the beam from water to air at the boundary
 * point when water flag is triggered and hit position is
 * outside the water surface.
]]
function mtBeam:RefractWaterAir()
  -- When beam started inside the water and hit outside the water
  local org, dir, wat = self.VrOrigin, self.VrDirect, self:GetWater()
  -- This can be called then beam goes out of the water
  -- and will ensure no overhead traces will be needed.
  local vwa = util.IntersectRayWithPlane(org, dir, wat.P, wat.N)
  -- Water-air intersection point is stored in `vwa`
  -- The intersection point will never be empty in this case
  local mewat, meair = mtBeam.__mewat, mtBeam.__meair
  -- Registering the node cannot be done with direct subtraction
  self:RegisterNode(vwa, true)
  local vdir, bnex = self:Refract(vwa, dir, wat.N, mewat[1][1], meair[1][1])
  if(bnex) then
    self.NvMask = MASK_ALL -- We change the medium to air
    self:ClearWater() -- Set water normal flag to zero
    self:SetMediumSours(meair) -- Switch to air medium
    self:Divert(vwa, vdir, true) -- Divert and reset laser beam
  else -- Divert the beam in case of going out reset medium
    self.NvMask = MASK_SOLID -- We stay in the water and hit stuff
    self:Divert(vwa, vdir) -- Divert only do not reset beam
  end -- Apply power ratio when requested
  if(self.BrRefrac) then self:SetPowerRatio(mewat[1][2]) end
  return self -- Coding effective API
end

--[[
 * Configures and activates the water refraction surface
 * The beam may start in the water or hit it and switch
 * mekey > Key indication for medium type found in the water
 * mecon > Medium contents found in initial iteration
 * trace > Trace result structure output being used
]]
function mtBeam:SetSurfaceWorld(mekey, mecon, trace)
  local wat, mewat = self:GetWater(), mtBeam.__mewat
  local vae, air = LaserLib.InBinary(mecon, CONTENTS_WATER), self:IsAir()
  if(not vae and mekey) then vae = mekey:find(mewat[2], 1, true) end
  if(self.StRfract) then
    if(vae and air) then -- Water is not yet registered for transition
      self:SetWaterSurface() -- Register the water surface
      self.NvMask = MASK_SOLID -- We stay in the water and hit stuff
    else -- Refract type is not water so reset the configuration
      self:ClearWater() -- Clear the water indicator normal vector
    end -- Water refraction configuration is done
  else -- Refract type not water then setup
    if(vae and air) then -- Water is not yet registered for transition
      self.NvMask = MASK_SOLID -- We stay in the water and hit stuff
      if(trace) then
        wat.P:Set(trace.HitPos) -- Memorize the surface position
        wat.N:Set(trace.HitNormal) -- Memorize the surface normal
      else -- Will most likely never happen but still possible
        self:SetWaterSurface() -- Register the water surface
      end
    else -- Refract type is not water so reset the configuration
      self:ClearWater() -- Clear the water indicator normal vector
    end -- Water refraction configuration is done
  end; return self -- Coding effective API
end

--[[
 * Setups the class for world and water refraction
]]
function mtBeam:SetRefractWorld(refract, key)
  -- Register destination medium and raise calculate refraction flag
  if(refract) then self:SetMediumDestn(refract, key) end -- Change medium
  -- Subtract traced length from total length because we have hit something
  self.TrRfract = self.NvLength -- Remaining length in refract mode
  -- Separate control for water and non-water
  if(self:IsAir()) then -- There is no water surface registered
    self.IsRfract = true -- Beam is inside another non water solid
    self.NvIWorld = false -- World transparent objects do not need world ignore
    self.NvMask = MASK_ALL -- Beam did not traverse into water
    self.BmTracew = DATA.TRWD -- Increase the beam width for back track
    -- Apply world-only filter for refraction exit the location
    self.TeFilter = DATA.FILTW -- Function that filters hit world only
  else -- Filter solids so they can be hit inside water medium
    local merum = self.TrMedium -- Localize beam mediums
    self.IsRfract = false -- Beam is inside water. Do not force refract
    self.NvIWorld = false -- Water refraction does not need world ignore
    self.NvMask = MASK_SOLID -- Aim to hit solid props within the water
    -- Clear the personal filter so we can hit models in the water
    -- We also must pass the primary iteration entity for custom beam offsets
    -- When beam starts inside the a laser prop with custom offsets must skip it
    self.TeFilter = (self:IsFirst() and self.BmSource or nil)
    merum.S[1], merum.D[1] = merum.D[1], merum.S[1] -- Refractive index
    merum.S[2], merum.D[2] = merum.D[2], merum.S[2] -- Reduction ratio
  end
end

--[[
 * Checks when another medium is present on exit
 * When present transfers the beam to the new medium
 * origin > Origin position to be checked ( not mandatory )
 * direct > Ray direction vector override ( not mandatory )
 * normal > Normal vector of the refraction surface
 * target > Entity being the current beam target
]]
function mtBeam:IsTraverse(origin, direct, normal, target)
  local org = Vector(origin or self.VrOrigin)
  local dir = Vector(direct or self.VrDirect)
  local refract = self:GetSolidMedium(org, dir, target)
  if(not refract) then return false end
  local merum = self.TrMedium -- Localize beam mediums
  -- Refract the hell out of this requested beam with entity destination
  local vdir, bnex, bsam = self:Refract(org, dir,
                 normal, merum.D[1][1], refract[1])
  if(bnex) then
    self.IsRfract, self.StRfract = false, true -- Force start-refract
    self:Divert(org, nil, true) -- The beam did not traverse mediums
    self:SetMediumMemory(merum.D, nil, normal)
    if(self.BrRefrac and not bsam) then self:SetPowerRatio(refract[2]) end
  else -- Get the trace ready to check the other side and register the location
    self:SetTraceNext(org, vdir) -- The beam did not traverse mediums
    if(self.BrRefrac and not bsam) then self:SetPowerRatio(merum.D[1][2]) end
  end; return true -- Apply power ratio when requested
end

--[[
 * This does some logic on the start entity
 * Preforms some logic to calculate the filter
 * entity > Entity we intend the start the beam from
]]
function mtBeam:SourceFilter(entity, ...)
  local entity = (entity or self.BmSource)
  if(not LaserLib.IsValid(entity)) then return self end
  -- Make sure the initial laser source is skipped
  if(entity:IsPlayer()) then local eGun = entity:GetActiveWeapon()
    self.BmSource, self.TeFilter = eGun, {entity, eGun, ...}
  elseif(entity:IsWeapon()) then local ePly = entity:GetOwner()
    self.BmSource, self.TeFilter = entity, {entity, ePly, ...}
  else -- Switch the filter according to the weapon the player is holding
    if(self.BmRecuLS > 0) then -- The beam has already left the source
      self.BmSource, self.TeFilter = entity, {...} -- The beam is triggered recursively
    else -- This is the root of the beam tree. No recursive stages are present
      self.BmSource, self.TeFilter = entity, {entity, ...} -- We are exiting the source
    end -- The filter must be set properly so the reflected beam will not pass trough source
  end; return self
end

--[[
 * This does post-update and registers beam sources
 * Preforms some logic to calculate the filter
 * trace > Trace result after the last iteration
]]
function mtBeam:UpdateSource(trace)
  local trace = (trace and trace or self.BmTarget)
  local sorce, target = self.BmSource, trace.Entity
  local recur, vatarg = self.BmRecuLS, LaserLib.IsValid(target)
  -- Calculates the range as beam distance traveled
  if(trace.Hit) then -- Update ranger and reports
    if(recur == 0) then -- Recurse surface stage
      -- The build-in ranger is present only for base stage
      local leng = self.NvLength -- Indexing length
      local rang = self.RaLength -- Indexing ranger
      if(rang > leng) then -- Can we decrement
        self.RaLength = (rang - leng) -- Do it
      end -- Decrease the ranger with what is left
    end -- Update the current beam source hit report
    if(sorce.SetHitReport) then -- Less hit reports
      sorce:SetHitReport(self) -- What we just hit
    end -- Register us to the target sources table
  end -- Register a report only is something is hit
  if(recur == 0) then -- Recurse surface stage
    -- In case hit reports trim is enabled. Trim array
    if(sorce.SetHitReportMax) then -- Trim entries
      sorce:SetHitReportMax(true) -- Use entity trim
    end -- Keep the hit reports array tidy. Remove stuff
  end -- We need to apply the top index hit reports count
  if(vatarg and target.RegisterSource) then
    -- Register the beam initial entity to target sources
    target:RegisterSource(sorce) -- Register target in sources
  end; return self -- Coding effective API
end

--[[
 * This calculates the primary refraction info when we change boundary
 * index > Refraction index for the new medium boundary
 * trace > Trace result structure of the current trace beam
]]
function mtBeam:GetBoundaryEntity(index, trace)
  local bnex, bsam, vdir -- Refraction entity direction and reflection
  local trace = (trace and trace or self.BmTarget) -- Trace reference
  local dir, merum = self.VrDirect, self.TrMedium -- Localize medium
  local org = (trace and trace.HitPos or self.VrOrigin)
  -- Call refraction cases and prepare to trace-back
  if(self.StRfract) then -- Bounces were decremented so move it up
    if(self:IsFirst()) then
      vdir, bnex = Vector(dir), true -- Node starts inside solid
    else -- When two props are stuck save the middle boundary and traverse
      -- When the traverse mediums is different and node is not inside a laser
      if(self:IsMemory(index)) then
        vdir, bnex, bsam = self:Refract(org, dir, merum.M[3], merum.M[1][1], index)
        -- Do not waste game ticks to refract the same refraction ratio
      else -- When there is no medium refractive index traverse change
        vdir, bsam = Vector(dir), true -- Keep the last beam direction
      end -- Finish start-refraction for current iteration
    end -- Marking the fraction being zero and refracting from the last entity
    self.StRfract = false -- Make sure to disable the flag again
  else -- Otherwise do a normal water-entity-air refraction
    vdir, bnex, bsam = self:Refract(org, dir, trace.HitNormal, merum.S[1][1], index)
  end
  return bnex, bsam, vdir
end

--[[
 * Handles black hole gravity field effects
 * Generally light path being bend by heavy objects
 * Black holes. Treat them as direction vector deviation
 * In case of refraction. The gravity direction is unaffected
]]
function mtBeam:ApplyGravity()
  if(self.IsRfract) then return self end
  local holn = self.BmHoleLn
  if(holn <= 0) then return self end
  local vgrv, ngrv, xgrv = nil, nil, nil
  local g_blhole, g_rnd = DATA.BLHOLE, DATA.RNBH
  local vrOrg, vrDir = self.VrOrigin, self.VrDirect
  for case, info in pairs(g_blhole) do
    local fC, fR = info.GetCenter, info.GetRadius
    local fA, tR = info.GetAffect, info.Registry
    for hole, bool in pairs(tR) do
      if(LaserLib.IsValid(hole)) then
        local cen, rao = fC(hole), fR(hole)
        local nF, nB = util.IntersectRayWithSphere(vrOrg, vrDir, cen, rao)
        if(nF and nB) then -- Ray intersects with gravity well
          local rF, rB = math.Round(nF, g_rnd), math.Round(nB, g_rnd)
          if(rF > 0 and rB > 0) then -- Ray will enter a gravity well
            -- The beam entry point is at `nF` fraction relative to the origin
            ngrv = (ngrv and math.min(ngrv, nF) or nF)
          elseif(rF < 0 and rB < 0) then -- Ray is outside this black hole
            -- Beam has already exited the well
            xgrv = (xgrv and math.max(xgrv, nF) or nF)
          elseif(rF <= 0 and rB >= 0) then -- Ray starts inside a well
            -- Start to amend the trace vrDirection instantly towards the well
            if(not vgrv) then vgrv = Vector() end
            vgrv:Add(fA(hole, cen, rao, vrOrg, holn))
            self.IsHoleGv = true
            self.NvHoleLn = holn
          end
        end
      else tR[hole] = nil end
    end
  end -- Segment is in the gravity well
  if(vgrv) then
    vrDir:Add(vgrv); return self
  end -- Segment enters a gravity well
  if(ngrv) then
    if(self.NvLength > ngrv) then
      self.IsHoleGv, self.NvHoleLn = true, ngrv
    else self.IsHoleGv = false end; return self
  end -- Segment exits a gravity well
  if(xgrv) then
    self.IsHoleGv = false
    return self
  end -- Gravity was accumulated
  return self
end

--[[
 * This traps the beam by following the trace
 * You can mark trace view points as visible
 * sours > Override for laser unit entity `self`
 * imatr > Reference to a beam material object
]]
function mtBeam:Draw(sours, imatr)
  if(SERVER) then return self end
  local tvpnt, szv = self:GetPoints()
  if(szv <= 0) then return self end
  -- Update rendering boundaries
  local sours = (sours or self.BmSource)
  local bmin, bmax = sours:GetRenderBounds()
        bmin:Set(sours:LocalToWorld(bmin))
        bmax:Set(sours:LocalToWorld(bmax))
  -- Extend render bounds with player view
  local vuser = LaserLib.GetPlayerView(20)
  LaserLib.UpdateBounds(bmin, bmax, vuser)
  -- Extend render bounds with entity OBB
  local omin = sours:LocalToWorld(sours:OBBMins())
  local omax = sours:LocalToWorld(sours:OBBMaxs())
  LaserLib.UpdateBounds(bmin, bmax, omin)
  -- Extend render bounds with the first node
  local from = tvpnt[1][1] -- Beam start
  LaserLib.UpdateBounds(bmin, bmax, from)
  -- Adjust the render bounds with world-space coordinates
  sours:SetRenderBoundsWS(bmin, bmax) -- World space is faster
  -- Material must be cached and updated with left click setup
  if(imatr) then render.SetMaterial(imatr) end
  local spd = DATA.DRWBMSPD:GetFloat()
  -- Allocate references for branches and color
  local tbran, g_draw = self:GetBranch(), DATA.COTMP
  -- Draw the beam sequentially being faster
  for idx = 2, szv do
    local new = tvpnt[idx]
    local org = tvpnt[idx - 1]
    local ntx, otx = new[1], org[1] -- Read origin
    -- Make sure the coordinates are converted to world ones
    LaserLib.UpdateBounds(bmin, bmax, ntx)
    -- When we need to draw the beam with rendering library
    if(org[5]) then cup = org[6] -- Beam segment color
      g_draw.r, g_draw.g = cup[1], cup[2] -- Red green
      g_draw.b, g_draw.a = cup[3], cup[4] -- Blue alpha
      local wdt = LaserLib.GetWidth(org[2]) -- Start width
      local dtm, len = (spd * CurTime()), ntx:Distance(otx)
      render.DrawBeam(otx, ntx, wdt, dtm + len / 16, dtm, g_draw)
    end -- Draw the actual beam texture
  end -- Adjust the render bounds with world-space coordinates
  sours:SetRenderBoundsWS(bmin, bmax)
  if(tbran.Size > 0) then
    for idx = 1, tbran.Size do
      tbran[idx]:Draw(sours, imatr) end
  end; return self
end

--[[
 * This is actually faster than stuffing all the beams
 * information for every laser in a dedicated table and
 * draw the table elements one by one at once.
 * sours > Entity keeping the beam effects internals
 * endrw > Draw enabled flag from beam sources
]]
function mtBeam:DrawEffect(sours, endrw)
  if(SERVER) then return self end
  local tbran = self:GetBranch()
  local trace = self:GetTarget()
  local sours = (sours or self:GetSource())
  if(tbran.Size > 0) then -- Draw children eff
    for idx = 1, tbran.Size do -- Every branch
      tbran[idx]:DrawEffect(sours, endrw) end
  end -- Should the effect be drawn right now
  if(not endrw) then return self end
  if(not trace) then return self end
  if(not trace.Hit) then return self end
  if(trace.HitSky) then return self end
  if(trace.NoEffect) then return self end
  if(not sours.isEffect) then return self end
  -- Drawing effects is enabled. Time to draw
  local ent, eff = trace.Entity, sours.dtEffect
  if(LaserLib.IsUnit(ent)) then return self end
  if(not eff) then -- Allocate effect data
    eff = EffectData() -- Create effect data
    sours.dtEffect = eff -- Store it in the source
  end -- Effect data is present. Draw the effects
  eff:SetStart(trace.HitPos)
  eff:SetOrigin(trace.HitPos)
  eff:SetNormal(trace.HitNormal)
  util.Effect("AR2Impact", eff)
  -- Draw particle effects
  if(self.NvDamage <= 0) then return self end
  if(ent:IsPlayer() or ent:IsNPC()) then
    util.Effect("BloodImpact", eff)
  else
    local dmr = DATA.MXBMDAMG:GetFloat()
    local mul = (self.NvDamage / dmr)
    local dir = LaserLib.GetReflected(self.VrDirect,
                                      trace.HitNormal)
    eff:SetNormal(dir)
    eff:SetScale(0.5)
    eff:SetRadius(10 * mul)
    eff:SetMagnitude(3 * mul)
    util.Effect("Sparks", eff)
  end; return self
end

--[[
 * Function handler for calculating SISO actor routines
 * These are specific handlers for specific classes
 * having single input beam and single output beam
 * beam  > Reference to laser beam class
]]
DATA.ACTORS = {
  ["event_horizon"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent, src = trace.Entity, beam:GetSource()
    local pob, dir, eff = trace.HitPos, beam.VrDirect, src.isEffect
    local out = LaserLib.GetBeamExit(ent, ent.Target)
    if(out == ent) then return end -- We need to go somewhere
    if(not LaserLib.IsValid(out)) then return end
    local node = beam:GetNode(); node[5] = false -- Skip node
    -- Leave networking to CAP. Invalid target. Stop
    local pot, dit = ent:GetTeleportedVector(pob, dir)
    if(SERVER and ent:IsOpen() and eff) then -- Library effect flag
      ent:EnterEffect(pob, beam.NvWidth) -- Enter effect
      out:EnterEffect(pot, beam.NvWidth) -- Exit effect
    end -- Stargate ( CAP ) requires little nudge in the origin vector
    beam.VrOrigin:Set(pot); beam.VrDirect:Set(dit)
    -- Otherwise the trace will get stick and will hit again
    beam:RegisterNode(beam.VrOrigin, false, true)
    beam:SetActor(out); beam:Finish(false)
  end,
  ["gmod_laser_portal"] = function(beam)
    local trace = beam:GetTarget()    -- Trace target
    local ent = trace.Entity          -- Trace entity
    local norm = ent:GetNormalLocal() -- Normal vector
    if(not ent:GetHitPower(norm, trace, nil, nil, true)) then return end
    local idx = (tonumber(ent:GetEntityExitID()) or 0)
    if(idx <= 0) then return end -- No output ID chosen
    local out = ent:GetActiveExit(idx) -- Validate output entity
    if(not out) then return end -- No output ID. Missing entity
    local node = beam:GetNode(); node[5] = false -- Skip node
    local bnr = (norm:LengthSqr() > 0) -- When the model is flat
    local mir = ent:GetMirrorExitPos()
    local pos, dir = trace.HitPos, beam.VrDirect
    local nps, ndr = LaserLib.GetBeamPortal(ent, out, pos, dir,
      function(ppos)
        if(bnr) then
          if(mir) then
            local v, a = ent:ToCustomUCS(ppos)
            v.y = -v.y; ppos:Set(v); ppos:Rotate(a)
          else
            local v, a = ent:ToCustomUCS(ppos)
            ppos:Set(v); ppos:Rotate(a)
          end
        end
      end,
      function(pdir)
        if(bnr) then
          if(ent:GetReflectExitDir()) then
            local trn, wmr = Vector(trace.HitNormal), DATA.WLMR
            trn:Mul(wmr); trn:Add(ent:GetPos())
            trn:Set(ent:WorldToLocal(trn)); trn:Div(wmr)
            pdir:Set(LaserLib.GetReflected(pdir, trn))
          else
            local v, a = ent:ToCustomUCS(pdir)
            v.x = -v.x; v.y = -v.y
            pdir:Set(v); pdir:Rotate(a)
          end
        end
      end)
    beam.VrOrigin:Set(nps); beam.VrDirect:Set(ndr)
    beam:RegisterNode(beam.VrOrigin, false, true)
    beam:SetActor(out)
    beam:Finish(false) -- Output model is validated. Continue
  end,
  ["prop_portal"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent = trace.Entity       -- Trace entity
    if(not ent:IsLinked()) then return end -- No linked pair
    local opr = (SERVER and ent:FindOpenPair() or nil)
    local out = LaserLib.GetBeamExit(ent, opr)
    if(out == ent) then return end -- We need to go somewhere
    if(not LaserLib.IsValid(out)) then return end
    local dir, pos = beam.VrDirect, trace.HitPos
    local mav, vsm = LaserLib.GetMarginPortal(ent, pos, dir)
    beam:RegisterNode(mav, false, false)
    local nps, ndr = LaserLib.GetBeamPortal(ent, out, pos, dir)
    beam:RegisterNode(nps); nps:Add(vsm * ndr)
    beam.VrOrigin:Set(nps); beam.VrDirect:Set(ndr)
    beam:RegisterNode(nps)
    beam:SetActor(out)
    beam:Finish(false) -- Output portal is validated. Continue
  end,
  ["gmod_laser_dimmer"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent = trace.Entity -- Retrieve class trace entity
    local norm, bmln = ent:GetHitNormal(), ent:GetLinearMapping()
    local bdot, mdot = ent:GetHitPower(norm, trace, beam, bmln)
    if(trace and trace.Hit and bdot) then
      beam:Finish(false) -- Beam hits correct surface. Continue
      local vdot = (ent:GetBeamReplicate() and 1 or mdot)
      local node = beam:SetPowerRatio(vdot) -- May absorb
      beam.VrOrigin:Set(trace.HitPos)
      beam:SetActor(ent) -- Makes beam pass the unit
    end
  end,
  ["seamless_portal"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent, out = trace.Entity
    local out = ent:GetExitPortal() -- Retrieve open pair
    if(not LaserLib.IsValid(out)) then return end
    local esz, osz = ent:GetSize(), out:GetSize()
    local szx = (osz.x / esz.x)
    local szy = (osz.y / esz.y)
    local szz = (osz.z / esz.z)
    local pos, dir = trace.HitPos, beam.VrDirect
    local mav, vsm = LaserLib.GetMarginPortal(ent, pos, dir, trace.HitNormal)
    beam:RegisterNode(mav, false, false)
    local nps, ndr = LaserLib.GetBeamPortal(ent, out, pos, dir,
      function(vpos)
          vpos.x =  vpos.x * szx
          vpos.y = -vpos.y * szy
          vpos.z =  vpos.z * szz
      end,
      function(vdir)
        vdir.y = -vdir.y
        vdir.z = -vdir.z
      end)
    beam:RegisterNode(nps); nps:Add(vsm * ndr)
    beam.VrOrigin:Set(nps); beam.VrDirect:Set(ndr)
    beam:RegisterNode(nps)
    beam:SetActor(out) -- Makes beam pass the unit
    beam:Finish(false) -- Output portal is validated. Continue
  end,
  ["gmod_laser_research"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent = trace.Entity -- Retrieve class trace entity
    local norm = ent:GetHitNormal()
    local bdot = ent:GetHitPower(norm, trace, beam)
    if(trace and trace.Hit and bdot) then
      local aim, nrm = beam.VrDirect, trace.HitNormal
      local ray = LaserLib.GetReflected(aim, nrm)
      if(SERVER) then
        ent:DoDamage(ent:DoBeam(trace.HitPos, aim, beam))
        ent:DoDamage(ent:DoBeam(trace.HitPos, ray, beam))
      else
        ent:DrawBeam(ent:DoBeam(trace.HitPos, aim, beam))
        ent:DrawBeam(ent:DoBeam(trace.HitPos, ray, beam))
      end
    end
  end,
  ["gmod_laser_filter"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent, src = trace.Entity, beam:GetSource()
    local norm = ent:GetHitNormal()
    local bdot = ent:GetHitPower(norm, trace, beam)
    if(trace and trace.Hit and bdot) then
      local node = beam:GetNode() -- Extract last node
      local sc = beam:GetColorRGBA(true)
      local ec = ent:GetBeamColorRGBA(true)
      local matc = ent:GetInBeamMaterial()
      local mats = src:GetInBeamMaterial()
      if(ent:GetBeamPassEnable()) then
        local mc = (0.15 * DATA.CLMX) -- Color tolerance
        local mcr = (math.abs(sc.r - ec.r) <= mc)
        local mcg = (math.abs(sc.g - ec.g) <= mc)
        local mcb = (math.abs(sc.b - ec.b) <= mc)
        local mca = (math.abs(sc.a - ec.a) <= mc)
        if(ent:GetBeamPassTexture()) then
          if(matc ~= "" and (matc ~= mats)) then return end
        else -- Block the given texture
          if(matc ~= "" and (matc == mats)) then return end
        end
        if(ent:GetBeamPassColor()) then
          if(ec.r > 0 and not mcr) then return end
          if(ec.g > 0 and not mcg) then return end
          if(ec.b > 0 and not mcb) then return end
          if(ec.a > 0 and not mca) then return end
        else -- Block similar beams
          if(ec.r > 0 and mcr) then return end
          if(ec.g > 0 and mcg) then return end
          if(ec.b > 0 and mcb) then return end
          if(ec.a > 0 and mca) then return end
        end
        beam.VrOrigin:Set(trace.HitPos)
        beam:SetActor(ent) -- Makes beam pass the unit
        beam:Finish(false) -- Beam hits correct surface. Continue
      else -- The beam did not fell victim to direct draw filtering
        local width, damage, force, length
        if(ent:GetBeamReplicate()) then
          width  = beam.NvWidth
          damage = beam.NvDamage
          force  = beam.NvForce
          length = beam.NvLength
        else -- Color needs to be changed for the current node
          local cup = {0,0,0,0}; node[6] = cup
          if(ent:GetBeamPowerClamp()) then
            local ew, bw = ent:GetInBeamWidth() , beam.NvWidth
            local ed, bd = ent:GetInBeamDamage(), beam.NvDamage
            local ef, bf = ent:GetInBeamForce() , beam.NvForce
            local el, bl = ent:GetInBeamLength(), beam.NvLength
            width  = (ew > 0) and math.Clamp(bw, 0, ew) or bw
            damage = (ed > 0) and math.Clamp(bd, 0, ed) or bd
            if(not LaserLib.IsPower(width, damage)) then return end
            force  = (ef > 0) and math.Clamp(bf, 0, ef) or bf
            length = (el > 0) and math.Clamp(bl, 0, el) or bl
            cup[1] = (ec.r > 0) and math.Clamp(sc.r, 0, ec.r) or sc.r
            cup[2] = (ec.g > 0) and math.Clamp(sc.g, 0, ec.g) or sc.g
            cup[3] = (ec.b > 0) and math.Clamp(sc.b, 0, ec.b) or sc.b
            cup[4] = (ec.a > 0) and math.Clamp(sc.a, 0, ec.a) or sc.a
          else
            width  = math.max(beam.NvWidth  - ent:GetInBeamWidth() , 0)
            damage = math.max(beam.NvDamage - ent:GetInBeamDamage(), 0)
            if(not LaserLib.IsPower(width, damage)) then return end
            force  = math.max(beam.NvForce  - ent:GetInBeamForce() , 0)
            length = math.max(beam.NvLength - ent:GetInBeamLength(), 0)
            cup[1] = math.max(sc.r - ec.r, 0)
            cup[2] = math.max(sc.g - ec.g, 0)
            cup[3] = math.max(sc.b - ec.b, 0)
            cup[4] = math.max(sc.a - ec.a, 0)
          end -- Last beam color being used. change current color
          beam:SetColorRGBA(cup[1], cup[2], cup[3], cup[4])
        end -- Remove from the output beams with such color and material
        beam.NvLength  = length; -- Length not used in visuals
        beam.NvWidth   = width ; node[2] = width
        beam.NvDamage  = damage; node[3] = damage
        beam.NvForce   = force ; node[4] = force
        beam.VrOrigin:Set(trace.HitPos)
        beam:SetActor(ent) -- Makes beam pass the unit
        beam:Finish(false) -- Beam hits correct surface. Continue
      end
    end
  end,
  ["gmod_laser_parallel"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent = trace.Entity -- Retrieve class trace entity
    local norm, bmln = ent:GetHitNormal(), ent:GetLinearMapping()
    local bdot, mdot = ent:GetHitPower(norm, trace, beam, bmln)
    if(trace and trace.Hit and bdot) then
      beam:Finish(false) -- Beam hits correct surface. Continue
      local focu = ent:GetFocus() -- Apply custom focus
      local rx, ry = ent:GetDeviation() -- Beam deviation
      local vdot = (ent:GetBeamDimmer() and mdot or 1)
      local node = beam:SetPowerRatio(vdot) -- May absorb
      beam.VrOrigin:Set(trace.HitPos)
      if(focu == 0) then
        beam.VrDirect:Set(trace.HitNormal); beam.VrDirect:Negate()
      else
        local nor = trace.HitNormal -- Surface normal
        local pos, dir = beam.VrOrigin, beam.VrDirect
        local obb = ent:LocalToWorld(ent:OBBCenter())
        local irs = util.IntersectRayWithPlane(pos, dir, obb, nor)
        if(not irs) then return end
        obb:Sub(irs); obb:Mul(focu)
        beam.VrDirect:Add(obb)
        beam.VrDirect:Normalize()
      end
      if(rx ~= 0 or ry ~= 0) then
        local brnd = ent:GetDeviateRandom()
        local sang = beam.VrDirect:Angle()
        local axsX, axsY = sang:Up(), sang:Right()
        --Randomize the exit direction
        local rand = (brnd and (math.random() - 0.5) or 1)
        sang:RotateAroundAxis(axsX, rx * rand)
        sang:RotateAroundAxis(axsY, ry * rand)
        beam.VrDirect:Set(sang:Forward())
      end
      beam:SetActor(ent) -- Makes beam pass the unit
    end
  end,
  ["gmod_laser_reflector"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local mat = beam:GetMaterialID(trace)
    local reflect = GetMaterialEntry(mat, DATA.REFLECT)
    if(not reflect) then return end -- No reflective surface. Exit
    local ent = trace.Entity -- Store local unit reference
    local rat = ent:GetReflectRatio() -- Read reflection ratio from entity
    beam:Finish(false) -- Call reflection method
    beam:Reflect(trace, (rat > 0) and rat or reflect[1])
  end,
  ["gmod_laser_refractor"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local mat = beam:GetMaterialID(trace) -- Current extracted material as string
    local refract, key = GetMaterialEntry(mat, DATA.REFRACT)
    if(not refract) then return end
    local ent = trace.Entity -- Store local unit reference
    local refcopy = ent:GetRefractInfo(refract)
    local ovr, dis, frn = beam:GetFgTexture()
    local bnex, bsam, vdir = beam:GetBoundaryEntity(refcopy[1], trace)
    if(ent:GetHitSurfaceMode()) then
      beam:Divert(trace.HitPos, vdir) -- Divert the beam on the surface
      beam:SetActor(ent) -- Makes beam pass the unit
    else -- Refraction done using multiple surfaces
      if(bnex or bsam) then -- We have to change mediums
        beam:SetRefractEntity(trace.HitPos, vdir, ent, refcopy, key)
      else -- Divert the beam with the reflected ray
        beam:Divert(trace.HitPos, vdir)
      end -- Tracing is enabled
    end; if(not dis) then beam:Finish(false) end
     -- Apply refraction ratio
    if(beam.BrRefrac) then beam:SetPowerRatio(refcopy[2]) end
  end,
  ["glua_custom_props"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent = trace.Entity
    if(not LaserLib.IsValid(ent)) then return end
    local dim, mat = ent:GetColor()["a"]
    if(dim == 255) then
      mat = beam:GetMaterialID(trace)
    else
      local phy = ent:GetPhysicsObject()
      if(not LaserLib.IsValid(phy)) then return end
      mat = phy:GetMaterial()
    end
    if(dim == 255) then
      local reflect = GetMaterialEntry(mat, DATA.REFLECT)
      if(reflect) then beam:Finish(false)
        beam:Reflect(trace, reflect[1]) -- Call reflection
        return -- Bail out with making just the reflection
      end
    end
    local refract, key = GetMaterialEntry(mat, DATA.REFRACT)
    if(not refract) then return end; beam:Finish(false)
    local bnex, bsam, vdir = beam:GetBoundaryEntity(refract[1], trace)
    if(bnex or bsam) then -- We have to change mediums
      beam:SetRefractEntity(trace.HitPos, vdir, ent, refract, key)
    else -- Divert the beam with the reflected ray
      beam:Divert(trace.HitPos, vdir)
    end
    if(beam.BrRefrac) then beam:SetPowerRatio(refract[2]) end
  end,
  ["procedural_shard"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local mat = beam:GetMaterialID(trace) -- Current extracted material as string
    local reflect = GetMaterialEntry(mat, DATA.REFLECT)
    if(reflect) then beam:Finish(false)
      beam:Reflect(trace, reflect[1]) -- Call reflection method
    else
      local refract, key = GetMaterialEntry(mat, DATA.REFRACT)
      if(not refract) then return end
      local ent = trace.Entity
      if(not LaserLib.IsValid(ent)) then return end
      local bnex, bsam, vdir = beam:GetBoundaryEntity(refract[1], trace)
      if(bnex or bsam) then -- We have to change mediums
        beam:SetRefractEntity(trace.HitPos, vdir, ent, refract, key)
      else -- Divert the beam with the reflected ray
        beam:Divert(trace.HitPos, vdir)
      end; beam:Finish(false)
      if(beam.BrRefrac) then beam:SetPowerRatio(refract[2]) end
    end
  end,
  ["gwater_blackhole"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    trace.NoEffect = true
  end,
  ["gwater2_blackhole"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    trace.NoEffect = true
  end,
  ["gmod_laser_sensor"] = function(beam)
    local trace = beam:GetTarget() -- Read current trace
    local ent = trace.Entity
    if(not ent:GetPassBeamTrough()) then return end
    if(SERVER) then
      local pss = ent.pssSources
      local src = beam:GetSource()
      if(LaserLib.IsValid(src)) then
        local idx, pdt = src.crBeamID, pss.Data
        local pky = DATA.FPSS:format(src:EntIndex(), idx)
        local dat, bcn = pdt[pky], false; pss.Time = CurTime()
        if(dat) then -- Update beam entry
          dat.Src = src; dat.Tim = pss.Time
          dat.Pbm = beam:GetCopy(dat.Pbm)
        else -- Entry is missing so create one
          pdt[pky] = {}; dat = pdt[pky]; bcn = true
          dat.Src = src; dat.Tim = pss.Time
          dat.Pbm = beam:GetCopy()
        end -- Work only for valid entity sources
        for key, set in pairs(pdt) do  -- Check all items
          if(LaserLib.IsTime(set.Tim)) then -- Time delta is passed
            pdt[key] = nil; bcn = true -- Remove and trigger ordering
          end -- Continue to trace the beam
        end -- Ordering is needed
        if(bcn) then -- Data change is present start handling it
          pss.Keys = table.GetKeys(pdt) -- Read keys from key-table
          table.sort(pss.Keys, function(u, v) -- Sort keys by data content
            return (pdt[u].Tim > pdt[v].Tim) -- Return boolean
          end); pss.Size = #pss.Keys -- Record with the biggest time is more recent
        end -- Order by the time the beam hits the sensor
      end -- Work only for valid entity sources
    end -- Continue to trace the beam
    beam.VrOrigin:Set(trace.HitPos)
    beam:Finish(false) -- Still tracing
    beam:SetActor(ent) -- Makes beam pass the unit
  end
}

--[[
 * Registers and actor function for entity specified class
 * The function argument are (beam) and define
 * what will happen if the beam loop meats this entity class
 * ent > Entity of the desired class to have a handler
 * act > Action function (beam) to handle entity
]]
function LaserLib.SetActor(ent, act)
  if(not LaserLib.IsValid(ent)) then
    error("Entity mismatch: "..tostring(ent)) end
  local ty = type(act); if(ty ~= "function") then
    error("Actor mismatch: ".. ty) end
  DATA.ACTORS[ent:GetClass()] = act
end

function LaserLib.GetActor(ent)
  if(not LaserLib.IsValid(ent)) then
    error("Entity mismatch: "..tostring(ent)) end
  local act = DATA.ACTORS[ent:GetClass()]
  local ty = type(act); if(ty ~= "function") then
    error("Actor mismatch: ".. ty) end
  return act
end

if(SERVER) then
  --[[
   * Function handler for calculating target custom damage
   * These are specific handlers for specific classes
   * Arguments are the same as `LaserLib.DoDamage`
  ]]
  DATA.DAMAGE = {
    ["shield"] = function(beam, param)
      local origin, normal = param.origin, param.normal
      local laser , target = param.laser , param.target
      local damage = math.Clamp(param.damage / 2500 * 3, 0, 4)
      target:Hit(laser, origin, damage, -1 * normal)
      return true -- Exit main damage routine
    end,
    ["#ISPLAYER#"] = function(beam, param)
      beam:DoSound(param) -- Play sound for breakable props
      local target = param.target
      local torch = beam:GetTorch(param)
      if(LaserLib.IsValid(torch)) then
        local swep = target:GetActiveWeapon() -- Do we have weapon to wipe
        beam:TakeDamage(param) -- Do damage to generate the ragdoll
        local doll = target:GetRagdollEntity() -- We need to kill the player first to get his ragdoll
        if(LaserLib.IsValid(doll)) then
          if(LaserLib.IsValid(swep)) then swep:SetName(torch.Target) end
          doll:SetName(torch.Target) -- Allowing us to dissolve him the cleanest way
          beam:DoDissolve(torch) -- Dissolver only for player and NPC
          return true -- Exit main damage routine
        else
          beam:TakeDamage(param, DMG_DISSOLVE)
          target:Kill(); return true -- Exit main damage routine
        end
      else
        beam:TakeDamage(param, DMG_DISSOLVE)
        target:Kill(); return true -- Exit main damage routine
      end
    end,
    ["#ISNPC#"] = function(beam, param)
      beam:DoSound(param) -- Play sound for breakable props
      local target = param.target
      local torch = beam:GetTorch(param)
      if(LaserLib.IsValid(torch)) then
        local swep = target:GetActiveWeapon() -- Do we have weapon to wipe
        if(LaserLib.IsValid(swep)) then swep:SetName(torch.Target) end -- Mark weapon
        target:SetName(torch.Target) -- The NPC does not have kill method. Mark it
        beam:TakeDamage(param) -- Do damage to generate the ragdoll
        beam:DoDissolve(torch) -- Dissolver only for player and NPC
        return true -- Exit main damage routine
      else
        beam:TakeDamage(param, DMG_DISSOLVE)
        target:Remove(); return true -- Exit main damage routine
      end
    end
  }

  --[[
   * Registers how a custom class handles damage
   * ent > Entity class as key to be registered
   * act > Function for handling custom damage
  ]]
  function LaserLib.GetDamage(ent)
    if(not LaserLib.IsValid(ent)) then
      error("Entity mismatch: "..tostring(ent)) end
    local act = DATA.DAMAGE[ent:GetClass()]
    local ty = type(act); if(ty ~= "function") then
      error("Damage mismatch: ".. ty) end
    return act
  end

  function LaserLib.SetDamage(ent, act)
    if(not LaserLib.IsValid(ent)) then
      error("Entity mismatch: "..tostring(ent)) end
    local ty = type(act); if(ty ~= "function") then
      error("Damage mismatch: ".. ty) end
    DATA.DAMAGE[ent:GetClass()] = act
  end

  -- https://wiki.facepunch.com/gmod/Global.DamageInfo
  function mtBeam:TakeDamage(param, dmtype)
    local target = param.target
    if(not LaserLib.IsValid(target)) then return end
    local laser = param.laser
    if(not LaserLib.IsValid(laser)) then return end
    local attacker = param.attacker
    if(not LaserLib.IsValid(attacker)) then return end
    local damage = param.damage
    if(not damage or (damage and damage <= 0)) then return end
    local dmtype = (dmtype and dmtype or param.dmtype)
    local dmg = DATA.DMGI -- Local reference to damage info object
    dmg:SetDamage(damage) -- Modifies the damage amount. Any positive number
    dmg:SetAttacker(attacker) -- Sets the attacker. For example a player or an NPC
    dmg:SetInflictor(laser) --Sets the inflictor. For example a weapon
    dmg:SetDamageType(dmtype) -- Damage type. comes form DMG enumerators
    target:TakeDamageInfo(dmg) -- Pass the damage info object
  end

  -- https://developer.valvesoftware.com/wiki/Env_entity_dissolver
  function mtBeam:GetTorch(arg)
    local laser = arg.laser
    if(not LaserLib.IsValid(laser)) then return nil end
    local attacker = arg.attacker
    if(not LaserLib.IsValid(attacker)) then return nil end
    local target = arg.target
    if(not LaserLib.IsValid(target)) then return nil end
    local dissolve = arg.dissolve
    local origin = target:GetPos()
    local torch = ents.Create("env_entity_dissolver")
    if(not LaserLib.IsValid(torch)) then return nil end
    torch.Target = DATA.DISID:format(laser:EntIndex())
    torch:SetKeyValue("dissolvetype", dissolve)
    torch:SetKeyValue("magnitude", 0)
    torch:SetPos(origin)
    torch:SetPhysicsAttacker(attacker)
    torch:Spawn()
    return torch
  end

  function mtBeam:DoDissolve(torch)
    if(not LaserLib.IsValid(torch)) then return self end
    torch:Fire("Dissolve", torch.Target, 0)
    torch:Fire("Kill", "", 0.1)
    torch:Remove(); return self
  end

  function mtBeam:DoSound(arg)
    local target, noise = arg.target, arg.noise
    if(not LaserLib.IsValid(target)) then return self end
    if(noise and (target:Health() > 0 or target:IsPlayer())) then
      sound.Play(noise, target:GetPos())
      target:EmitSound(Sound(noise))
    end; return self
  end

  --[[
   * Play burning sounds while roasting players
   * Applicable when damage parameter is present
   * Mmmmm... You know that smells kinda nice
  ]]
  function mtBeam:DoBurn(arg)
    local target, origin = arg.target, arg.origin
    if(not LaserLib.IsValid(target)) then return self end
    local direct, safety = arg.direct, arg.safety
    local damage = arg.damage -- Beam damage
    if(damage <= 0) then return self end
    if(not safety) then return self end -- Beam safety skipped
    local smu = DATA.VESFBEAM:GetFloat() -- Safety velocity
    if(smu <= 0) then return self end -- General setting
    local idx = target:StartLoopingSound(DATA.BURN)
    if(idx and idx < 0) then return self end -- Loop failed
    local obb = target:LocalToWorld(target:OBBCenter())
    local pbb = LaserLib.ProjectPointRay(obb, origin, direct)
          obb:Sub(pbb); obb:Normalize(); obb:Mul(smu)
          obb.z = 0; target:SetVelocity(obb)
    timer.Simple(0.5, function()
      target:StopLoopingSound(idx)
    end); return self
  end

  --[[
   * Flame-On! Set entities on fire
   * The heat radiates DATA.RADIE units away
   * Applicable when damage parameter is present
  ]]
  function mtBeam:DoIgnite(arg)
    local target = arg.target
    if(not LaserLib.IsValid(target)) then return self end
    if(target:IsOnFire()) then return self end
    local ignite = arg.ignite -- Ignite flag
    if(not ignite) then return self end
    local damage = arg.damage -- Beam damage
    if(damage <= 0) then return self end
    local smu = DATA.IGENTMBM:GetFloat() -- Ignite time
    if(smu <= 0) then return self end
    local maxdmg = DATA.MXBMDAMG:GetFloat()
    local ignera = (DATA.RADIE * (damage / maxdmg))
    target:Ignite(smu, ignera)
    return self
  end

  function mtBeam:DoDamage(laser)
    local tbran = self:GetBranch()
    if(tbran.Size > 0) then
      for idx = 1, tbran.Size do
        tbran[idx]:DoDamage(laser) end
    end
    local trace = self:GetTarget()
    if(not (trace and trace.Hit)) then return self end
    local target, arg = trace.Entity, DATA.DMPAR
    if(not LaserLib.IsValid(target)) then return self end
    if(LaserLib.IsUnit(target)) then return self end
    local sours = self:GetSource()
    if(not LaserLib.IsValid(sours)) then return self end
    -- Localize the calculated parameters
    local cre = (sours.GetCreator and sours:GetCreator() or nil)
    local own = (sours.GetOwner   and sours:GetOwner  () or nil)
    arg.target   = target
    arg.laser    = laser
    arg.attacker = LaserLib.GetValid(self.ply, self.player, cre, own)
    arg.origin   = trace.HitPos
    arg.normal   = trace.HitNormal
    arg.direct   = self.VrDirect
    arg.damage   = self.NvDamage
    arg.dmtype   = DMG_ENERGYBEAM
    arg.force    = self.NvForce
    arg.dissolve = LaserLib.GetDissolveID(sours:GetDissolveType())
    arg.noise    = sours:GetKillSound()
    arg.fcenter  = sours:GetForceCenter()
    arg.safety   = sours:GetBeamSafety()
    arg.ignite   = sours:GetBeamIgnite()
    arg.cutting  = (sours.GetBeamCutting and sours:GetBeamCutting() or false)
    -- Create a reference to what is used locally
    local direct, damage = arg.direct, arg.damage
    local force , origin = arg.force , arg.origin
    -- Read damage configuration and physics
    local g_damage, phys = DATA.DAMAGE, target:GetPhysicsObject()
    -- In case the target is not a unit force it or burn it
    if(not LaserLib.IsUnit(target)) then
      if(force and force > 0 and LaserLib.IsValid(phys)) then
        if(arg.fcenter) then -- Force relative to mass center
          phys:ApplyForceCenter(direct * force)
        else -- Keep force separate from damage inflicting
          phys:ApplyForceOffset(direct * force, origin)
        end -- This is the way laser can be used as forcer
      end -- Do not apply force on laser units
      if(damage > 0) then -- Portal beam safety
        if(target:IsPlayer()) then
          self:DoBurn(arg)
        else
          self:DoIgnite(arg)
          if(arg.cutting) then -- The plane is defined by the beam movement
            LaserLib.CutSample(laser, target, arg.origin, direct, arg.attacker, self.NvWidth, damage, arg.normal)
          end
        end
      end -- Target is not unit. Check emiter safety
    end
    -- Time to do next damage blast when there is damage
    if(laser.isDamage and damage and damage > 0) then
      local cas = target:GetClass()
      if(cas and g_damage[cas]) then
        local suc, oux = pcall(g_damage[cas], self, arg)
        if(not suc) then target:Remove(); ErrorNoHaltWithStack(oux) end -- Remove target
        if(oux) then return self end -- Exit main damage routine immediately
      else
        if(target:IsPlayer()) then
          if(target:Health() <= damage) then
            local suc, oux = pcall(g_damage["#ISPLAYER#"], self, arg)
            if(not suc) then target:Kill(); ErrorNoHaltWithStack(oux) end -- Remove target
            if(oux) then return self end -- Exit main damage routine immediately
          end
        elseif(target:IsNPC()) then
          if(target:Health() <= damage) then
            local suc, oux = pcall(g_damage["#ISNPC#"], self, arg)
            if(not suc) then target:Remove(); ErrorNoHaltWithStack(oux) end -- Remove target
            if(oux) then return self end -- Exit main damage routine immediately
          end
        elseif(target:IsVehicle()) then
          local driver = target:GetDriver()
          if(LaserLib.IsValid(driver) and driver:IsPlayer()) then
            if(driver:Health() <= damage) then driver:ExitVehicle()
              arg.target = driver -- Switch target to the driver on kill
              local suc, oux = pcall(g_damage["#ISPLAYER#"], self, arg)
              if(not suc) then driver:Kill(); ErrorNoHaltWithStack(oux) end -- Remove target
              if(oux) then return self end -- Exit main damage routine immediately
            end
          end
        end
      end -- When target is not supposed to be killed yet
      self:TakeDamage(arg) -- Make it eat one more slap
    end; return self
  end
end

--[[
 * Can this beam be dispersed into components
 * Checks whenever dispersion is enabled and try to decompose
 * Or the beam is monochromatic and should not be branched
 * vOrg  > Origin start for splitting the beam
 * vDir  > Direction for splitting source entities
 * vNor  > Surface normal vector for the medium boundary
 * nSrc  > Source medium refractive index
 * nDst  > Destination medium refractive index
 * [...] > The results from the library refraction
]]
function mtBeam:Disperse(vOrg, vDir, vNor, nSrc, nDst, ...)
  -- Dispersion is not being enabled
  if(not self.BmDisper) then return end
  -- This beam contains a single wavelength
  local nW = self:GetWavelength()
  if(nW > 0) then return end -- Monochromatic light
  -- Ignore processing when laser start in a prop
  if(self.StRfract and self:IsFirst()) then return end
  -- Check if we have more bounces
  local bnc = self:GetBounces(true)
  if(bnc <= 0) then return end
  -- Equal refractive indices then no dispersion
  local bNex, bSam, nCos = ... -- Refraction result
  nCos = LaserLib.GetDefault(nCos, 1) -- With the normal
  bNex = LaserLib.GetDefault(bNex, true) -- Traverse
  bSam = LaserLib.GetDefault(bSam, false) -- Different
  if(nSrc == nDst or bSam) then return end
  -- The beam material does not have a base color
  local cB = self:GetColorBase()
  if(not cB) then return end -- No base color for split
  -- Normal is missing in current iteration so read memory
  local vNor = Vector(vNor) -- Overshadow the normal
  if(vNor:IsZero()) then vNor:Set(self.TrMedium.M[3]) end
  -- If the beam is orthogonal no dispersion is triggered
  if(nCos > (1 - DATA.BEPS)) then return end
  -- If the beam is not passing to the next medium
  if(not bNex) then return end
  -- Wave array cannot be initialized
  local tW = LaserLib.GetWaveArray(cB)
  if(not tW) then return end
  if(tW.PT <= 0) then return end
  -- Store local parameters used in the loop
  local mar = (DATA.NUGE / 8)
  local tTg = self:GetTarget() -- Target
  local ifr = self:GetFresnel() -- Fresnel
  local ovr, dis, frn = self:GetFgTexture()
  local sr, sg, sb, sa = self:GetColorRGBA()
  local wih = LaserLib.GetWidth(self:GetWidth())
  local src, sro = self.BmSource, self.BoSource
  local pmr, rle, rfr = tW.PT, self:GetFgDivert()
  local dmg, frc = self:GetDamage(), self:GetForce()
  -- Mark the base beam as finished and branch components
  self:SetFgTexture(ovr, false, false) -- Disable branching
  self:Finish(); tTg.NoEffect = true -- Turn effects off
  -- Start looping and extract dispersed light
  for iW = tW.IS, tW.IE do -- Use only available entries
    local rW = tW[iW]; self:SetWavelength(rW.W)
    local rCo, rPw, rEn = rW.C, rW.P, (rW.P / pmr)
    local vr, vg, vb, va = rCo.r, rCo.g, rCo.b, (sa * rPw)
    local ref, nex, sam  = self:Refract(vOrg, vDir, vNor, nSrc, nDst)
    -- Push the origin forward so the trace will not get stuck
    local org, dir, len = self:GetMove(vOrg, ref, mar)
    -- Make a beam corresponding to the refracted direction
    local beam = LaserLib.Beam(org, dir, len)
    -- Setup child beam and apply power modifiers
    beam:SetSource(src, src, sro)      -- Primary source
    beam:SetWidth(rEn * wih)           -- Weighted width
    beam:SetDamage(rEn * dmg)          -- Weighted damage
    beam:SetForce(rEn * frc)           -- Weighted force
    beam:SetFgDivert(rle, rfr)         -- Inherited diversion
    beam:SetFgTexture(ovr, false, frn) -- Disable dispersion
    beam:SetBounces(bnc)               -- Left over bounces
    beam:SetWavelength(rW.W)           -- Component wavelength
    beam:SetFresnel(ifr)               -- Fresnel count
    beam:SetColorRGBA(vr, vg, vb, va)  -- Apply beam color
    -- Validate branch beam state and start the propagation
    if(not beam:IsValid() and SERVER) then
      beam:Clear(); src:Remove(); return end
    beam:Run(self.BmRecuLS + 1)
    local nor = beam:GetNode(1)
    if(nor) then nor[1]:Set(vOrg) end
    self:SetBranch(beam)
  end; self:SetWavelength(nW)
end

--[[
 * Can this beam apply fresnel effect with given depth
 * Checks whenever fresnel effect is enabled and try to split
 * https://en.wikipedia.org/wiki/Transfer-matrix_method_(optics)
 * vOrg  > Origin start for splitting the beam
 * vDir  > Direction for splitting source entities
 * vNor  > Surface normal vector for the medium boundary
 * nSrc  > Source medium refractive index
 * nDst  > Destination medium refractive index
 * [...] > The results from the library refraction
]]
function mtBeam:Fresnel(vOrg, vDir, vNor, nSrc, nDst, ...)
  -- Beam start inside a solid medium
  if(self.StRfract) then return end
  -- Fresnel effect is not enabled
  if(not self.BmFresne) then return end
  -- Boundary change and not total internal reflection
  local bNex, bSam, nCos = ... -- Refraction results
  nCos = LaserLib.GetDefault(nCos, 1) -- With the normal
  bNex = LaserLib.GetDefault(bNex, true) -- Traverse
  bSam = LaserLib.GetDefault(bSam, false) -- Different
  if(nSrc == nDst or bSam or not bNex) then return end
  -- Split count is not available
  local iFr  = self:GetFresnel()
  if(iFr <= 0) then return end
  -- Make sure the fresnel power is somewhat present
  local nRa = self:GetRatioSchlick(nSrc, nDst, nCos)
  if(nRa < DATA.BEPS) then return end
  -- Continue with the calculation
  local mar = (DATA.NUGE / 8)
  local wav = self:GetWavelength()
  local bnc = self:GetBounces(true)
  local iFr  = self:GetFresnel(true)
  local rle, rfr = self:GetFgDivert()
  local ovr, dis, frn = self:GetFgTexture()
  local src, sro = self.BmSource, self.BoSource
  local wih = LaserLib.GetWidth(self:GetWidth())
  local dmg, frc = self:GetDamage(), self:GetForce()
  local vr, vg, vb, va = self:GetColorRGBA()
  local ref = LaserLib.GetReflected(vDir, vNor)
  local org, dir, len = self:GetMove(vOrg, ref, mar)
  local beam = LaserLib.Beam(org, dir, len) -- Make a beam
  -- Setup child beam and apply power modifiers
  beam:SetSource(src, src, sro)     -- Primary source
  beam:SetWidth(nRa * wih)          -- Weighted width
  beam:SetDamage(nRa * dmg)         -- Weighted damage
  beam:SetForce(nRa * frc)          -- Weighted force
  beam:SetFgDivert(rle, rfr)        -- Inherited diversion
  beam:SetFgTexture(ovr, dis, frn)  -- Disable dispersion
  beam:SetBounces(bnc)              -- Left over bounces
  beam:SetWavelength(wav)           -- Component wavelength
  beam:SetFresnel(iFr)              -- Fresnel count
  beam:SetColorRGBA(vr, vg, vb, va) -- Apply beam color
  -- Validate branch beam state and start the propagation
  if(not beam:IsValid() and SERVER) then
    beam:Clear(); src:Remove(); return false end
  -- Register the branch in the current beam
  beam:Run(self.BmRecuLS + 1)
  local nor = beam:GetNode(1)
  if(nor) then nor[1]:Set(vOrg) end
  self:SetPowerRatio(1 - nRa)
  self:SetBranch(beam)
end

--[[
 * Dedicated beam refract method for specific wavelengths
 * LaserLib.GetRefracted(direct, normal, source, destination)
 * Returns [vdir, bnex, bsam, ncos] according to wavelength
]]
function mtBeam:Refract(vOrg, vDir, vNor, nSrc, nDst)
  local tTg  = self:GetTarget()
  local nW   = self:GetWavelength()
  local nSrc = (tonumber(nSrc) or 0)
  local nDst = (tonumber(nDst) or 0)
  local vDir = (vDir or self.VrDirect)
  local vNor = (vNor or tTg.HitNormal or DATA.VDRUP)
  local vOrg = (vOrg or tTg.HitPos or self.VrOrigin)
  if(nW > 0) then -- Internal monochromatic
    nSrc = LaserLib.WaveToIndex(nW, nSrc)
    nDst = LaserLib.WaveToIndex(nW, nDst)
  end
  local vBir, bNex, bSam, nCos = LaserLib.GetRefracted(vDir, vNor, nSrc, nDst)
  self:Fresnel(vOrg, vDir, vNor, nSrc, nDst, bNex, bSam, nCos)
  self:Disperse(vOrg, vDir, vNor, nSrc, nDst, bNex, bSam, nCos)
  return vBir, bNex, bSam, nCos
end

--[[
 * Traces a laser beam from the entity provided
 * iStg > Recursion stage used to identify recursion depth
]]
function mtBeam:Run(iStg)
  -- References to reflect and refract definitions
  local g_reflect, g_refract = DATA.REFLECT, DATA.REFRACT
  -- Temporary values that are considered local and do not need to be accessed by hit reports
  local trace, g_actors, target = self.BmTarget, DATA.ACTORS, nil -- Configure and target and shared trace reference
  -- Store general definition of air and water mediums for fast usage and indexing
  local mewat, meair, merum = mtBeam.__mewat, mtBeam.__meair, self.TrMedium -- Local reference
  -- Reports dedicated values that are being used by other entities and processes
  self.BmRecuLS = math.max(tonumber(iStg) or 0, 0) -- Beam recursion depth for units that use it
  -- Allocate source, destination and memory mediums
  self:SetMedium("S"); self:SetMedium("D"); self:SetMedium("M")
  -- Ignore the tracing entity and register first node
  self:SourceFilter(); self:RegisterNode(self.VrOrigin)
  -- Calculate the output location
  self:SetTraceExit()
  -- Start tracing the beam
  repeat
    self:ApplyGravity() -- When there are black holes apply gravity on the beam
    -- Run the trace using the defined conditional parameters
    trace, target = self:Trace() -- Sample one trace and read contents
    -- Check medium contents to know what to do when beam starts inside map solid
    if(self:IsFirst()) then -- Initial start so the beam separates from the laser
      self.TeFilter = nil -- The trace starts inside solid, switch content medium
      if(trace.StartSolid) then -- The beam starts in solid map environment
        if(not self:SetRefractContent(trace.Contents, trace) and -- Switch medium via trace content
           not LaserLib.IsValid(target)) -- Entities use their material to search in `DATA.REFRACT`
        then -- In case the entity refract connents has failed or the target is not entity at all
          local mcons = util.PointContents(self.VrOrigin) -- Map contents. Entities are not included
          if(mcons ~= CONTENTS_EMPTY) then -- The beam starts in solid so empty does not mean air
            self:SetRefractContent(mcons, trace) -- Trace contents not matched
          end -- Not transparent according to the contents
        end -- Switch medium via content finished. When not located medium is unchanged
      end -- Resample the trace result and update hit status via contents
    else -- We have water surface defined and we are not refracting
      if(not self:IsAir() and not self.IsRfract) then
        -- Must check the initial trace start and hit point
        local org = self:GetWaterOrigin() -- Estimate origin
        if(org and org <= 0) then -- Beam origin is underwater
          local dir = self:GetWaterDirect() -- Estimate direction
          if(dir and dir > 0) then -- Beam goes partially upwards
            local org = self:GetWaterOrigin(trace.HitPos)
            if(org and org > 0) then -- Ray ends out of water
              self:RefractWaterAir() -- Water to air specifics
              trace, target = self:Trace()
            end -- When the beam is short and ends in the water
          end
        end
      end
    end
    -- Check current target for being a valid specific actor
    -- Stores whenever the trace is valid entity or not and the class
    local suc, cas = self:GetActorID(target)
    -- Actor flag and specific filter are now reset when present
    if(trace.Fraction > 0) then -- Ignore registering zero length traces
      if(suc) then -- Target is valid and it is an actor
        -- Disable drawing is updated for specific actor request
        self:RegisterNode(trace.HitPos, trace.LengthNR)
        -- The trace entity target is special actor case or not
      else -- The trace has hit invalid entity or world
        if(trace.FractionLeftSolid > 0) then
          local mar = trace.LengthLS -- Use the left solid value
          local org = self:GetNudge(mar) -- Calculate nudge origin
          -- Register the node at the location the laser lefts the glass
          self:RegisterNode(org, mar)
        else -- Left solid will be always zero so nil is passed
          self:RegisterNode(trace.HitPos, trace.LengthLS)
        end
        self.StRfract = trace.StartSolid -- Start in world entity
      end
    else -- Trace distance length is zero so enable refraction
      self.StRfract = true -- Do not alter the beam direction
    end -- Do not put a node when beam does not traverse
    -- When we are still tracing and hit something that is not specific unit
    if(self.IsTrace and trace.Hit) then
      -- Gravity wells do not affect the beam in solids
      self.IsHoleGv = false
      -- Register a hit so reduce bounces count
      if(suc) then
        if(self.IsRfract) then
          local mcons = util.PointContents(trace.HitPos)
          -- Check when bounce position is inside the water
          self:Finish(false) -- Produce next ray. Well the beam is still tracing
          -- Decide whenever to go out of the entity according to the hit location
          if(not self:SetRefractContent(mcons)) then -- Ask source engine for water position origin
            self:SetMediumSours(meair) -- Contents are not located and surface is missing
          end -- Negate the normal so it must point inwards before refraction
          trace.HitNormal:Negate(); self.VrDirect:Negate()
          -- Make sure to pick the correct refract exit medium for current node
          if(self.NvLength > 0) then
            if(not self:IsTraverse(trace.HitPos, nil, trace.HitNormal, target)) then
              -- Refract the hell out of this requested beam with entity destination
              local vdir, bnex = self:Refract(trace.HitPos, self.VrDirect,
                             trace.HitNormal, merum.D[1][1], merum.S[1][1])
              if(bnex) then -- When the beam gets out of the medium
                self:Divert(trace.HitPos, vdir, true)
                self:UpdateWaterSurface(mcons) -- Update the water surface
                self:SetMediumMemory(merum.D, nil, trace.HitNormal)
              else -- Get the trace ready to check the other side and register the location
                self:SetTraceNext(trace.HitPos, vdir)
              end -- Apply power ratio when requested
              if(self.BrRefrac) then self:SetPowerRatio(merum.D[1][2]) end
            end -- We are already on red while traversing so do not redirect
          else self:Finish() end -- Exit now without redirecting
        else -- Put special cases for specific classes here
          if(cas and g_actors[cas]) then
            self:Finish() -- Assume that beam stops traversing
            local suc, err = pcall(g_actors[cas], self)
            if(not suc) then self:Finish(); target:Remove(); ErrorNoHaltWithStack(err) end
          elseif(LaserLib.IsUnit(target)) then -- Trigger for units without action function
            self:Finish() -- When the entity is unit but does not have actor function
          else -- Otherwise must continue medium change. Reduce loops when hit dedicated units
            local mat = self:GetMaterialID(trace) -- Current extracted material as string
            self:Finish(false) -- Still tracing the beam
            local reflect = GetMaterialEntry(mat, g_reflect)
            if(reflect and not self.StRfract) then -- Just call reflection and get done with it..
              self:Reflect(trace, reflect[1]) -- Call reflection method
            else
              local refract, key = GetMaterialEntry(mat, g_refract)
              if(self.StRfract or (refract and key ~= merum.S[2])) then -- Needs to be refracted
                -- When we have refraction entry and are still tracing the beam
                if(refract) then -- When refraction entry is available do the thing
                  -- Calculated refraction ray. Reflect when not possible
                  local bnex, bsam, vdir = self:GetBoundaryEntity(refract[1], trace)
                  -- Check refraction medium boundary and perform according actions
                  if(bnex or bsam) then -- We have to change mediums
                    self:SetRefractEntity(trace.HitPos, vdir, target, refract, key)
                  else -- Divert the beam with the reflected ray
                    self:Divert(trace.HitPos, vdir)
                  end -- We cannot be able to refract as the requested beam is missing
                  -- Apply power ratio when requested
                  if(self.BrRefrac) then self:SetPowerRatio(refract[2]) end
                else self:Finish() end
                -- We are neither reflecting nor refracting and have hit a wall
              else self:Finish() end -- All triggers are processed
            end
          end
        end -- Comes from air then hits and refracts in water or starts in water
      elseif(trace.HitWorld) then
        if(self.IsRfract) then
          if(not trace.AllSolid) then
            -- Important thing is to consider what is the shape of the world entity
            -- We can either memorize the normal vector which will fail for different shapes
            -- We can either set the trace length insanely long will fail windows close to the ground
            -- Another trace is made here to account for these problems above
            -- Well the beam is still tracing
            self:Finish(false) -- Produce next ray
            -- Make sure that outer trace will always hit
            local org, nrm = self:GetNudge(trace.LengthLS + DATA.NUGE)
            self.VrDirect:Negate()
            -- Margin multiplier for trace back to find correct surface normal
            -- This is the only way to get the proper surface normal vector
            local tr = self:GetTrace(org, self.VrDirect, 2 * DATA.NUGE, DATA.FILTW, MASK_ALL)
            -- Store hit position and normal in beam temporary
            local nrm = Vector(tr.HitNormal); org:Set(tr.HitPos)
            -- Reverse direction of the normal to point inside transparent
            nrm:Negate(); self.VrDirect:Negate()
            -- Do the refraction according to medium boundary
            if(self.NvLength > 0) then
              if(not self:IsTraverse(org, nil, nrm, target)) then
                local vdir, bnex = self:Refract(org, self.VrDirect,
                                     nrm, merum.D[1][1], meair[1][1])
                if(bnex) then -- When the beam gets out of the medium
                  self:Divert(org, vdir, true)
                  self:SetMediumSours(meair)
                  -- Memorizing will help when beam traverses from world to no-collided entity
                  self:SetMediumMemory(merum.D, nil, nrm)
                else -- Get the trace ready to check the other side and register the location
                  self:Divert(org, vdir)
                end
              end -- We are already on red while traversing so do not redirect
            else self:Finish() end -- Exit now without redirecting
          else -- The beam ends inside a solid transparent medium
            local org = self:GetNudge(self.NvLength)
            self:RegisterNode(org, self.NvLength)
            self:Finish()
          end -- Apply power ratio when requested
          if(self.BrRefrac) then self:SetPowerRatio(merum.D[1][2]) end
        else
          if(cas and g_actors[cas]) then
            local suc, err = pcall(g_actors[cas], self)
            if(not suc) then self:Finish(); target:Remove(); ErrorNoHaltWithStack(err) end
          elseif(LaserLib.IsUnit(target)) then -- Trigger for units without action function
            self:Finish() -- When the entity is unit but does not have actor function
          else -- Otherwise bust continue medium change. Reduce loops when hit dedicated units
            local mat = self:GetMaterialID(trace) -- Current extracted material as string
            self:Finish(false) -- Still tracing the beam
            local reflect = GetMaterialEntry(mat, g_reflect)
            if(reflect and not self.StRfract) then
              self:Reflect(trace, reflect[1]) -- Call reflection method
            else
              local refract, key = GetMaterialEntry(mat, g_refract)
              if(self.StRfract or (refract and key ~= merum.S[2])) then -- Needs to be refracted
                -- When we have refraction entry and are still tracing the beam
                if(refract) then -- When refraction entry is available do the thing
                  -- Check whenever dispersion is enabled and try to decompose
                  self:SetSurfaceWorld(refract.Key or key, trace.Contents, trace)
                  -- Calculated refraction ray. Reflect when not possible
                  if(self.StRfract) then -- Laser is within the map water submerged
                    self.StRfract = false -- Lower the flag so no performance hit is present
                    self:Divert(trace.HitPos) -- Keep the same direction and initial origin
                  else -- Beam comes from the air and hits the water. Store water surface and refract
                    -- Get the trace ready to check the other side and point and register the location
                    local vdir, bnex = self:Refract(trace.HitPos, self.VrDirect,
                                         trace.HitNormal, merum.S[1][1], refract[1])
                    self:Divert(trace.HitPos, vdir)
                  end -- Need to make the traversed destination the new source
                  self:SetRefractWorld(refract, key)
                  -- Apply power ratio when requested
                  if(self.BrRefrac) then self:SetPowerRatio(refract[2]) end
                  -- We cannot be able to refract as the requested entry is missing
                else self:Finish() end
                -- All triggers when reflecting and refracting are processed
              else self:Finish() end -- Not traversing and have hit a wall
            end
          end -- We are neither hit a valid entity nor a map water
        end
      else self:Finish() end; self:Bounce() -- Refresh medium pass through information
    elseif(self.IsTrace and self.IsHoleGv) then
      if(self.NvLength > 0) then -- We were about to enter a black hole
        self:Bounce(); self:Divert(trace.HitPos) -- Reset the step for next iteration
        if(self.NvHoleLn ~= self.BmHoleLn) then self.NvHoleLn = self.BmHoleLn end
      else self:Finish() end
    else
      self:Finish()
    end -- Trace did not hit anything to be bounced off from
  until(self:IsFinish())
  -- Clear the water trigger refraction flag
  self:ClearWater()
  -- The beam ends inside transparent entity
  if(not self:IsNode()) then self.BmTarget = nil; return self end
  -- Update the sources and trigger the hit reports
  self:UpdateSource()
  -- Return what did the beam hit and stuff
  return self
end

function LaserLib.NumSlider(panel, convar, nmin, nmax, ndef, ndig)
  if(SERVER) then return end
  local sTool = DATA.TOOL -- Read the tool name directly
  local cV = GetConVar(sTool.."_"..convar)
  if(not cV) then ErrorNoHaltWithStack("Convar missing: "..convar); return end
  local sT = ("tool."..sTool.."."..convar)
  local sN, sH = cV:GetName(), cV:GetHelpText()
  local sB, sC = language.GetPhrase(sT), language.GetPhrase(sT.."_con")
  local pItem = panel:NumSlider(sC, sN, nmin or cV:GetMin(), nmax or cV:GetMax(), ndig or 5)
        pItem:SetTooltip((sB == sT) and sH or sB); pItem:SetDefaultValue(ndef or cV:GetDefault())
  return pItem -- Return created panel
end

function LaserLib.CheckBox(panel, convar)
  if(SERVER) then return end
  local sTool = DATA.TOOL -- Read the tool name directly
  local cV = GetConVar(sTool.."_"..convar)
  if(not cV) then ErrorNoHaltWithStack("Convar missing: "..convar); return end
  local sT = ("tool."..sTool.."."..convar)
  local sN, sH = cV:GetName(), cV:GetHelpText()
  local sB = language.GetPhrase(sT)
  local sA = language.GetPhrase(sT.."_con")
  local pItem = panel:CheckBox(sA, sN)
        pItem:SetTooltip((sB == sT) and sH or sB)
  function pItem.Label:DoRightClick()
    SetClipboardText(self:GetValue())
  end
  return pItem -- Return created panel
end

function LaserLib.ComboBoxString(panel, convar, nameset)
  if(SERVER) then return end
  local sTool = DATA.TOOL -- Read the tool name directly
  local sVar  = GetConVar(sTool.."_"..convar):GetString()
  local sBase = language.GetPhrase("tool."..sTool.."."..convar.."_con")
  local sHint = language.GetPhrase("tool."..sTool.."."..convar)
  local pItem, pName = panel:ComboBox(sBase, sTool.."_"..convar)
  pItem:SetTooltip(sHint); pName:SetTooltip(sHint)
  pItem:SetSortItems(true); pItem:Dock(TOP); pItem:SetTall(22)
  for key, row in pairs(list.GetForEdit(nameset)) do
    local bS = (sVar == row.name)
    local sN = language.GetPhrase(key)
    local sI = LaserLib.GetIcon(row.icon)
    pItem:AddChoice(sN, row.name, bS, sI)
  end
  function pName:DoRightClick()
    SetClipboardText(self:GetValue())
  end
  function pItem:DoRightClick()
    local vN = pName:GetValue()
    local iD = self:GetSelectedID()
    local vT = self:GetOptionText(iD)
    local vD = self:GetOptionData(iD)
    SetClipboardText("["..vN..iD.."]:["..vT.."]["..vD.."]")
  end
  return pItem, pName
end

-- https://github.com/Facepunch/garrysmod/tree/master/garrysmod/resource/localization/en
function LaserLib.SetupComboBools()
  if(SERVER) then return end

  table.Empty(list.GetForEdit("LaserEmitterComboBools"))
  list.Set("LaserEmitterComboBools", "<Empty>", {name = 0, icon = "stop" })
  list.Set("LaserEmitterComboBools",  "False" , {name = 1, icon = "cross"})
  list.Set("LaserEmitterComboBools",  "True"  , {name = 2, icon = "tick" })
end

function LaserLib.SetupMaterials()
  if(SERVER) then return end

  language.Add("laser.cable.crystal_beam1"   , "Crystal Beam Cable")
  language.Add("laser.cable.cable1"          , "Cable Class 1"     )
  language.Add("laser.cable.cable2"          , "Cable Class 2"     )
  language.Add("laser.effects.emptool"       , "Alyx EMP"          )
  language.Add("laser.splodearc.sheet"       , "Splodearc Sheet"   )
  language.Add("laser.warp.sheet"            , "Warp Sheet"        )
  language.Add("laser.ropematerial.redlaser" , "Rope Red Laser"    )
  language.Add("laser.ropematerial.blue_elec", "Rope Blue Electric")
  language.Add("laser.effects.redlaser1"     , "Red Laser Effect"  )
  language.Add("laser.effects.bluelaser1"    , "Blue Laser Effect" )
  language.Add("laser.effects.redshader"     , "Red Shader"        )
  language.Add("laser.effects.whiteshader"   , "White Shader"      )
  language.Add("laser.effects.shield"        , "Combine Shield"    )
  language.Add("laser.effects.wframe"        , "Wireframe"         )
  language.Add("laser.effects.predator"      , "Predator"          )

  table.Empty(list.GetForEdit("LaserEmitterMaterials"))
  list.Set("LaserEmitterMaterials", "#laser.cable.cable1"          , {name = "cable/cable"                        , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.cable.cable2"          , {name = "cable/cable2"                       , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.splodearc.sheet"       , {name = "models/effects/splodearc_sheet"     , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.warp.sheet"            , {name = "models/props_lab/warp_sheet"        , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.cable.crystal_beam1"   , {name = "cable/crystal_beam1"                , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.ropematerial.redlaser" , {name = "cable/redlaser"                     , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.ropematerial.blue_elec", {name = "cable/blue_elec"                    , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.effects.emptool"       , {name = "models/alyx/emptool_glow"           , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.effects.redlaser1"     , {name = "effects/redlaser1"                  , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.effects.bluelaser1"    , {name = "effects/bluelaser1"                 , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.effects.redshader"     , {name = "models/shadertest/shader4"          , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.effects.whiteshader"   , {name = "models/shadertest/shader3"          , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.effects.shield"        , {name = "models/props_combine/com_shield001a", icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.effects.wframe"        , {name = "models/wireframe"                   , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#laser.effects.predator"      , {name = "models/shadertest/predator"         , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#ropematerial.xbeam"          , {name = "cable/xbeam"                        , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#ropematerial.physbeam"       , {name = "cable/physbeam"                     , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#ropematerial.hydra"          , {name = "cable/hydra"                        , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.plasma"                , {name = "trails/plasma"                      , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.electric"              , {name = "trails/electric"                    , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.smoke"                 , {name = "trails/smoke"                       , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.laser"                 , {name = "trails/laser"                       , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.love"                  , {name = "trails/love"                        , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.lol"                   , {name = "trails/lol"                         , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.beam_generic01"        , {name = "effects/beam_generic01"             , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.beam001_blu"           , {name = "effects/beam001_blu"                , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.beam001_red"           , {name = "effects/beam001_red"                , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.beam001_white"         , {name = "effects/beam001_white"              , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.repair_claw_trail_blue", {name = "effects/repair_claw_trail_blue"     , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.repair_claw_trail_red" , {name = "effects/repair_claw_trail_red"      , icon = "palette"})
  list.Set("LaserEmitterMaterials", "#trail.australiumtrail_red"   , {name = "effects/australiumtrail_red"        , icon = "palette"})
end

function LaserLib.SetupModels()
  if(SERVER) then return end

  local moar = {
    {"models/props_lab/tpplug.mdl"},
    {"models/hunter/plates/plate.mdl"},
    {"models/props_junk/flare.mdl",90},
    {"models/props_lab/jar01a.mdl",90},
    {"models/props_lab/jar01b.mdl",90},
    {"models/props_junk/popcan01a.mdl",90},
    {"models/props_c17/pottery01a.mdl",90},
    {"models/props_c17/pottery02a.mdl",90},
    {"models/props_c17/pottery03a.mdl",90},
    {"models/props_c17/pottery04a.mdl",90},
    {"models/props_c17/pottery05a.mdl",90},
    {"models/jaanus/thruster_flat.mdl",90},
    {"models/props_combine/breenlight.mdl",-90},
    {"models/props_junk/trafficcone001a.mdl",90},
    {"models/hunter/blocks/cube025x025x025.mdl"},
    {"models/props_phx2/garbage_metalcan001a.mdl",-90},
    {"models/props_combine/headcrabcannister01a_skybox.mdl",180}
  }

  if(IsMounted("portal")) then -- Portal
    table.insert(moar, {"models/props_bts/rocket.mdl"})
    table.insert(moar, {"models/props/cake/cake.mdl",90})
    table.insert(moar, {"models/props/water_bottle/water_bottle.mdl",90})
    table.insert(moar, {"models/props_bts/projector.mdl",0,"1,-10,5","0,-1,0"})
    table.insert(moar, {"models/props/laser_emitter.mdl",0,"29,0,-14","1,0,0"})
    table.insert(moar, {"models/props/laser_emitter_center.mdl",0,"29,0,0","1,0,0"})
    table.insert(moar, {"models/props_bts/glados_ball_reference.mdl",0,"0,15,0","0,1,0"})
    table.insert(moar, {"models/props/pc_case02/pc_case02.mdl",0,"-0.2,2.4,-9.2","1,0,0"})
  end

  if(IsMounted("portal2")) then -- Portal 2
    table.insert(moar, {"models/props/reflection_cube.mdl"})
    table.insert(moar, {"models/br_debris/deb_s8_cube.mdl"})
    table.insert(moar, {"models/props/laser_catcher_center.mdl",0,"23.7,0,0","1,0,0"})
    table.insert(moar, {"models/npcs/monsters/monster_a_cube.mdl",0,"13,0,18","0,0,1"})
    table.insert(moar, {"models/npcs/turret/turret.mdl",0,"12,0,36.75","1,0,0"})
    table.insert(moar, {"models/npcs/turret/turret_skeleton.mdl",0,"12,0,36.75","1,0,0"})
    table.insert(moar, {"models/traincar_interior/traincar_cube_bl.mdl",0,"0,16,12.45","0,1,0"})
    table.insert(moar, {"models/props/security_camera_prop_reference.mdl",0,"38.6,-0.34,-13.8","1,0,0"})
    table.insert(moar, {"models/props_mall/cage_light_fixture.mdl",0,"0,5.17,-8.33","0,0,-1"})
  end

  if(IsMounted("portal") or IsMounted("portal2")) then -- Some models repeat
    table.insert(moar, {"models/props/turret_01.mdl",0,"12,0,36.75","1,0,0"})
    table.insert(moar, {"models/weapons/w_portalgun.mdl",0,"-20,-0.7,-0.3","-1,0,0"})
    table.insert(moar, {"models/props/radio_reference.mdl",0,"0,3.65,14.24","0,0,1"})
  end

  if(IsMounted("hl2")) then -- HL2
    table.insert(moar, {"models/items/ar2_grenade.mdl"})
    table.insert(moar, {"models/props_lab/huladoll.mdl",90})
    table.insert(moar, {"models/weapons/w_missile_closed.mdl"})
    table.insert(moar, {"models/weapons/w_missile_launch.mdl"})
    table.insert(moar, {"models/props_c17/canister01a.mdl",90})
    table.insert(moar, {"models/props_combine/weaponstripper.mdl"})
    table.insert(moar, {"models/items/combine_rifle_ammo01.mdl",90})
    table.insert(moar, {"models/props_borealis/bluebarrel001.mdl",90})
    table.insert(moar, {"models/props_c17/canister_propane01a.mdl",90})
    table.insert(moar, {"models/props_borealis/door_wheel001a.mdl",180})
    table.insert(moar, {"models/items/combine_rifle_cartridge01.mdl",-90})
    table.insert(moar, {"models/props_trainstation/trashcan_indoor001b.mdl",-90})
    table.insert(moar, {"models/props_lab/reciever01b.mdl",0,"-7.12,-6.56,0.35","-1,0,0"})
    table.insert(moar, {"models/props_c17/trappropeller_lever.mdl",0,"0,-6,-0.15","0,-1,0"})
  end

  if(IsMounted("dod")) then -- DoD
    table.insert(moar, {"models/weapons/w_smoke_ger.mdl",-90})
  end

  if(IsMounted("ep2")) then -- HL2 EP2
    table.insert(moar, {"models/props_junk/gnome.mdl",0,"-3,0.94,6","-1,0,0"})
  end

  if(IsMounted("cstrike")) then -- Counter-Strike Source
    table.insert(moar, {"models/props/de_nuke/emergency_lighta.mdl",90})
  end

  if(IsMounted("left4dead")) then -- Left 4 Dead
    table.insert(moar, {"models/props_unique/airport/line_post.mdl",90})
    table.insert(moar, {"models/props_street/firehydrant.mdl",0,"-0.081,0.052,39.31","0,0,1"})
  end

  if(IsMounted("tf")) then -- Team Fortress 2
    table.insert(moar, {"models/props_hydro/road_bumper01.mdl",90})
  end

  if(WireLib) then -- Make these model available only if the player has Wire
    table.insert(moar, {"models/led2.mdl", 90})
    table.insert(moar, {"models/venompapa/wirecdlock.mdl", 90})
    table.insert(moar, {"models/jaanus/wiretool/wiretool_siren.mdl", 90})
    table.insert(moar, {"models/jaanus/wiretool/wiretool_range.mdl", 90})
    table.insert(moar, {"models/jaanus/wiretool/wiretool_beamcaster.mdl", 90})
    table.insert(moar, {"models/jaanus/wiretool/wiretool_grabber_forcer.mdl", 90})
  end

  -- Automatic model array population. Add models in the list above
  table.Empty(list.GetForEdit("LaserEmitterModels"))

  local pref = (DATA.TOOL.."_")
  for idx = 1, #moar do
    local rec = moar[idx]
    local mod =  tostring(rec[1]  or "")
    local ang = (tonumber(rec[2]) or 0 )
    local org =  tostring(rec[3]  or "")
    local dir =  tostring(rec[4]  or "")
    table.Empty(rec)
    rec[pref.."angle" ] = ang
    rec[pref.."origin"] = org
    rec[pref.."direct"] = dir
    list.Set("LaserEmitterModels", mod, rec)
  end
end

-- https://heyter.github.io/js-famfamfam-search/
function LaserLib.SetupDissolveTypes()
  if(SERVER) then return end

  language.Add("dissolvetype.energy"       , "AR2 style")
  language.Add("dissolvetype.heavyelectric", "Heavy electric")
  language.Add("dissolvetype.lightelectric", "Light electric")
  language.Add("dissolvetype.core"         , "Core Effect")

  table.Empty(list.GetForEdit("LaserDissolveTypes"))
  list.Set("LaserDissolveTypes", "#dissolvetype.energy"       , {name = "energy"   , icon = "transmit" })
  list.Set("LaserDissolveTypes", "#dissolvetype.heavyElectric", {name = "heavyelec", icon = "lightning"})
  list.Set("LaserDissolveTypes", "#dissolvetype.lightElectric", {name = "lightelec", icon = "lightbulb"})
  list.Set("LaserDissolveTypes", "#dissolvetype.core"         , {name = "core"     , icon = "ruby"     })
end

function LaserLib.SetupSoundEffects()
  if(SERVER) then return end

  language.Add("sound.none"              , "None")
  language.Add("sound.alyxemp"           , "Alyx EMP")
  language.Add("sound.weld1"             , "Weld 1")
  language.Add("sound.weld2"             , "Weld 2")
  language.Add("sound.electricexplosion1", "Electric Explosion 1")
  language.Add("sound.electricexplosion2", "Electric Explosion 2")
  language.Add("sound.electricexplosion3", "Electric Explosion 3")
  language.Add("sound.electricexplosion4", "Electric Explosion 4")
  language.Add("sound.electricexplosion5", "Electric Explosion 5")
  language.Add("sound.disintegrate1"     , "Disintegrate 1")
  language.Add("sound.disintegrate2"     , "Disintegrate 2")
  language.Add("sound.disintegrate3"     , "Disintegrate 3")
  language.Add("sound.disintegrate4"     , "Disintegrate 4")
  language.Add("sound.zapper"            , "Zapper")

  local moar = {
    {"#sound.none"              , ""},
    {"#sound.alyxemp"           , "AlyxEMP.Charge"},
    {"#sound.weld1"             , "ambient/energy/weld1.wav"},
    {"#sound.weld2"             , "ambient/energy/weld2.wav"},
    {"#sound.electricexplosion1", "ambient/levels/labs/electric_explosion1.wav"},
    {"#sound.electricexplosion2", "ambient/levels/labs/electric_explosion2.wav"},
    {"#sound.electricexplosion3", "ambient/levels/labs/electric_explosion3.wav"},
    {"#sound.electricexplosion4", "ambient/levels/labs/electric_explosion4.wav"},
    {"#sound.electricexplosion5", "ambient/levels/labs/electric_explosion5.wav"},
    {"#sound.disintegrate1"     , "ambient/levels/citadel/weapon_disintegrate1.wav"},
    {"#sound.disintegrate2"     , "ambient/levels/citadel/weapon_disintegrate2.wav"},
    {"#sound.disintegrate3"     , "ambient/levels/citadel/weapon_disintegrate3.wav"},
    {"#sound.disintegrate4"     , "ambient/levels/citadel/weapon_disintegrate4.wav"},
    {"#sound.zapper"            , "ambient/levels/citadel/zapper_warmup1.wav"}
  }

  table.Empty(list.GetForEdit("LaserStartSounds"))
  table.Empty(list.GetForEdit("LaserStopSounds"))
  table.Empty(list.GetForEdit("LaserKillSounds"))
  for idx = 1, #moar do
    local rec = moar[idx]
    local nam = tostring(rec[1] or "")
    local esn = tostring(rec[2] or "")
    list.Set("LaserStartSounds", nam, {name = esn, icon = "sound_add"   })
    list.Set("LaserStopSounds" , nam, {name = esn, icon = "sound_delete"})
    list.Set("LaserKillSounds" , nam, {name = esn, icon = "sound_mute"  })
  end
end

--[[
 * Creates panel control options function
 * sDir > Control panel tab name
 * sSub > Control panel type
 * fFoo > Control panel handler function
 * Usage: LaserLib.Controls("Utilities", "User", setupUserSettings)
]]
function LaserLib.Controls(sDir, sSub, fFoo)
  if(SERVER) then return end
  local tBar, fCap = DATA.CAPB, DATA.CAPSF -- Third argument controls the behavior
  local sDir, sSub = tostring(sDir):lower(), tostring(sSub):lower()
  local bS, lDir = pcall(fCap, sDir); if(not bS) then return end
  local bS, lSub = pcall(fCap, sSub); if(not bS) then return end
  local sKey, sHoo = (DATA.TOOL.."%s_%s"):format(sDir, sSub), "PopulateToolMenu"
  if(fFoo) then
    if(not tBar[sDir]) then tBar[sDir] = {} end; tBar[sDir][sSub] = fFoo
    hook.Remove(sHoo, sKey); hook.Add(sHoo, sKey, function()
      spawnmenu.AddToolMenuOption(lDir, lSub, sKey,
        language.GetPhrase("tool."..DATA.TOOL..".name"), "", "", fFoo) end)
  else
    if(not tBar[sDir]) then return end -- Control class not present
    return tBar[sDir][sSub] -- Return what is stored in
  end
end

if(CLIENT) then
  -- https://wiki.facepunch.com/gmod/3D_Rendering_Hooks
  hook.Add("PostDrawHUD", DATA.TOOL.."_grab_draw", -- Physgun draw beam assist
    function() -- Handles drawing the assist when user holds laser unit
      local ply = LocalPlayer(); if(not LaserLib.IsValid(ply)) then return end
      local ray = ply:GetInfoNum(DATA.TOOL.."_rayassist", 0); if(ray <= 0) then return end
      local wgn = ply:GetActiveWeapon(); if(not LaserLib.IsValid(wgn)) then return end
      if(wgn:GetClass() ~= "weapon_physgun") then return end -- Not holding physgun
      local tr = ply:GetEyeTrace(); if(not (tr and tr.Hit)) then return end
      local tre = tr.Entity; if(not LaserLib.IsValid(tre)) then return end
      if(tre:GetClass():find("gmod_laser", 1, true)) then -- For all laser units
        local vor, vdr = LaserLib.GetTransformUnit(tre) -- Read unit transform
        vor, vdr = (vor or tr.HitPos), (vdr or tr.HitNormal) -- Fail-safe rays4
        LaserLib.DrawAssist(vor, vdr, ray, tre, ply) -- Convert to world-space
      end
  end)
end

CheckMaterials(DATA.REFLECT, 7)
CheckMaterials(DATA.REFRACT, 6)

ConfigureHookRegistry(DATA.BLHOLE, "sp_black_hole")

include(DATA.TOOL.."/cutter.lua") -- Cutting props with the beam

--[[ When every needed function is defined lock the library
 * In this case nobody will be able to add or remove anything
 * Any attempt to add new stuff after this will result in an error
]]
LaserLib.__newindex = function(t, k, v)
  local g = debug.getinfo(2)
  local k = (isstring(k) and ("\""..k.."\"") or tostring(k))
  local s = "["..tostring(g.short_src or g.source).."]"
  local n = "["..tostring(g.currentline or g.lastlinedefined).."]"
  error("Library is locked ["..k.."] = "..tostring(v).." at "..s.." line "..n)
end
