-- Gaming PC (NVIDIA)

BROWSER         = "firefox"

-- Primary = first connected output in this priority list, then secondary, ...
-- ASUS on DP-1 wins when present; otherwise the LG on HDMI becomes primary.
local connected = CONNECTED_OUTPUTS({ "DP-1", "HDMI-A-1", "HDMI-A-2", "DP-2", "DP-3" })
MONITOR1        = connected[1] or "DP-1"
MONITOR2        = connected[2] or ""
MONITOR3        = connected[3] or ""
PRIMARY_MONITOR = MONITOR1

-- Main monitor — ASUS PG27UCDM
hl.monitor({ output = "DP-1", mode = "3840x2160@240", position = "0x0", scale = 1.666667, vrr = 2, bitdepth = 10 })
-- LG 4K 120Hz (HDMI 2.1)
hl.monitor({ output = "HDMI-A-1", mode = "3840x2160@120", position = "auto", scale = 1.666667, vrr = 2 })
hl.monitor({ output = "HDMI-A-2", mode = "3840x2160@120", position = "auto", scale = 1.666667, vrr = 2 })
-- Secondary monitor
hl.monitor({ output = "DP-2", mode = "preferred", position = "auto-right", scale = 1 })
