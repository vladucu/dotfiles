Shout-out to Jason Rudolph where most of the keyboard shortcuts is coming from _(check his [keyboard repo](https://github.com/jasonrudolph/keyboard) for more)_.

## Features

- [Access <kbd>control</kbd> and <kbd>escape</kbd> on the home row](#a-more-useful-caps-lock-key)
- [Navigate (up/down/left/right) via the home row](#super-duper-mode)
- [Navigate to previous/next word via the home row](#super-duper-mode)

### A more useful caps lock key

By repurposing the anachronistic <kbd>caps lock</kbd> key, we can make <kbd>control</kbd> and <kbd>escape</kbd> accessible via the home row.

- Tap <kbd>caps lock</kbd> for <kbd>escape</kbd>
- Hold <kbd>caps lock</kbd> for <kbd>control</kbd>

📣 Shout-out to [@arbelt](https://github.com/arbelt) and [@jasoncodes](https://github.com/jasoncodes) for [the implementation](https://github.com/jasonrudolph/keyboard/commit/01a7a5bd8a1e521756d1ec34769119ead5eee0b3). ⚡️🍻🌟

### (S)uper (D)uper Mode

To activate, push the <kbd>s</kbd> and <kbd>d</kbd> keys simultaneously and hold them down. Now you're in (S)uper (D)uper Mode. It's like a secret keyboard _inside_ your keyboard. (Whoa.) It's optimized for keeping you on the home row, or very close to it. Now you can:

- Use <kbd>h</kbd> / <kbd>j</kbd> / <kbd>k</kbd> / <kbd>l</kbd> for **left**/**down**/**up**/**right** respectively
- Use <kbd>a</kbd> for <kbd>option</kbd> (AKA <kbd>alt</kbd>)
- Use <kbd>f</kbd> for <kbd>command</kbd>
- Use <kbd>space</kbd> for <kbd>shift</kbd>
- Use <kbd>a</kbd> + <kbd>j</kbd> / <kbd>k</kbd> for <kbd>page down</kbd> / <kbd>page up</kbd>
- Use <kbd>i</kbd> / <kbd>o</kbd> to move to the previous/next tab
- Use <kbd>u</kbd> / <kbd>p</kbd> to go to the first/last tab (in most apps)
- Use <kbd>a</kbd> + <kbd>h</kbd> / <kbd>l</kbd> to move to previous/next word (in most apps)

[<img width="400" alt="(S)uper (D)uper Mode Keybindings" src="https://cloud.githubusercontent.com/assets/2988/22397420/f2b3e346-e53e-11e6-97bb-9db71f86994b.png">](https://cloud.githubusercontent.com/assets/2988/22397420/f2b3e346-e53e-11e6-97bb-9db71f86994b.png)

📣 Shout-out to [Karabiner's Simultaneous vi Mode](https://github.com/tekezo/Karabiner/blob/05ca98733f3e3501e0679814c3795d1cb57e177f/src/core/server/Resources/include/checkbox/simultaneouskeypresses_vi_mode.xml#L4-L10) for providing the inspiration for (S)uper (D)uper Mode. ⌨:neckbeard:✨

## Windows and monitors

AeroSpace binds most of these keys in `home/private_dot_config/aerospace/aerospace.toml`. Hammerspoon binds the keys that place a floating window, since AeroSpace can't set a window's frame, and the quick-terminal key, in `home/private_dot_hammerspoon/init.lua.tmpl`. `tests/aerospace-keys.sh` fails when AeroSpace binds a chord twice or takes one that Hammerspoon binds.

<kbd>⌥</kbd> is the left Option key. Karabiner turns the right Option key into Escape plus the key for the terminal, and the left Control key into Hyper. So <kbd>⌃</kbd> below means caps lock held down.

### Windows

| Key | Does |
|---|---|
| <kbd>⌥</kbd> <kbd>h</kbd> <kbd>j</kbd> <kbd>k</kbd> <kbd>l</kbd> | Focus the window to the left, below, above, or to the right. Left and right cross to the other monitor at the edge |
| <kbd>⌥</kbd><kbd>⇧</kbd> <kbd>h</kbd> <kbd>j</kbd> <kbd>k</kbd> <kbd>l</kbd> | Move the window that way, across monitors too |
| <kbd>⌥</kbd><kbd>-</kbd> / <kbd>⌥</kbd><kbd>=</kbd> | Shrink or grow the window |
| <kbd>⌥</kbd><kbd>0</kbd> | Give every window on the workspace the same size |
| <kbd>⌥</kbd><kbd>⇧</kbd><kbd>r</kbd> | Resize mode, below |
| <kbd>⌥</kbd><kbd>⇧</kbd><kbd>⌘</kbd> <kbd>h</kbd> <kbd>j</kbd> <kbd>k</kbd> <kbd>l</kbd> | Join the window with its neighbour that way, in a new container |
| <kbd>⌥</kbd><kbd>'</kbd> | Focus the previous window, or the previous workspace when there is none |
| <kbd>⌥</kbd><kbd>f</kbd> | Fullscreen inside AeroSpace |
| <kbd>⌥</kbd><kbd>/</kbd> | Tiles, and flip between horizontal and vertical |
| <kbd>⌥</kbd><kbd>,</kbd> | Accordion, and flip between horizontal and vertical |
| <kbd>⌥</kbd><kbd>s</kbd> / <kbd>⌥</kbd><kbd>w</kbd> / <kbd>⌥</kbd><kbd>e</kbd> | Vertical accordion, horizontal accordion, tiles |

Focus doesn't follow the mouse: `focus-follows-mouse.enabled` is `false`, since it misbehaved on the laptop alone. Set it to `true` in the AeroSpace config and apply to try it again; the auto-reload picks it up.

Native macOS tabs (Finder, Ghostty) count as one window, not one per tab, through `experimental-native-tabs` ([issue #68](https://github.com/nikitabobko/AeroSpace/issues/68)). It is experimental, and AeroSpace reads it only when it starts: after a change, quit and reopen AeroSpace, since a reload only warns. To turn it off, set it to `false` and restart AeroSpace.

Windows tile by default. 1Password, System Settings and Karabiner's settings float where they open. The layout keys above tile a floating window first, so they never seem to do nothing. Only these keys float one:

| Key | Does |
|---|---|
| <kbd>⌥</kbd><kbd>⇧</kbd><kbd>space</kbd> | Float the window, or tile it again |
| <kbd>⌥</kbd><kbd>c</kbd> | Float the window centred on its monitor at 50% of the monitor. Press again for 66%, then 80%, then tiling again |
| <kbd>⌥</kbd><kbd>[</kbd> / <kbd>⌥</kbd><kbd>]</kbd> | Float the window into the left or right half of its monitor |
| <kbd>⌥</kbd><kbd>`</kbd> | Show or hide Rex's quick terminal, on the monitor with the mouse. `run_onchange_after_70-preferences-rex.sh` sets Rex's **Open on** to that display |

### Workspaces

Workspaces 1 to 8 always exist. The `on-window-detected` list in the config sends each app to its workspace, one rule per workspace. Each holds a context of two or three apps tiled side by side: 1 Agents (Rex and Ultimate), 2 Code (Zed, with Rex beside it when needed), 3 Web. The DELL keeps 200 pt free at each side, so a lone window stays near the middle. With an external monitor connected, 1, 2 and 3 start on it, and 4 Comms, 5 Misc and 6 Media start on the built-in display. `aerospace-place-workspaces` puts them there when AeroSpace starts and when a monitor comes or goes. The pin is soft, so any workspace can be summoned to any monitor. With the laptop alone, all eight are on the built-in display.

| Key | Does |
|---|---|
| <kbd>⌥</kbd><kbd>1</kbd> … <kbd>8</kbd> | Go to the workspace, on whichever monitor shows it |
| <kbd>⌥</kbd><kbd>⇧</kbd><kbd>1</kbd> … <kbd>8</kbd> | Send the window to the workspace |
| <kbd>⌥</kbd><kbd>⌃</kbd><kbd>1</kbd> … <kbd>8</kbd> | Pull the workspace onto the focused monitor |
| <kbd>⌥</kbd><kbd>tab</kbd> | Go back to the previous workspace |
| <kbd>⌥</kbd><kbd>⇧</kbd><kbd>tab</kbd> | Move the workspace to the next monitor |

### Monitors

| Key | Does |
|---|---|
| <kbd>⌥</kbd><kbd>⌃</kbd><kbd>h</kbd> / <kbd>l</kbd> | Focus the monitor to the left or right |
| <kbd>⌥</kbd><kbd>⌃</kbd><kbd>⇧</kbd><kbd>h</kbd> / <kbd>l</kbd> | Send the window to that monitor and follow it |

### Resize mode

<kbd>⌥</kbd><kbd>⇧</kbd><kbd>r</kbd> enters resize mode. It stays on until <kbd>enter</kbd> or <kbd>esc</kbd>, so a window resizes in 50 pt steps.

| Key | Does |
|---|---|
| <kbd>h</kbd> / <kbd>l</kbd> | Narrower or wider |
| <kbd>j</kbd> / <kbd>k</kbd> | Taller or shorter |
| <kbd>-</kbd> / <kbd>=</kbd> | Shrink or grow along the container, like <kbd>⌥</kbd><kbd>-</kbd> / <kbd>⌥</kbd><kbd>=</kbd> |
| <kbd>0</kbd> | Give every window on the workspace the same size |
| <kbd>enter</kbd> / <kbd>esc</kbd> | Back to normal mode |

### Service mode

<kbd>⌥</kbd><kbd>⇧</kbd><kbd>;</kbd> enters service mode. Each of these keys acts once and returns to normal mode.

| Key | Does |
|---|---|
| <kbd>esc</kbd> | Reload the config |
| <kbd>r</kbd> | Flatten the workspace's layout |
| <kbd>f</kbd> | Float the window, or tile it again |
| <kbd>p</kbd> | Put workspaces 1 to 6 back on their monitors |
| <kbd>backspace</kbd> | Close every window but the focused one |

AeroSpace reloads its config by itself when `chezmoi apply` changes it, and <kbd>⌥</kbd><kbd>⇧</kbd><kbd>c</kbd> reloads it by hand. A reload doesn't start JankyBorders, since `after-startup-command` runs only when AeroSpace starts: without a restart, start it with `borders &`.

`run_onchange_after_94-preferences-aerospace.sh` turns off **Displays have separate Spaces** and turns on Mission Control's **Group windows by application**, as AeroSpace's guide asks, while AeroSpace is in `packages.yaml`. The first takes effect at the next login. With one Space across displays, the macOS menu bar shows on the main display only.

SketchyBar is parked: AeroSpace doesn't start it and the macOS menu bar shows always. Its config and plugins still deploy. To bring it back, set `sketchybar: true` in `home/.chezmoidata/sketchybar.yaml` and apply: AeroSpace starts the bar on its next start (or run `sketchybar &`), external monitors get a 40 px top gap for it, and the menu bar hides always.

### Keys these shadow

AeroSpace and Hammerspoon take their keys before any app sees them. These keys no longer reach the terminal:

- <kbd>⌥</kbd><kbd>c</kbd>: fzf's change-directory widget. Use `zi` or `cd **<tab>` instead.
- <kbd>⌥</kbd><kbd>'</kbd> and <kbd>⌥</kbd><kbd>⇧</kbd><kbd>r</kbd>: nothing in zsh, tmux or Rex binds them; they no longer type `æ` and `‰`.
- <kbd>⌥</kbd><kbd>k</kbd>: tmux's clear-screen binding, `M-k` in `tmux.conf`. AeroSpace already took this key before these changes.

The tmux and herdr prefix <kbd>⌃</kbd><kbd>a</kbd>, Rex's <kbd>⌃</kbd><kbd>a</kbd> chords, and tmux's <kbd>⌃</kbd><kbd>1</kbd> … <kbd>9</kbd> don't overlap with these keys. Hyper+letter stays with Hammerspoon's app launchers.
