-- Rex (Superlogical) keys. Font and theme live in the app's settings, not
-- here; chezmoi script 70 pins the Option key and the quick terminal's display.
-- After editing: rex config check && rex config reload

-- Shift+Enter sends ESC+CR, as Ghostty's `keybind = shift+enter=text:\x1b\r`,
-- so agent CLIs insert a newline instead of submitting.
-- Alt+Backspace has no binding: with Rex's Option key set to left-Alt (script 70),
-- libghostty sends ESC+DEL for it, which Ghostty's binding spelled out.
-- If it ever deletes a single character instead, bind it like Shift+Enter
-- with data = "\27\127".
-- Rex runs Lua 5.1, which has no \x escape: "\x1b" would type the letters x1b.
rex.bind("shift+enter", function(ctx)
  rex.block.call("com.superlogical.terminal", "write", {
    block_id = ctx.block_id,
    data = "\27\r",
  })
  return true
end)

-- tmux and herdr prefix keys on ctrl+a, for Rex's own panes and tabs.
-- Press ctrl+a twice to send ctrl+a to the program (tmux, herdr, readline).
-- Delete this block if you keep running herdr or tmux inside Rex.
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+a>v", "pane.split", { direction = "right" })
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("ctrl+a>x", "pane.close")
rex.bind("ctrl+a>z", "pane.zoom")
rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+a>n", "client.tab.next")
rex.bind("ctrl+a>p", "client.tab.previous")
for i = 1, 9 do
  rex.bind("ctrl+a>" .. i, "client.tab.goto", { index = i })
end
rex.bind("ctrl+a>shift+r", "client.config.reload")
