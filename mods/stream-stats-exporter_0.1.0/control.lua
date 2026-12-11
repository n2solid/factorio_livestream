local function ensure_storage()
  storage.crafted = storage.crafted or {}
  storage.mined = storage.mined or {}
  storage.deaths = storage.deaths or {}
  storage.enabled = storage.enabled or {}
end

local function format_hm(ticks)
  local total_minutes = math.floor((ticks or 0) / 3600)
  local hours = math.floor(total_minutes / 60)
  local minutes = total_minutes % 60
  return string.format("%dh %02dm", hours, minutes)
end

local function build_catalog_table()
  local catalog = {}

  table.insert(catalog, { id = "player:crafted", label = "player:crafted", group = "player", by_player_key = "crafted_manual" })
  table.insert(catalog, { id = "player:mined", label = "player:mined", group = "player", by_player_key = "mined_manual" })
  table.insert(catalog, { id = "player:deaths", label = "player:deaths", group = "player", by_player_key = "deaths" })
  table.insert(catalog, { id = "player:online", label = "player:online", group = "player", by_player_key = "online_hours", formatted_key = "online_formatted" })

  table.insert(catalog, { id = "total:kills", label = "total:kills", group = "totals" })

  for name, _ in pairs(prototypes.entity) do
    table.insert(catalog, {
      id = "kill:" .. name,
      label = "kill:" .. name,
      group = "kills",
      entity_name = name
    })
  end

  for name, _ in pairs(prototypes.item) do
    table.insert(catalog, {
      id = "prod_in:" .. name,
      label = "prod_in:" .. name,
      group = "produced",
      item_name = name
    })
    table.insert(catalog, {
      id = "prod_out:" .. name,
      label = "prod_out:" .. name,
      group = "consumed",
      item_name = name
    })
  end

  return catalog
end

local function get_filtered_catalog(filter_text)
  local catalog = build_catalog_table()
  local q = string.lower(filter_text or "")
  if q == "" then
    return catalog
  end

  local result = {}
  for _, entry in ipairs(catalog) do
    if string.find(string.lower(entry.label), q, 1, true)
      or string.find(string.lower(entry.id), q, 1, true) then
      table.insert(result, entry)
    end
  end
  return result
end

local function write_catalog()
  local catalog = build_catalog_table()
  helpers.write_file("catalog.json", helpers.table_to_json({ metrics = catalog }), false)
end

local function ensure_top_button(player)
  if not player or not player.valid then return end
  local btn = player.gui.top["stream_hud_toggle"]
  if not btn then
    player.gui.top.add{
      type = "button",
      name = "stream_hud_toggle",
      caption = "LiveStream"
    }
  else
    btn.caption = "LiveStream"
  end
end

local function ensure_all_top_buttons()
  for _, p in pairs(game.players) do
    ensure_top_button(p)
  end
  for _, p in pairs(game.connected_players) do
    ensure_top_button(p)
  end
end

local function populate_hud_list(scroll_pane, filter_text)
  if not scroll_pane or not scroll_pane.valid then return end
  ensure_storage()

  local matches = get_filtered_catalog(filter_text)
  scroll_pane.clear()

  local shown = 0
  for _, entry in ipairs(matches) do
    local cb = scroll_pane.add{
      type = "checkbox",
      caption = entry.label,
      state = not not storage.enabled[entry.id]
    }
    cb.tags = { metric_id = entry.id }
    shown = shown + 1
    if shown >= 200 then
      break
    end
  end

  if shown == 0 then
    scroll_pane.add{
      type = "label",
      caption = "Nenhuma variavel encontrada."
    }
  end
end

local function toggle_hud_window(player)
  if not player or not player.valid then return end

  local existing = player.gui.screen["stream_hud_window"]
  if existing then
    existing.destroy()
    return
  end

  ensure_storage()

  local frame = player.gui.screen.add{
    type = "frame",
    name = "stream_hud_window",
    direction = "vertical"
  }
  frame.style.width = 460
  frame.style.height = 560

  local header = frame.add{
    type = "flow",
    name = "stream_hud_header",
    direction = "horizontal"
  }
  header.style.vertical_align = "center"
  header.style.horizontal_spacing = 8

  local title_lbl = header.add{
    type = "label",
    caption = "LiveStream"
  }
  title_lbl.style.font = "heading-2"

  local pusher = header.add{
    type = "empty-widget"
  }
  pusher.style.horizontally_stretchable = true

  local search_box = header.add{
    type = "textfield",
    name = "stream_hud_search",
    text = storage.hud_filter or ""
  }
  search_box.style.width = 180

  local close_btn = header.add{
    type = "button",
    name = "stream_hud_close",
    caption = "X"
  }
  close_btn.style.width = 30
  close_btn.style.height = 30

  local scroll = frame.add{
    type = "scroll-pane",
    name = "stream_hud_scroll",
    direction = "vertical"
  }
  scroll.style.width = 436
  scroll.style.height = 440

  local footer = frame.add{
    type = "flow",
    name = "stream_hud_footer",
    direction = "horizontal"
  }
  footer.style.vertical_align = "center"
  footer.style.horizontal_spacing = 10
  footer.style.top_margin = 6

  local check_all_btn = footer.add{
    type = "button",
    name = "stream_hud_check_all",
    caption = "Marcar Tudo"
  }

  local uncheck_all_btn = footer.add{
    type = "button",
    name = "stream_hud_uncheck_all",
    caption = "Desmarcar Tudo"
  }

  populate_hud_list(scroll, storage.hud_filter or "")
  frame.auto_center = true
end

script.on_init(function()
  ensure_storage()
  write_catalog()
  storage.catalog_written = true
  ensure_all_top_buttons()
end)

script.on_configuration_changed(function()
  ensure_storage()
  write_catalog()
  storage.catalog_written = true
  ensure_all_top_buttons()
end)

script.on_event(defines.events.on_player_created, function(event)
  local player = game.get_player(event.player_index)
  ensure_top_button(player)
end)

script.on_event(defines.events.on_player_joined_game, function(event)
  local player = game.get_player(event.player_index)
  ensure_top_button(player)
end)

script.on_event(defines.events.on_gui_click, function(event)
  local el = event.element
  if not el or not el.valid then return end
  local player = game.get_player(event.player_index)
  if not player then return end

  if el.name == "stream_hud_toggle" then
    toggle_hud_window(player)
  elseif el.name == "stream_hud_close" then
    local win = player.gui.screen["stream_hud_window"]
    if win then win.destroy() end
  elseif el.name == "stream_hud_check_all" then
    ensure_storage()
    local matches = get_filtered_catalog(storage.hud_filter or "")
    local limit = math.min(#matches, 200)
    for i = 1, limit do
      storage.enabled[matches[i].id] = true
    end
    local win = player.gui.screen["stream_hud_window"]
    if win then populate_hud_list(win["stream_hud_scroll"], storage.hud_filter or "") end
  elseif el.name == "stream_hud_uncheck_all" then
    ensure_storage()
    local q = storage.hud_filter or ""
    if q == "" then
      storage.enabled = {}
    else
      local matches = get_filtered_catalog(q)
      for _, entry in ipairs(matches) do
        storage.enabled[entry.id] = nil
      end
    end
    local win = player.gui.screen["stream_hud_window"]
    if win then populate_hud_list(win["stream_hud_scroll"], storage.hud_filter or "") end
  end
end)

script.on_event(defines.events.on_gui_checked_state_changed, function(event)
  local el = event.element
  if not el or not el.valid or not el.tags or not el.tags.metric_id then return end
  ensure_storage()
  local metric_id = el.tags.metric_id
  if el.state then
    storage.enabled[metric_id] = true
  else
    storage.enabled[metric_id] = nil
  end
end)

script.on_event(defines.events.on_gui_text_changed, function(event)
  local el = event.element
  if not el or not el.valid or el.name ~= "stream_hud_search" then return end
  ensure_storage()
  storage.hud_filter = el.text or ""

  local player = game.get_player(event.player_index)
  if not player then return end
  local win = player.gui.screen["stream_hud_window"]
  if not win then return end
  populate_hud_list(win["stream_hud_scroll"], storage.hud_filter)
end)

script.on_event(defines.events.on_player_crafted_item, function(event)
  ensure_storage()
  if not storage.enabled["player:crafted"] then return end
  local player = game.get_player(event.player_index)
  if not player then return end
  storage.crafted[player.name] = (storage.crafted[player.name] or 0) + (event.item_stack.count or 1)
end)

script.on_event(defines.events.on_player_mined_entity, function(event)
  ensure_storage()
  if not storage.enabled["player:mined"] then return end
  local player = game.get_player(event.player_index)
  if not player then return end
  storage.mined[player.name] = (storage.mined[player.name] or 0) + 1
end)

script.on_event(defines.events.on_player_died, function(event)
  ensure_storage()
  if not storage.enabled["player:deaths"] then return end
  local player = game.get_player(event.player_index)
  if not player then return end
  storage.deaths[player.name] = (storage.deaths[player.name] or 0) + 1
end)

script.on_nth_tick(60, function(event)
  ensure_storage()
  ensure_all_top_buttons()

  if not storage.catalog_written then
    write_catalog()
    storage.catalog_written = true
  end

  local force = game.forces["player"]
  if not force then return end

  local enabled = storage.enabled
  local metrics = {}

  local need_player = enabled["player:crafted"] or enabled["player:mined"] or enabled["player:deaths"] or enabled["player:online"]
  local players_data = {}
  local sum_crafted, sum_mined, sum_deaths, max_online_ticks = 0, 0, 0, 0

  if need_player then
    for _, p in pairs(game.connected_players) do
      local c = storage.crafted[p.name] or 0
      local m = storage.mined[p.name] or 0
      local d = storage.deaths[p.name] or 0
      local ticks = p.online_time or 0
      local h = math.floor(ticks / 216000)

      players_data[p.name] = {
        crafted_manual = c,
        mined_manual = m,
        deaths = d,
        online_hours = h,
        online_formatted = format_hm(ticks)
      }

      sum_crafted = sum_crafted + c
      sum_mined = sum_mined + m
      sum_deaths = sum_deaths + d
      if ticks > max_online_ticks then max_online_ticks = ticks end
    end

    if #game.connected_players == 0 and enabled["player:online"] then
      max_online_ticks = event.tick or 0
    end

    if enabled["player:crafted"] then
      table.insert(metrics, { id = "player:crafted", label = "player:crafted", by_player_key = "crafted_manual", value = sum_crafted })
    end
    if enabled["player:mined"] then
      table.insert(metrics, { id = "player:mined", label = "player:mined", by_player_key = "mined_manual", value = sum_mined })
    end
    if enabled["player:deaths"] then
      table.insert(metrics, { id = "player:deaths", label = "player:deaths", by_player_key = "deaths", value = sum_deaths })
    end
    if enabled["player:online"] then
      table.insert(metrics, {
        id = "player:online",
        label = "player:online",
        by_player_key = "online_hours",
        formatted_key = "online_formatted",
        value = math.floor(max_online_ticks / 216000),
        formatted_value = format_hm(max_online_ticks)
      })
    end
  end

  local ks_list = nil
  local function get_ks_list()
    if not ks_list then
      ks_list = {}
      for _, surf in pairs(game.surfaces) do
        local s = force.get_kill_count_statistics(surf)
        if s then table.insert(ks_list, s) end
      end
    end
    return ks_list
  end

  if enabled["total:kills"] then
    local total = 0
    for _, s in ipairs(get_ks_list()) do
      for _, count in pairs(s.input_counts) do
        if count and count > 0 then total = total + count end
      end
    end
    table.insert(metrics, { id = "total:kills", label = "total:kills", value = total })
  end

  local prod_list = nil
  local function get_prod_list()
    if not prod_list then
      prod_list = {}
      for _, surf in pairs(game.surfaces) do
        local p = force.get_item_production_statistics(surf)
        if p then table.insert(prod_list, p) end
      end
    end
    return prod_list
  end

  for id, is_on in pairs(enabled) do
    if is_on then
      if string.sub(id, 1, 5) == "kill:" then
        local entity_name = string.sub(id, 6)
        local val = 0
        for _, s in ipairs(get_ks_list()) do
          val = val + (s.get_input_count(entity_name) or 0)
        end
        table.insert(metrics, {
          id = id,
          label = id,
          value = val
        })
      elseif string.sub(id, 1, 8) == "prod_in:" then
        local item_name = string.sub(id, 9)
        local val = 0
        for _, p in ipairs(get_prod_list()) do
          val = val + (p.get_input_count(item_name) or 0)
        end
        table.insert(metrics, {
          id = id,
          label = id,
          value = val
        })
      elseif string.sub(id, 1, 9) == "prod_out:" then
        local item_name = string.sub(id, 10)
        local val = 0
        for _, p in ipairs(get_prod_list()) do
          val = val + (p.get_output_count(item_name) or 0)
        end
        table.insert(metrics, {
          id = id,
          label = id,
          value = val
        })
      end
    end
  end

  local payload = {
    tick = event.tick,
    players = players_data,
    metrics = metrics
  }

  helpers.write_file("stream-stats.json", helpers.table_to_json(payload), false)
end)
