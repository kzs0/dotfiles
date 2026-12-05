-- Rex config — managed by ~/dotfiles.
-- `rex config check` validates this file, `rex config reload` applies it,
-- `rex keymap` lists the current bindings.

-- Mac-style text navigation. Sends the same key codes as config/ghostty/config;
-- fish and nvim turn them into movement and shift-selection.
--   option+←/→  word        cmd+←/→  line start/end       (+shift = select)
--   option+⌫    delete word cmd+⌫    delete to line start
local keys = {
  ["alt+left"] = "alt+b",
  ["alt+right"] = "alt+f",
  ["cmd+left"] = "home",
  ["cmd+right"] = "end",
  ["alt+shift+left"] = "alt+shift+left",
  ["alt+shift+right"] = "alt+shift+right",
  ["cmd+shift+left"] = "shift+home",
  ["cmd+shift+right"] = "shift+end",
  ["alt+backspace"] = "alt+backspace",
  ["cmd+backspace"] = "ctrl+u",
}
for from, to in pairs(keys) do
  rex.bind(from, "pane.send_key", { key = to })
end

-- Coding agents picked on this machine (dotfiles wizard). `just setup rex` writes
-- ~/.config/rex/agents.lua, which turns off Rex's resume rules for the agents
-- you didn't pick. Without that file, Rex's built-in rules apply.
local agents_lua = (os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")) .. "/rex/agents.lua"
local load_agents = loadfile(agents_lua)
if load_agents then load_agents() end
