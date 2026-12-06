-- window switcher: hold Alt+Tab to cycle, release Alt to focus.
-- uses a submap so the overlay never steals keyboard focus or dims borders,
-- and custom events instead of spawning `qs ipc call` per keypress.
local function switcher_open(dir)
  return function()
    hl.dispatch(hl.dsp.submap("switcher"))
    hl.dispatch(hl.dsp.event("switcher:" .. dir))
  end
end

local function switcher_finish(action)
  return function()
    hl.dispatch(hl.dsp.submap("reset"))
    hl.dispatch(hl.dsp.event("switcher:" .. action))
  end
end

hl.bind("ALT + Tab", switcher_open("next"), { repeating = true })
hl.bind("ALT + SHIFT + Tab", switcher_open("prev"), { repeating = true })

-- top-level universal release binds fire even when Alt was pressed before
-- entering the switcher submap; guard with current submap so lone Alt taps no-op.
local switcher_release = {
  release = true,
  transparent = true,
  ignore_mods = true,
  non_consuming = true,
  submap_universal = true,
}
local function switcher_on_alt_release()
  if hl.get_current_submap() == "switcher" then
    hl.dispatch(hl.dsp.submap("reset"))
    hl.dispatch(hl.dsp.event("switcher:commit"))
  end
end
hl.bind("ALT_L", switcher_on_alt_release, switcher_release)
hl.bind("ALT_R", switcher_on_alt_release, switcher_release)

hl.define_submap("switcher", function()
  hl.bind("ALT + Tab", hl.dsp.event("switcher:next"), { repeating = true })
  hl.bind("ALT + SHIFT + Tab", hl.dsp.event("switcher:prev"), { repeating = true })
  hl.bind("Right", hl.dsp.event("switcher:right"), { ignore_mods = true, repeating = true })
  hl.bind("Left", hl.dsp.event("switcher:left"), { ignore_mods = true, repeating = true })
  hl.bind("Down", hl.dsp.event("switcher:down"), { ignore_mods = true, repeating = true })
  hl.bind("Up", hl.dsp.event("switcher:up"), { ignore_mods = true, repeating = true })
  hl.bind("Delete", hl.dsp.event("switcher:close"), { ignore_mods = true })
  hl.bind("Return", switcher_finish("commit"), { ignore_mods = true })
  hl.bind("KP_Enter", switcher_finish("commit"), { ignore_mods = true })
  hl.bind("space", switcher_finish("commit"), { ignore_mods = true })
  hl.bind("Escape", switcher_finish("cancel"), { ignore_mods = true })
end)
