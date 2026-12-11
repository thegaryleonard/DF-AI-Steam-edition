-- dfai-diplomacy: advance a pending diplomat meeting by one step.
-- In DF 53 a liaison/diplomat meeting waits behind a DIPLOMACY alert until a
-- player clicks it; df-ai never did, so every diplomat "could not complete a
-- meeting and has left unhappy". Run repeatedly (the supervisor does) until it
-- prints IDLE. Prints the meeting text so it shows up in logs.
local gps = df.global.gps
local d = df.global.game.main_interface.diplomacy
local p = df.global.plotinfo

local function row(y)
  local s = {}
  for x = 0, gps.dimx - 1 do
    local t = dfhack.screen.readTile(x, y)
    s[#s + 1] = (t and t.ch and t.ch >= 32 and t.ch < 127) and string.char(t.ch) or ' '
  end
  return table.concat(s)
end

local function click_text(text)
  for y = 0, gps.dimy - 1 do
    local x = row(y):find(text, 1, true)
    if x then
      local tx = x - 1 + #text // 2
      local tw, th = gps.screen_pixel_x // gps.dimx, gps.screen_pixel_y // gps.dimy
      gps.mouse_x, gps.mouse_y = tx, y
      gps.precise_mouse_x, gps.precise_mouse_y = tx * tw + tw // 2, y * th + th // 2
      local e = df.global.enabler
      e.mouse_lbut, e.mouse_lbut_down = 1, 1
      require('gui').simulateInput(dfhack.gui.getCurViewscreen(), '_MOUSE_L')
      e.mouse_lbut, e.mouse_lbut_down = 0, 0
      return true
    end
  end
  return false
end

local function said()
  local t = {}
  for _, w in ipairs(d.text.word) do t[#t + 1] = w.str end
  return dfhack.df2utf(table.concat(t, ' '))
end

if not d.open then
  if #p.dipscript_popups > 0 then
    print(click_text('DIPLOMACY') and 'OPENED meeting' or 'WAITING (DIPLOMACY alert not on screen)')
  else
    print('IDLE')
  end
elseif d.selecting_land_holder_position then
  -- land holder (baron etc.) appointment ("Elevate whom?"). Pick a civilian
  -- adult with no post and no squad, best social skills, fewest item demands
  -- (a noble's liked items become mandates), least stressed. Scroll them to
  -- the top of the list, then (next run, once drawn) click their name row;
  -- one click assigns and the meeting moves on. Verified 2026-12-11 (Barony).
  local SOCIAL = {'PERSUASION', 'NEGOTIATION', 'LEADERSHIP', 'CONVERSATION',
    'FLATTERY', 'CONSOLE', 'PACIFY', 'JUDGING_INTENT', 'INTIMIDATION',
    'COMEDY', 'LYING', 'RECORD_KEEPING', 'APPRAISAL'}
  local pos = -1
  for i = 0, #d.land_holder_assigned_hfid - 1 do
    if d.land_holder_assigned_hfid[i] == -1 then pos = i break end
  end
  if pos >= 0 and d.land_holder_selected_pos ~= pos then d.land_holder_selected_pos = pos end
  local taken = {}
  for i = 0, #d.land_holder_assigned_hfid - 1 do taken[d.land_holder_assigned_hfid[i]] = true end
  local bi, bs, bu
  for i = 0, #d.land_holder_avail_hfid - 1 do
    local id = d.land_holder_avail_hfid[i]
    local hf = not taken[id] and df.historical_figure.find(id)
    local u = hf and df.unit.find(hf.unit_id)
    if u and not dfhack.units.isDead(u) and dfhack.units.isAdult(u)
       and u.military.squad_id == -1 and not dfhack.units.getNoblePositions(u) then
      local s = 0
      for _, k in ipairs(SOCIAL) do s = s + dfhack.units.getEffectiveSkill(u, df.job_skill[k]) end
      local soul = u.status.current_soul
      for _, pr in ipairs(soul and soul.preferences or {}) do
        if pr.type == df.unitpref_type.LikeItem then s = s - 10 end
      end
      s = s - dfhack.units.getStressCategory(u)
      if not bs or s > bs then bi, bs, bu = i, s, u end
    end
  end
  if not bi then bi = 0 end -- nobody fits: take the first in the list rather than freeze
  local who = bu and dfhack.df2utf(dfhack.units.getReadableName(bu)) or ('hf ' .. d.land_holder_avail_hfid[bi])
  -- the name as drawn: DF (CP437) bytes, non-ASCII shows as ' ' in row()
  local key
  if bu then
    key = dfhack.translation.translateName(bu.name, false):gsub('[\128-\255]', ' ') .. ','
  end
  if d.scroll_position_land_holder_hf ~= bi then
    d.scroll_position_land_holder_hf = bi
    print('LANDHOLDER scrolling to ' .. who .. ' for: ' .. said())
  elseif key and click_text(key) then
    print('LANDHOLDER chose ' .. who .. ' for: ' .. said())
  else
    print('STUCK land holder selection (' .. who .. ' not on screen): ' .. said())
  end
elseif d.taking_requests then
  -- ask for something every time (user: "just request something, anything.
  -- meat is good since were always short"): meat first, then fish and cheese
  local WANT = {Meat = 4, Fish = 3, Cheese = 2, MeatFishRecipes = 2}
  local asked = {}
  local req = d.dipev and d.dipev.sell_requests
  if req then
    for cat, pri in pairs(WANT) do
      local v = req.priority[df.entity_sell_category[cat]]
      if v and #v > 0 then
        for i = 0, #v - 1 do if v[i] < pri then v[i] = pri end end
        asked[#asked + 1] = ('%s (%d kinds)'):format(cat, #v)
      end
    end
  end
  local what = #asked > 0 and table.concat(asked, ', ') or 'nothing on offer'
  print(click_text('Done') and ('REQUESTS done: asked for ' .. what) or 'STUCK on requests screen')
else
  local text = said()
  -- answers to requests that come with a choice. The elves' tree-felling cap is
  -- refused: wood is the fort's charcoal for smelting and armor, and a little
  -- conflict is welcome on stream. Anything unknown takes the first answer
  -- rather than freezing the game (DF waits forever on this screen).
  local CHOICES = {
    {'We cannot stop production', 'REFUSED tree cap: '},
    {'We will not be bound', 'REFUSED: '},
  }
  for _, c in ipairs(CHOICES) do
    if click_text(c[1]) then print(c[2] .. text) return end
  end
  if click_text('Okay') then print('SAID ' .. text) return end
  for y = 0, gps.dimy - 1 do
    local r = row(y)
    local opt = r:match('^        (%u.+[%.!])%s*$')
    if opt and #opt > 12 and not text:find(opt, 1, true) then
      if click_text(opt) then print('CHOSE "' .. opt .. '" for: ' .. text) return end
    end
  end
  print('STUCK ' .. text)
end
