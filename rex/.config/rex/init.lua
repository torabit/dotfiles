-- Migrated from Herdr (~/.config/herdr/config.toml). Prefix: ctrl+a.

-- Pass the prefix through to programs that use ctrl+a themselves.
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- Splits
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })

-- Copy mode (vi keys). The default is shift+cmd+c.
rex.bind("ctrl+a>[", "pane.copy_mode.enter")

-- Tab reordering
rex.bind("ctrl+shift+left", "client.tab.move", { direction = "backward" })
rex.bind("ctrl+shift+right", "client.tab.move", { direction = "forward" })

-- Pane resize
rex.bind("ctrl+a>ctrl+h", "pane.resize", { direction = "left" })
rex.bind("ctrl+a>ctrl+j", "pane.resize", { direction = "down" })
rex.bind("ctrl+a>ctrl+k", "pane.resize", { direction = "up" })
rex.bind("ctrl+a>ctrl+l", "pane.resize", { direction = "right" })

-- Pane focus
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })
rex.bind("alt+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
rex.bind("alt+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
rex.bind("alt+k", "pane.focus", { direction = "up" })
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })
rex.bind("alt+l", "pane.focus", { direction = "right" })
