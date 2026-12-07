hl.on("hyprland.start", function()
  hl.exec_cmd("qs")
  -- Wallpaper daemon (package: awww)
  hl.exec_cmd("awww-daemon")
  -- Bluetooth pairing agent (package: blueman).
  hl.exec_cmd("blueman-applet")
  -- Make DP-6 (main monitor) the XWayland primary output. Otherwise some X11 games
  -- assume DP-5 and mouse clicks miss. The delay lets XWayland start first.
  hl.exec_cmd("sleep 3 && xrandr --output DP-6 --primary")
end)
