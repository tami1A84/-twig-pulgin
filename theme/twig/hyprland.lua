-- @twig: 細い縁と、やわらかい角。影とぼかしは使わない（古いノートでも軽いまま）。
-- 自分の好みは ~/.config/hypr/looknfeel.lua に書けば、そちらが勝つ。
hl.config({
  general = {
    border_size = 1,
    col = { active_border = "rgba(1114188c)", inactive_border = "rgba(1114181f)" },
  },
  decoration = {
    rounding = 12,
    shadow = { enabled = false },
    blur = { enabled = false },
  },
  group = {
    col = { border_active = "rgba(1114188c)", border_inactive = "rgba(1114181f)" },
    groupbar = {
      text_color = "rgb(111418)",
      text_color_inactive = "rgb(6A7078)",
      gradient_rounding = 8,
      col = { active = "rgb(DEDEE4)", inactive = "rgb(F5F5F7)" },
    },
  },
  misc = { background_color = "rgb(FFFFFF)" },
})
