-- @twig: 細い縁と、やわらかい角。影とぼかしは使わない（古いノートでも軽いまま）。
-- 自分の好みは ~/.config/hypr/looknfeel.lua に書けば、そちらが勝つ。
hl.config({
  general = {
    border_size = 1,
    col = { active_border = "rgba(f5f5f78c)", inactive_border = "rgba(f5f5f724)" },
  },
  decoration = {
    rounding = 12,
    shadow = { enabled = false },
    blur = { enabled = false },
  },
  group = {
    col = { border_active = "rgba(f5f5f78c)", border_inactive = "rgba(f5f5f724)" },
    groupbar = {
      text_color = "rgb(F5F5F7)",
      text_color_inactive = "rgb(8E8E96)",
      gradient_rounding = 8,
      col = { active = "rgb(2F2F35)", inactive = "rgb(111113)" },
    },
  },
  misc = { background_color = "rgb(000000)" },
})
