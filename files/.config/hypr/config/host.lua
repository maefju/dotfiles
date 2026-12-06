-- Per-machine settings: loads config/hosts/<hostname>.lua if it exists.
-- Runs right after variables.lua, so host files can override those defaults.

local function read_hostname()
    local f = io.open("/etc/hostname")
    if not f then return "" end
    local h = f:read("l") or ""
    f:close()
    return (h:gsub("%s", ""))
end

HOSTNAME = read_hostname()

-- Returns the outputs from `candidates` (in that order) that have a display plugged in,
-- read from /sys/class/drm/card*-<output>/status. Host files use it to pick MONITOR1..3.
-- Evaluated on config load/reload, so run `hyprctl reload` after hotplugging.
function CONNECTED_OUTPUTS(candidates)
    local result = {}
    for _, out in ipairs(candidates) do
        for card = 0, 3 do
            local f = io.open("/sys/class/drm/card" .. card .. "-" .. out .. "/status")
            if f then
                local status = f:read("l")
                f:close()
                if status == "connected" then
                    table.insert(result, out)
                    break
                end
            end
        end
    end
    return result
end

local module = "config.hosts." .. HOSTNAME
local ok, err = pcall(require, module)
-- A missing host file is fine (generic defaults); real errors inside one are not.
if not ok and not tostring(err):find("module '" .. module .. "' not found", 1, true) then
    error(err, 0)
end
