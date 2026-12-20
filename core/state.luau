--!nonstrict
-- Small helpers for the plugin's cross-entry state channel.
--
-- Entries run in isolated VMs, so commands are plain tables carrying a
-- monotonically increasing sequence number. That makes repeated identical
-- commands (two "toggle" clicks in a row) distinct values to state.watch.

local M = {}

function M.send(action)
  local seq = (tonumber(noctalia.state.get("vk.cmdSeq")) or 0) + 1
  noctalia.state.set("vk.cmdSeq", seq)
  noctalia.state.set("vk.cmd", { seq = seq, action = action })
end

function M.activity()
  noctalia.state.set("vk.last_activity", noctalia.nowMs())
end

function M.panel(entryKey, isOpen)
  noctalia.state.set("vk.panel." .. entryKey, isOpen == true)
end

return M
