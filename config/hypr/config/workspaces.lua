-- Workspace rules wiki https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- Add your workspace rules here. Increment the workspace number as you go. Do not have duplicate workspaces.
hl.workspace_rule({ workspace = "1", monitor = MONITOR1, default = true, persistent = true })
hl.workspace_rule({ workspace = "2", monitor = MONITOR1, persistent = true })
hl.workspace_rule({ workspace = "3", monitor = MONITOR1, persistent = true })
-- hl.workspace_rule({ workspace = "4", monitor = MONITOR2, default = true, persistent = true })
-- hl.workspace_rule({ workspace = "5", monitor = MONITOR2, default = true, persistent = true })
-- hl.workspace_rule({ workspace = "6", monitor = MONITOR2, default = true, persistent = true })

-- For other layouts such as scrolling, see example below
-- hl.workspace_rule({ workspace = "1", monitor = MONITOR1, default = true, persistent = true, layout = "scrolling" })

-- Retire the named workspace left in running sessions by the old game rules.
hl.on("config.reloaded", function()
    local old = hl.get_workspace("name:gaming")
    if not old then return end
    if old.id and old.id > 0 then
        hl.dispatch(hl.dsp.workspace.rename({ workspace = old, name = tostring(old.id) }))
        return
    end

    local target = 1
    while true do
        local ws = hl.get_workspace(target)
        if not ws or (ws.is_empty and ws.monitor and old.monitor and ws.monitor.name == old.monitor.name) then break end
        target = target + 1
    end
    local visible = old.active
    for _, window in ipairs(hl.get_workspace_windows(old)) do
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = target, follow = false }))
    end
    if visible then
        hl.dispatch(hl.dsp.focus({ workspace = target }))
    end
end)
