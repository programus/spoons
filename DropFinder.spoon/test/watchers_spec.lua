local HERE = debug.getinfo(1, "S").source:match("^@(.*)/") or "."
local LIB = os.getenv("DF_LIB") or (HERE .. "/../lib/")
local simulator = dofile(HERE .. "/world.lua")
local passed, failed = 0, 0

local function check(label, condition)
  if condition then passed = passed + 1
  else failed = failed + 1; print("  FAIL " .. label) end
end

local function boot(persist)
  local hsStub, world = simulator.new()
  hs = hsStub
  local config = dofile(LIB .. "config.lua")
  local geometry = dofile(LIB .. "geometry.lua")
  local store = dofile(LIB .. "store.lua")
  local panel = dofile(LIB .. "panel.lua")
  local cfg = config.loadConfig({ persist = persist })
  panel.setDeps({ finder = world.finder, geometry = geometry, store = store,
                  log = hs.logger.new() })
  panel.setConfig(cfg)
  panel.loadState()
  panel.show(); world.drain()
  local writes = 0
  local save = store.save
  store.save = function(state) writes = writes + 1; return save(state) end
  world.writeCount = function() return writes end

  local schedule = hs.timer.doAfter
  hs.timer.doAfter = function(delay, callback)
    local running = true
    schedule(delay, function() if running then callback() end end)
    return { stop = function() running = false end }
  end
  hs.timer.doEvery = function(_, callback)
    local timer = { running = true }
    function timer:stop() self.running = false end
    function timer:fire() if self.running then callback() end end
    world.checkpoint = timer
    return timer
  end
  hs.caffeinate = { sessionProperties = function()
    return { CGSSessionScreenIsLocked = world.locked }
  end }
  local callbacks = {}
  hs.window.filter = {
    new = function()
      local filter = {}
      function filter:setAppFilter() return self end
      function filter:subscribe(event, callback) callbacks[event] = callback; return self end
      function filter:unsubscribeAll() callbacks = {}; return self end
      return filter
    end,
    windowCreated = "created", windowDestroyed = "destroyed", windowMoved = "moved",
    windowMinimized = "minimized", windowUnminimized = "unminimized",
    windowFocused = "focused", windowTitleChanged = "title",
  }
  local function watcher()
    return { start = function() end, stop = function() end }
  end
  hs.application.watcher = { new = watcher, launched = "launched", terminated = "terminated" }
  hs.screen.watcher = { new = watcher }
  local watchers = dofile(LIB .. "watchers.lua")
  watchers.setDeps({ panel = panel, log = hs.logger.new() })
  watchers.setConfig(cfg)
  watchers.start()
  world.emitTitle = function(window) if callbacks.title then callbacks.title(window) end end
  local pane = panel.panes().left
  return watchers, world, panel, store, pane.tabIds[1]
end

do
  local watchers, world, panel, store, tabId = boot(true)
  world.navigate(tabId, "/Applications")
  world.emitTitle(panel.paneWindow("left"))
  world.navigate(tabId, "/usr")
  world.emitTitle(panel.paneWindow("left"))
  check("navigation writes are deferred", world.writeCount() == 0)
  world.drain()
  check("a burst of navigation is saved once", world.writeCount() == 1)
  check("navigation saves the latest path without a hotkey or shutdown",
        store.load().panes.left.paths[1] == "/usr")
  local floater = world.newWindow({ "/Library" })
  world.emitTitle(world.mkwin(floater, 1)); world.drain()
  check("floating-window navigation does not trigger persistence", world.writeCount() == 1)
  watchers.stop()
end

do
  local watchers, world, _, store, tabId = boot(true)
  world.navigate(tabId, "/private/tmp")
  world.checkpoint:fire()
  check("navigation without a title change is checkpointed",
        store.load().panes.left.paths[1] == "/private/tmp")
  world.locked = true
  world.navigate(tabId, "/usr")
  world.checkpoint:fire()
  check("locked sessions do not read or write pane state", world.writeCount() == 1)
  world.locked = false
  world.checkpoint:fire()
  check("checkpointing resumes after unlock", store.load().panes.left.paths[1] == "/usr")
  watchers.stop()
end

do
  local watchers, world, panel = boot(true)
  world.emitTitle(panel.paneWindow("left"))
  watchers.stop()
  world.drain()
  world.checkpoint:fire()
  check("stop cancels pending saves and checkpoints", world.writeCount() == 0)
end

do
  local watchers, world, panel = boot(false)
  world.emitTitle(panel.paneWindow("left")); world.drain()
  check("disabled persistence schedules no checkpoint", world.checkpoint == nil)
  check("disabled persistence ignores navigation", world.writeCount() == 0)
  watchers.stop()
end

do
  local watchers, world, panel = boot(true)
  world.windows = {}
  panel.onFinderTerminated()
  local before = world.writeCount()
  world.checkpoint:fire()
  check("checkpointing skips absent panes", world.writeCount() == before)
  watchers.stop()
end

print(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
