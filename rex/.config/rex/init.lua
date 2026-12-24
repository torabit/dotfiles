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

-- Hyper は cmd も含めて届く。Homerow と Tinycast のショートカットも同じ 4 つの修飾キーで登録している。
rex.bind("ctrl+alt+shift+cmd+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+alt+shift+cmd+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+alt+shift+cmd+k", "pane.focus", { direction = "up" })
rex.bind("ctrl+alt+shift+cmd+l", "pane.focus", { direction = "right" })

-- Session switcher, like tmux's prefix s.
rex.bind("ctrl+a>s", "session.switch")

-- Remote hosts. The ssh key comes from each machine's ssh agent (1Password on Windows).
rex.host { label = "lura", endpoints = { "ssh://lura@100.112.120.64" } }

-- エージェントの一覧 (rexboard) を浮かせて開閉する。
-- action は client 側の設定で動き、rexboard はセッションのある host で動くので、
-- パスは host の shell に解決させる。
local rexboard_label = "rexboard-popup"
-- 移動に失敗すると board はすぐ終わる。エラーを読めるように、Enter を押すまで閉じない。
local rexboard_run = [[
err=$(mktemp)
"$HOME/.local/bin/rexboard" board --once 2>"$err"
if [ -s "$err" ]; then
  cat "$err"
  printf '\npress enter to close '
  read -r _
fi
rm -f "$err"
]]

-- 手元のサーバーにつながっているアプリのラベルを返す。引けなければ nil。
-- action の中の rex.call はセッションのある host に飛ぶので、手元には CLI で聞く。
-- アプリが起動したサーバーの PATH には rex が無いことがあるので、置き場所も試す。
local function app_label(client_id)
  if client_id == nil then return nil end
  local bins = { "rex", "/opt/homebrew/bin/rex" }
  local local_app_data = os.getenv("LOCALAPPDATA")
  if local_app_data ~= nil then
    table.insert(bins, 1, local_app_data .. "\\Superlogical\\Rex\\bin\\rex.exe")
  end
  for _, bin in ipairs(bins) do
    local result = rex.exec({ bin, "client", "ls", "--json" }, { timeout = 5 })
    if result ~= nil and result.ok then
      local listed = rex.json.decode(result.stdout) or {}
      for _, client in ipairs(listed.clients or {}) do
        if client.client_id == client_id then return client.info and client.info.label end
      end
      return nil
    end
  end
  return nil
end

rex.action {
  name = "rexboard",
  title = "Toggle rexboard",
  run = function(ctx)
    local view, err = rex.session.view {}
    if view == nil then error(err, 0) end

    local current
    for _, window in ipairs(view.windows or {}) do
      for _, layer in ipairs(window.layers or {}) do
        for _, block in ipairs(layer.blocks or {}) do
          if block.block_id == ctx.block_id then current = window end
        end
      end
    end
    if current == nil then error("rexboard: the pane is in no window", 0) end

    for _, layer in ipairs(current.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.label == rexboard_label then
          local _, failed = rex.session.close_layer { layer_id = layer.layer_id }
          if failed ~= nil then error(failed, 0) end
          return
        end
      end
    end

    -- 1 つの host に Mac と Windows のアプリが同時につながると、rexboard は移動先のアプリを決められない。
    -- キーを押したアプリを渡す。client_id はサーバーごとに違い、リモートの host では通じないので、ラベルで渡す。
    local command = { "sh", "-c", rexboard_run }
    local label = app_label(ctx.client_id)
    if label ~= nil then
      command = { "env", "REX_CLIENT=" .. label, "sh", "-c", rexboard_run }
    end

    local _, failed = rex.session.new_layer {
      window_id = current.window_id,
      bounds = { 0.2, 0.15, 0.6, 0.4 },
      focus = true,
      layout = rex.layout.block {
        flavor = "com.superlogical.terminal.shell",
        label = rexboard_label,
        options = {
          command = command,
          shell = "none",
        },
      },
    }
    if failed ~= nil then error(failed, 0) end
  end,
}
rex.bind("ctrl+a>b", "rexboard")
