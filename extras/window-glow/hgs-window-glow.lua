-- Glow around the active window, in the current theme's active border color.
-- Hyprland's own decoration.glow is drawn inside the window, so this uses a
-- colored shadow. Themes load before this file, so the color follows them.
local glow_range = 16 -- Halo size in pixels (0-100).
local glow_falloff = 2 -- 1 = wide and soft, 4 = tight against the window.
local glow_alpha = "a6" -- Opacity in hex: 73 = 45%, a6 = 65%, e6 = 90%.
local inactive_dim = 0.15 -- 0.0 = no dimming of inactive windows.

local function glow_color()
  local border = hl.get_config("general.col.active_border")
  local colors = {}
  for _, color in ipairs(type(border) == "table" and border.colors or {}) do
    -- Hyprland returns 0xAARRGGBB; keep the RGB part and use our own opacity.
    local rgb = tostring(color):match("^0x%x%x(%x%x%x%x%x%x)$")
    if rgb then
      colors[#colors + 1] = "rgba(" .. rgb .. glow_alpha .. ")"
    end
  end
  if #colors == 0 then
    return "rgba(33ccff" .. glow_alpha .. ")"
  end
  return { colors = colors, angle = border.angle or 0 }
end

hl.config({
  decoration = {
    shadow = {
      enabled = true,
      range = glow_range,
      render_power = glow_falloff,
      color = glow_color(),
      color_inactive = "rgba(00000000)",
    },
    dim_inactive = inactive_dim > 0,
    dim_strength = inactive_dim,
  },
})

-- Fade the border, glow and dimming together when focus moves: an immediate
-- start and a soft landing. Speed is in tenths of a second.
local focus_speed = 4
hl.curve("hgsGlow", { type = "bezier", points = { { 0.33, 1 }, { 0.68, 1 } } })
for _, leaf in ipairs({ "border", "fadeShadow", "fadeDim" }) do
  hl.animation({ leaf = leaf, enabled = true, speed = focus_speed, bezier = "hgsGlow" })
end
