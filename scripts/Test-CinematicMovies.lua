-- Exercise the production end-game movie wrapper without loading the screen UI.
local file = assert(io.open("src/UI/inGame/EndGameMenu_CAI.lua", "r"))
local source = file:read("*a")
file:close()
local first = assert(source:find("--#Described movie selection", 1, true))
local last = assert(source:find("--#End of described movie selection", first, true))
local wrapper = source:sub(first, last - 1)
local count = 0
local function check(value, message)
    count = count + 1
    assert(value, message)
end
local function create(language)
    local captured
    local options = { language = language }
    local env = setmetatable({
        Options = { GetAppOption = function(section, key)
            check(section == "Language" and key == "AudioLanguage", "Use spoken language setting")
            return options.language
        end },
        Locale = { GetAudioLanguages = function()
            return {
                { AudioLanguage = 12, Locale = "en_US" },
                { AudioLanguage = 7, Locale = "de_DE" },
                { AudioLanguage = "Spanish(Spain)", Locale = "es_ES" },
            }
        end },
        WrapFunc = function(orig, fn) return function(...) return fn(orig, ...) end end,
        View = function(data) captured = data; return "native-result" end,
    }, { __index = _G })
    assert(load(wrapper, "cinematic movie wrapper", "t", env))()
    return env, options, function() return captured end
end
for _, movie in ipairs({ "BlackDeath", "WarMachine" }) do
    local env, options, captured = create(12)
    local style = { Movie = "XP2Victory_" .. movie .. ".bk2", SndStart = " ", SndStop = " ", Color = 123 }
    local data = { RibbonStyle = style, PlayerPortrait = "portrait", score = 42 }
    check(env.View(data) == "native-result", "Preserve native return")
    local selected = captured()
    check(selected ~= data and selected.RibbonStyle ~= style, "Do not mutate shared data/style")
    check(selected.RibbonStyle.Movie == "CAI_" .. movie .. "_en_US.bk2", "Select described English movie")
    check(style.Movie == "XP2Victory_" .. movie .. ".bk2", "Original filename intact")
    check(selected.RibbonStyle.SndStart == style.SndStart and selected.RibbonStyle.SndStop == style.SndStop, "Preserve sound callbacks")
    check(selected.PlayerPortrait == data.PlayerPortrait and selected.score == data.score and selected.RibbonStyle.Color == style.Color, "Preserve view fields")
    for _, language in ipairs({ 7, 999 }) do
        options.language = language
        env.View(data)
        check(captured() == data, "Other/unknown languages retain original data/movie")
    end
    options.language = "Spanish(Spain)"
    env.View(data)
    check(captured().RibbonStyle.Movie == "CAI_" .. movie .. "_es_ES.bk2", "Select described Spanish movie")
    check(style.Movie == "XP2Victory_" .. movie .. ".bk2", "Original filename intact after Spanish view")
    options.language = 12
    env.View(data)
    check(captured().RibbonStyle.Movie == "CAI_" .. movie .. "_en_US.bk2", "Read language live on next view")
end
for _, movie in ipairs({ "Defeat.bk2", function() return "XP2Victory_BlackDeath.bk2" end, false }) do
    local env, options, captured = create(12)
    local data = { RibbonStyle = { Movie = movie } }
    env.View(data)
    check(captured() == data, "Preserve unrelated, functional, or absent native movie selection")
end
print("Cinematic movie selection: " .. count .. " assertions passed")
