-- WePlay: Peace in Our Time
-- Chunks where the player has wiped out enemy nests are marked "cleared".
-- Enemy expansion parties are turned away from cleared chunks, and any base
-- that still gets built there is removed on the spot.
--
-- Everything is event driven: no on_tick handler, one table lookup per
-- expansion attempt, a few small area searches per destroyed nest.

local CHUNK = 32
local STRUCTURE_TYPES = { "unit-spawner", "turret" } -- spawners and worms (Nauvis + Gleba)
local ENEMY_FORCE = "enemy"
local SHOW_TICKS = 60 * 10
local SHOW_LIMIT = 4000

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function setting(name)
  return settings.global[name].value
end

local function init_storage()
  storage.cleared = storage.cleared or {}   -- [surface_index][chunk_key] = true
  storage.blocked_count = storage.blocked_count or 0
end

local function chunk_key(cx, cy)
  return cx .. "," .. cy
end

local function chunk_of(position)
  return math.floor(position.x / CHUNK), math.floor(position.y / CHUNK)
end

local function is_cleared(surface_index, position)
  local surface_chunks = storage.cleared[surface_index]
  if not surface_chunks then return false end
  local cx, cy = chunk_of(position)
  return surface_chunks[chunk_key(cx, cy)] == true
end

-- True if the chunk still holds an enemy spawner or worm (ignoring `ignore`,
-- which is the nest that is dying right now and is still valid in the event).
local function chunk_has_enemy_structures(surface, cx, cy, force, ignore)
  local found = surface.find_entities_filtered{
    area = { { cx * CHUNK, cy * CHUNK }, { (cx + 1) * CHUNK, (cy + 1) * CHUNK } },
    type = STRUCTURE_TYPES,
    force = force,
    limit = 2
  }
  for _, entity in pairs(found) do
    if entity ~= ignore then return true end
  end
  return false
end

local function gps_tag(surface, position)
  return string.format("[gps=%d,%d,%s]", math.floor(position.x), math.floor(position.y), surface.name)
end

local function note_blocked(surface, position)
  storage.blocked_count = storage.blocked_count + 1
  if setting("weplay-peace-notify") then
    game.print({ "weplay-peace.blocked", gps_tag(surface, position) })
  end
end

---------------------------------------------------------------------------
-- Marking chunks as cleared
---------------------------------------------------------------------------

local function on_structure_died(event)
  local entity = event.entity
  if not (entity and entity.valid) then return end
  if entity.force.name ~= ENEMY_FORCE then return end

  if setting("weplay-peace-require-player-kill") then
    local killer = event.force
    if not killer or killer.name == ENEMY_FORCE or killer.name == "neutral" then return end
  end

  local surface = entity.surface
  local force = entity.force
  local ccx, ccy = chunk_of(entity.position)

  -- Only claim land once the nest's own chunk is fully clear.
  if chunk_has_enemy_structures(surface, ccx, ccy, force, entity) then return end

  local surface_chunks = storage.cleared[surface.index]
  if not surface_chunks then
    surface_chunks = {}
    storage.cleared[surface.index] = surface_chunks
  end

  local radius = setting("weplay-peace-radius")
  local added = 0
  for dx = -radius, radius do
    for dy = -radius, radius do
      local cx, cy = ccx + dx, ccy + dy
      local key = chunk_key(cx, cy)
      if not surface_chunks[key] and not chunk_has_enemy_structures(surface, cx, cy, force, entity) then
        surface_chunks[key] = true
        added = added + 1
      end
    end
  end

  if added > 0 and setting("weplay-peace-debug") then
    local total = 0
    for _ in pairs(surface_chunks) do total = total + 1 end
    game.print({ "weplay-peace.debug-cleared", added, gps_tag(surface, entity.position), surface.name, total })
  end
end

---------------------------------------------------------------------------
-- Blocking expansion
---------------------------------------------------------------------------

-- First line of defence: settlers reach their build site in a cleared chunk,
-- so their build order is swapped for wandering before they build anything.
local function on_build_base_arrived(event)
  if not setting("weplay-peace-redirect-settlers") then return end

  local commandable = event.group or event.unit
  if not (commandable and commandable.valid) then return end
  if commandable.object_name == "LuaEntity" then
    commandable = commandable.commandable
    if not (commandable and commandable.valid) then return end
  end

  local surface = commandable.surface
  local position = commandable.position
  if not is_cleared(surface.index, position) then return end

  commandable.set_command{
    type = defines.command.wander,
    radius = 16,
    ticks_to_wait = 60 * 30,
    distraction = defines.distraction.by_enemy
  }
  note_blocked(surface, position)
end

-- Backstop: anything that still gets built in a cleared chunk is removed.
local function on_biter_base_built(event)
  local entity = event.entity
  if not (entity and entity.valid) then return end

  local surface = entity.surface
  local position = entity.position
  if not is_cleared(surface.index, position) then return end

  entity.destroy()
  note_blocked(surface, position)
end

---------------------------------------------------------------------------
-- Housekeeping
---------------------------------------------------------------------------

local function on_chunk_deleted(event)
  local surface_chunks = storage.cleared[event.surface_index]
  if not surface_chunks then return end
  for _, pos in pairs(event.positions) do
    surface_chunks[chunk_key(pos.x, pos.y)] = nil
  end
end

local function on_surface_deleted(event)
  storage.cleared[event.surface_index] = nil
end

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------

local function count_cleared(surface_index)
  local n = 0
  for _ in pairs(storage.cleared[surface_index] or {}) do n = n + 1 end
  return n
end

commands.add_command("peace-status", { "weplay-peace.cmd-status" }, function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  if not player then return end
  player.print({ "weplay-peace.status", player.surface.name, count_cleared(player.surface.index), storage.blocked_count })
end)

commands.add_command("peace-show", { "weplay-peace.cmd-show" }, function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  if not player then return end
  local surface = player.surface
  local drawn = 0
  for key in pairs(storage.cleared[surface.index] or {}) do
    if drawn >= SHOW_LIMIT then break end
    local cx, cy = key:match("^(-?%d+),(-?%d+)$")
    cx, cy = tonumber(cx), tonumber(cy)
    rendering.draw_rectangle{
      color = { r = 0.05, g = 0.3, b = 0.1, a = 0.3 },
      filled = true,
      left_top = { cx * CHUNK, cy * CHUNK },
      right_bottom = { (cx + 1) * CHUNK, (cy + 1) * CHUNK },
      surface = surface,
      players = { player },
      time_to_live = SHOW_TICKS,
      draw_on_ground = true
    }
    drawn = drawn + 1
  end
  player.print({ "weplay-peace.shown", drawn })
end)

commands.add_command("peace-reset", { "weplay-peace.cmd-reset" }, function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  if not player then return end
  if not player.admin then
    player.print({ "weplay-peace.admin-only" })
    return
  end
  storage.cleared[player.surface.index] = nil
  game.print({ "weplay-peace.reset", player.surface.name })
end)

---------------------------------------------------------------------------
-- Event registration
---------------------------------------------------------------------------

script.on_init(init_storage)
script.on_configuration_changed(init_storage)

script.on_event(defines.events.on_entity_died, on_structure_died, {
  { filter = "type", type = "unit-spawner" },
  { filter = "type", type = "turret" }
})
script.on_event(defines.events.on_build_base_arrived, on_build_base_arrived)
script.on_event(defines.events.on_biter_base_built, on_biter_base_built)
script.on_event(defines.events.on_chunk_deleted, on_chunk_deleted)
script.on_event(defines.events.on_surface_deleted, on_surface_deleted)
