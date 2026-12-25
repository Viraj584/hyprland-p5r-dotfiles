-- Look and feel configuration

local scarlet = "rgb(ff394e)"
local crimson = "rgb(b81832)"
local ink = "rgb(100e12)"
local charcoal = "rgb(453b45)"
local ivory = "rgb(fff7ee)"

hl.config({
    general = {
        allow_tearing = true,
        gaps_in = 3,
        gaps_out = 8,
        border_size = 2,
        extend_border_grab_area = 10,
        resize_on_border = true,
        col = {
            active_border = {
                colors = { scarlet, crimson },
                angle = 45,
            },
            inactive_border = charcoal,
        },
    },
    group = {
        col = {
            border_active = scarlet,
            border_inactive = charcoal,
            border_locked_active = ivory,
            border_locked_inactive = charcoal,
        },
        groupbar = {
            text_color = ink,
            text_color_inactive = ivory,
            text_color_locked_active = ink,
            text_color_locked_inactive = ivory,
            col = {
                active = scarlet,
                inactive = charcoal,
                locked_active = ivory,
                locked_inactive = charcoal,
            },
        },
    },
    decoration = {
        dim_special = 0.3,
        rounding = 2,
        active_opacity = 0.94,
        inactive_opacity = 0.84,
        fullscreen_opacity = 1,
        blur = {
            enabled = false,
        },
        shadow = {
            enabled = false,
        },
    },
})
