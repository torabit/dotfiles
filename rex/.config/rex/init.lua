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
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })

-- ctrl+alt+shift は Hyperkey が送る修飾キー (Include shift を on、Command を off)。
rex.bind("ctrl+alt+shift+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+alt+shift+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+alt+shift+k", "pane.focus", { direction = "up" })
rex.bind("ctrl+alt+shift+l", "pane.focus", { direction = "right" })

-- Session switcher, like tmux's prefix s.
rex.bind("ctrl+a>s", "session.switch")

-- Remote hosts. The ssh key comes from each machine's ssh agent (1Password on Windows).
rex.host { label = "lura", endpoints = { "ssh://lura@100.112.120.64" } }
