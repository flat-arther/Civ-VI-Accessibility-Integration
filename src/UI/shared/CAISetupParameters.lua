-- Matching configuration-parameter contracts used by frontend setup screens.
CAISetupParameters = {}

function CAISetupParameters.Compare(a, b)
    if (a.SortIndex or 0) ~= (b.SortIndex or 0) then
        return (a.SortIndex or 0) < (b.SortIndex or 0)
    end
    return Locale.Compare(a.Name or "", b.Name or "") == -1
end

function CAISetupParameters.ValueMatches(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    if a.QueryId ~= nil or b.QueryId ~= nil then
        return a.QueryId == b.QueryId and a.QueryIndex == b.QueryIndex
    end
    return a.Value == b.Value
end

function CAISetupParameters.InvalidReason(value)
    if not value or not value.Invalid then return "" end
    local reason = value.InvalidReason or "LOC_SETUP_ERROR_INVALID_OPTION"
    if reason == "" then return "" end
    return Locale.Lookup(reason)
end

-- PlayerStandardColors.xml plus neutral gray. Match the displayed RGB so
-- custom jerseys and accessibility palettes also get a color description.
local colorSamples = {
    { 229, 117, 116, "LOC_CAI_SWATCH_SALMON" },
    { 202, 20, 21, "LOC_CAI_SWATCH_RED" },
    { 120, 0, 1, "LOC_CAI_SWATCH_DARK_RED" },
    { 255, 178, 60, "LOC_CAI_SWATCH_LIGHT_ORANGE" },
    { 255, 129, 18, "LOC_CAI_SWATCH_ORANGE" },
    { 120, 61, 2, "LOC_CAI_SWATCH_BROWN" },
    { 234, 225, 157, "LOC_CAI_SWATCH_PALE_YELLOW" },
    { 247, 216, 1, "LOC_CAI_SWATCH_GOLD" },
    { 134, 114, 2, "LOC_CAI_SWATCH_OLIVE" },
    { 121, 224, 119, "LOC_CAI_SWATCH_LIGHT_GREEN" },
    { 97, 191, 34, "LOC_CAI_SWATCH_GREEN" },
    { 21, 108, 48, "LOC_CAI_SWATCH_DARK_GREEN" },
    { 125, 236, 227, "LOC_CAI_SWATCH_LIGHT_TURQUOISE" },
    { 0, 192, 155, "LOC_CAI_SWATCH_TURQUOISE" },
    { 1, 79, 81, "LOC_CAI_SWATCH_TEAL" },
    { 116, 163, 243, "LOC_CAI_SWATCH_LIGHT_BLUE" },
    { 0, 79, 206, "LOC_CAI_SWATCH_BLUE" },
    { 1, 42, 108, "LOC_CAI_SWATCH_DARK_BLUE" },
    { 183, 128, 230, "LOC_CAI_SWATCH_LILAC" },
    { 109, 0, 205, "LOC_CAI_SWATCH_PURPLE" },
    { 55, 0, 101, "LOC_CAI_SWATCH_DARK_PURPLE" },
    { 255, 153, 255, "LOC_CAI_SWATCH_PINK" },
    { 255, 0, 255, "LOC_CAI_SWATCH_MAGENTA" },
    { 117, 0, 115, "LOC_CAI_SWATCH_DARK_MAGENTA" },
    { 249, 249, 249, "LOC_CAI_SWATCH_WHITE" },
    { 83, 83, 83, "LOC_CAI_SWATCH_DARK_GRAY" },
    { 174, 174, 174, "LOC_CAI_SWATCH_LIGHT_GRAY" },
    { 24, 24, 24, "LOC_CAI_SWATCH_BLACK" },
    { 128, 128, 128, "LOC_CAI_SWATCH_GRAY" },
}

local function ColorName(value)
    local r, g, b = UI.GetColorChannels(value)
    local nearest, best = nil, math.huge
    for _, sample in ipairs(colorSamples) do
        local distance = (r - sample[1])^2 + (g - sample[2])^2 + (b - sample[3])^2
        if distance < best then
            nearest, best = sample[4], distance
            if best == 0 then break end
        end
    end
    return Locale.Lookup(nearest)
end

function CAISetupParameters.ColorLabel(alternate, background, emblem)
    return Locale.Lookup("LOC_CAI_COLOR_PAIR", alternate + 1, ColorName(emblem), ColorName(background))
end

function CAISetupParameters.BuildColorOptions(colorType, colorParam)
    local options, selected = {}, 0
    if not colorType then return options, selected end
    local current = colorParam and colorParam.Value or 0
    for alternate = 0, 3 do
        local background, emblem = UI.GetPlayerColorValues(colorType, alternate)
        if background and emblem and background ~= 0 and emblem ~= 0 then
            options[#options + 1] = {
                label = CAISetupParameters.ColorLabel(alternate, background, emblem),
                value = alternate,
            }
            if alternate == current then selected = #options end
        end
    end
    return options, selected
end
