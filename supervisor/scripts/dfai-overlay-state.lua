-- dfai-overlay-state: print one JSON snapshot of the fort for the stream overlay.
-- Read-only and cheap (no history scans); history/artifact data is cached
-- separately by dfai-overlay-history.
local json = require('json')

local function name_of(hfname, english)
  return dfhack.df2utf(dfhack.translation.translateName(hfname, english or false))
end

local function unit_card(u)
  if not u then return nil end
  local soul = u.status.current_soul
  local card = {
    id = u.id,
    name = dfhack.df2utf(dfhack.units.getReadableName(u)),
    profession = dfhack.df2utf(dfhack.units.getProfessionName(u)),
    age = math.floor(dfhack.units.getAge(u) or 0),
    stress = soul and soul.personality.stress or 0,
    job = u.job.current_job and dfhack.df2utf(dfhack.job.getName(u.job.current_job)) or 'Idle',
    skills = {}, thoughts = {}, family = {},
  }
  if soul then
    local sk = {}
    for _, s in ipairs(soul.skills) do
      if s.rating > 0 then
        sk[#sk + 1] = { name = df.job_skill.attrs[s.id].caption_noun, level = s.rating }
      end
    end
    table.sort(sk, function(a, b) return a.level > b.level end)
    for i = 1, math.min(5, #sk) do card.skills[i] = sk[i] end
    local em = soul.personality.emotions
    for i = #em - 1, math.max(0, #em - 12), -1 do
      local e = em[i]
      if e.type ~= df.emotion_type.ANYTHING and e.thought ~= -1 then card.thoughts[#card.thoughts + 1] = {
        emotion = df.emotion_type[e.type] or '?',
        about = df.unit_thought_type[e.thought] or '?',
        strength = e.strength,
      } end
    end
  end
  -- extras for the spectator card (bottom of the broadsheet)
  card.race = dfhack.df2utf(dfhack.units.getRaceReadableName and dfhack.units.getRaceReadableName(u) or '')
  card.male = u.sex == 1
  card.citizen = dfhack.units.isCitizen(u)
  -- creatures off the street (forgotten beasts above all): their physical description
  if not card.citizen then
    local raw = df.creature_raw.find(u.race)
    local caste = raw and raw.caste[u.caste]
    if caste and caste.description ~= '' then card.description = dfhack.df2utf(caste.description) end
    if dfhack.units.isForgottenBeast and dfhack.units.isForgottenBeast(u) then card.race = 'Forgotten Beast'
    elseif dfhack.units.isGreatDanger(u) then card.danger = true end
  end
  -- only wounds that still hurt or bleed (old healed scars stay in body.wounds)
  card.wounds = 0
  for _, w in ipairs(u.body.wounds) do
    local live = false
    for _, wp in ipairs(w.parts) do if (wp.bleeding or 0) > 0 or (wp.pain or 0) > 0 then live = true end end
    if live then card.wounds = card.wounds + 1 end
  end
  card.unconscious = u.flags1.has_mood == false and (u.counters.unconscious or 0) > 0
  card.hungry = (u.counters2.hunger_timer or 0) > 50000
  card.thirsty = (u.counters2.thirst_timer or 0) > 25000
  card.tired = (u.counters2.sleepiness_timer or 0) > 57600
  card.strange_mood = (u.mood ~= -1 and df.mood_type[u.mood]) or nil
  local sq = df.squad.find(u.military.squad_id)
  card.squad = sq and dfhack.df2utf(dfhack.translation and dfhack.translation.translateName(sq.name, true) or dfhack.TranslateName(sq.name, true)) or nil
  if sq and sq.alias ~= '' then card.squad = dfhack.df2utf(sq.alias) end
  if sq and (card.squad == nil or card.squad == '') then card.squad = 'Squad ' .. sq.id end
  card.needs = {}
  if soul then
    local nd = {}
    for _, n in ipairs(soul.personality.needs) do
      if n.focus_level < -1000 then
        local label = df.need_type[n.id] or '?'
        if n.id == df.need_type.PrayOrMeditate then
          local d = df.historical_figure.find(n.deity_id)
          label = d and ('Pray to ' .. name_of(d.name, false)) or 'Pray or meditate'
        end
        nd[#nd + 1] = { name = label, focus = n.focus_level }  -- name_of already returns UTF-8
      end
    end
    table.sort(nd, function(a, b) return a.focus < b.focus end)
    for i = 1, math.min(4, #nd) do card.needs[i] = nd[i].name end
  end
  local hf = df.historical_figure.find(u.hist_figure_id)
  if hf then
    card.born = hf.born_year
    for _, l in ipairs(hf.histfig_links) do
      local o = df.historical_figure.find(l.target_hf)
      card.family[#card.family + 1] = {
        relation = df.histfig_hf_link_type[l:getType()],
        name = o and name_of(o.name, true) or '?',
        alive = o and o.died_year == -1 or false,
      }
    end
  end
  return card
end

local out = { ok = dfhack.isMapLoaded() }
if out.ok then
  local site = df.global.world.world_data.active_site[0]
  local citizens = {}
  for _, u in ipairs(df.global.world.units.active) do
    if dfhack.units.isCitizen(u) then citizens[#citizens + 1] = u end
  end
  local months = { 'Granite', 'Slate', 'Felsite', 'Hematite', 'Malachite', 'Galena',
                   'Limestone', 'Sandstone', 'Timber', 'Moonstone', 'Opal', 'Obsidian' }
  local tick = df.global.cur_year_tick
  out.fort = {
    name = site and name_of(site.name, true) or '?',
    dwarvish = site and name_of(site.name, false) or '?',
    world = name_of(df.global.world.world_data.name, true),
    year = df.global.cur_year,
    tick = df.global.cur_year_tick,
    month = months[tick // 33600 + 1],
    day = (tick % 33600) // 1200 + 1,
    population = #citizens,
    age_days = df.global.plotinfo.fortress_age // 1200,   -- days since embark: running stories can't predate the fort
  }
  -- tavern keepers on duty at this site (df-ai keeps none by default since the spring brawls): the paper's
  -- 'the keeper pours...' lines print only while somebody actually holds the job
  pcall(function()
    local n = 0
    for _, o in ipairs(df.global.world.occupations.all) do
      if o.type == df.occupation_type.TAVERN_KEEPER and o.unit_id ~= -1 and o.site_id == df.global.plotinfo.site_id then n = n + 1 end
    end
    out.fort.keepers = n
  end)
  -- weather at the fort: current_weather is a 5x5 grid of none/rain/snow
  local wx = { rain = 0, snow = 0, clear = 0 }
  local cw = df.global.current_weather
  for x = 0, 4 do for y = 0, 4 do
    local v = cw[x][y]
    if v == df.weather_type.Rain then wx.rain = wx.rain + 1
    elseif v == df.weather_type.Snow then wx.snow = wx.snow + 1
    else wx.clear = wx.clear + 1 end
  end end
  local seasons = { 'Spring', 'Summer', 'Autumn', 'Winter' }
  local part = ({ 'Early ', 'Mid', 'Late ' })[(tick // 33600) % 3 + 1]
  out.weather = {
    kind = (wx.snow > wx.rain and wx.snow > 0) and 'snow' or (wx.rain > 0 and 'rain' or 'clear'),
    amount = math.max(wx.rain, wx.snow) / 25,
    season = part .. (part == 'Mid' and string.lower(seasons[tick // 100800 + 1]) or seasons[tick // 100800 + 1]),
  }
  local follow = df.unit.find(df.global.plotinfo.follow_unit)
  if not follow or not dfhack.units.isCitizen(follow) then
    -- rotate through citizens every ~2 minutes of wall time when nobody is followed
    follow = #citizens > 0 and citizens[(os.time() // 120) % #citizens + 1] or nil
  end
  out.dwarf = unit_card(follow)
  -- the room tour (dfai-room-tour) has the camera: show the room on the card
  local tour = rawget(_G, 'dfai_tour')
  if tour and tour.current then
    out.tour = { name = tour.current.name, kind = tour.current.kind, detail = tour.current.detail }
    if tour.current.statue then out.tour.statue = tour.current.statue end
    -- live facts for the On Camera card: who is here and what the workshop is making
    local okl, live = pcall(function()
      local p = tour.current.pos
      if not p then return nil end
      local L = { present = {}, people = 0, animals = 0 }
      local b = dfhack.buildings.findAtTile(p)
      if b and #b.jobs > 0 then
        local j = b.jobs[0]
        L.job = dfhack.df2utf(dfhack.job.getName(j))
        local w = dfhack.job.getWorker(j)
        if w then L.worker = dfhack.df2utf(dfhack.units.getReadableName(w)):gsub(',.*$', ''):gsub('%s*"[^"]*"', '') end
        L.queued = #b.jobs
      end
      for _, u in ipairs(df.global.world.units.active) do
        if u.pos.z == p.z and math.abs(u.pos.x - p.x) <= 7 and math.abs(u.pos.y - p.y) <= 7
            and dfhack.units.isAlive(u) and not dfhack.units.isHidden(u) then
          if dfhack.units.isCitizen(u) or dfhack.units.isVisitor(u) then
            L.people = L.people + 1
            if #L.present < 3 then
              local cj = u.job.current_job
              L.present[#L.present + 1] = {
                name = dfhack.df2utf(dfhack.units.getReadableName(u)):gsub(',.*$', ''):gsub('%s*"[^"]*"', ''),
                doing = cj and dfhack.df2utf(dfhack.job.getName(cj)) or nil }
            end
          elseif dfhack.units.isAnimal(u) then
            L.animals = L.animals + 1
          end
        end
      end
      return L
    end)
    if okl then out.tour.live = live end
  end
  -- the unit the spectator camera is actually following (any creature), for the on-camera card
  local cam = df.unit.find(df.global.plotinfo.follow_unit)
  if cam then
    local okc, c = pcall(unit_card, cam)
    out.followed = okc and c or { id = cam.id, name = dfhack.df2utf(dfhack.units.getReadableName(cam)) }
  end
  -- the BREAKING NEWS crawl (overlay.html renderCrawl): what the stream camera is fighting over right now.
  -- Read-only: the room tour's own fight/threat state, the one conflict event it follows, invader counts.
  local oka, alert = pcall(function()
    local A, t = {}, rawget(_G, 'dfai_tour')
    local function uname(u)
      local s = dfhack.df2utf(dfhack.units.getReadableName(u)):gsub(',.*$', ''):gsub('%s*"[^"]*"', '')
      return s
    end
    local function race_of(u)
      local raw = df.creature_raw.find(u.race)
      return raw and dfhack.df2utf(raw.name[0]) or ''
    end
    local function beast_kind(u)
      if dfhack.units.isForgottenBeast(u) then return 'forgotten beast' end
      if dfhack.units.isTitan(u) then return 'titan' end
      if dfhack.units.isDemon(u) then return 'demon' end
      if dfhack.units.isMegabeast(u) or dfhack.units.isSemiMegabeast(u) then return 'megabeast' end
      return nil
    end
    local function turned(u)   -- a citizen changed by a were-curse (race differs from the one it was born as)
      local ok, r = pcall(function() return u.enemy.normal_race ~= -1 and u.race ~= u.enemy.normal_race end)
      return ok and r
    end
    local function foe_of(u)
      return { name = uname(u), race = race_of(u), beast = beast_kind(u), invader = u.flags1.active_invader or nil }
    end
    -- invaders on the map, standing and fallen
    local up, down, irace = 0, 0, nil
    for _, u in ipairs(df.global.world.units.active) do
      if u.flags1.active_invader or u.flags2.visitor_uninvited then
        if dfhack.units.isDead(u) then down = down + 1
        elseif dfhack.units.isActive(u) and not u.flags1.caged then up = up + 1; irace = irace or race_of(u) end
      end
    end
    A.invaders, A.invaders_fallen, A.invader_race = up, down, irace
    local camu = df.unit.find(df.global.plotinfo.follow_unit)
    if t and t.fight then
      A.fight = { level = df.conflict_level[t.fight.level] or tostring(t.fight.level), sides = t.fight.sides, n = t.fight.n }
      local cits, foe, fighter, were = 0, nil, nil, false
      for _, a in ipairs(df.global.world.activities.all) do
        for _, e in ipairs(a.events) do
          if e.event_id == t.fight.id and df.activity_event_conflictst:is_instance(e) then
            for _, sd in ipairs(e.sides) do
              for _, id in ipairs(sd.unit_ids) do
                local u = df.unit.find(id)
                if u and not dfhack.units.isDead(u) then
                  if dfhack.units.isCitizen(u) then
                    cits = cits + 1
                    if turned(u) then were = true; foe = foe or foe_of(u) else fighter = fighter or uname(u) end
                  elseif not foe or (beast_kind(u) and not foe.beast) then
                    foe = foe_of(u)
                  end
                end
              end
            end
          end
        end
      end
      A.fight.cits, A.were = cits, were or nil
      A.foe, A.fighter = foe, fighter
    end
    if t and t.threat then
      A.threat = true
      if camu and not A.foe and not dfhack.units.isCitizen(camu) then A.foe = foe_of(camu) end
    end
    if camu and dfhack.units.isCitizen(camu) and not turned(camu) then A.fighter = uname(camu) end
    return A
  end)
  if oka then out.alert = alert end
  out.names = {}   -- citizen names for the Herald's letters and bylines
  for i = 1, math.min(#citizens, 60) do
    out.names[i] = dfhack.df2utf(dfhack.units.getReadableName(citizens[i])):gsub(',.*$', ''):gsub('%s*"[^"]*"', '')
  end
  out.events = {}
  local reps = df.global.world.status.reports
  -- Masterworks are news while they're rare: at most one story a game month,
  -- and only a dwarf's first, the first of an item, or one a season after the
  -- last story. A few years in, nearly everything they make is a masterwork
  -- and it filled the paper.
  local MKEY, MONTH, SEASON = 'dfai-herald-masterworks', 33600, 100800
  local mw = dfhack.persistent.getSiteData(MKEY, {makers = {}, kinds = {}, last = -1, ok = {}, no = {}})
  local mw_changed = false
  do
    local todo = {}
    for i = math.max(0, #reps - 2000), #reps - 1 do
      local r = reps[i]
      if r.flags.announcement and (df.announcement_type[r.type] == 'MASTERPIECE_CRAFTED' or df.announcement_type[r.type] == 'MASTERFUL_IMPROVEMENT')
          and not mw.ok[tostring(r.id)] and not mw.no[tostring(r.id)] then
        todo[#todo + 1] = r
      end
    end
    for _, r in ipairs(todo) do
      local t = dfhack.df2utf(r.text)
      local maker = t:match('^(.-) has ') or '?'
      local item = (t:match('masterpiece (.-)!?$') or ''):gsub('%[%d+%]', ''):gsub('[^%a%s]', ''):gsub('%s+$', '')
      local kind = item:match('(%w+)$') or item
      local at = r.year * 403200 + r.time
      local gap = mw.last < 0 and math.huge or at - mw.last
      local news = gap >= MONTH and (not mw.makers[maker] or not mw.kinds[kind] or gap >= SEASON)
      if news then
        mw.makers[maker], mw.kinds[kind], mw.last = true, true, at
        mw.ok[tostring(r.id)] = true
      else
        mw.no[tostring(r.id)] = true
      end
      mw_changed = true
    end
    -- the decisions only matter while the reports are in the game's log
    local oldest = #reps > 0 and reps[math.max(0, #reps - 2000)].id or 0
    for _, set in ipairs({mw.ok, mw.no}) do
      for id in pairs(set) do if tonumber(id) < oldest then set[id] = nil mw_changed = true end end
    end
    if mw_changed then dfhack.persistent.saveSiteData(MKEY, mw) end
  end
  local function quiet_masterwork(r)
    return (df.announcement_type[r.type] == 'MASTERPIECE_CRAFTED' or df.announcement_type[r.type] == 'MASTERFUL_IMPROVEMENT') and not mw.ok[tostring(r.id)]
  end
  -- scan well past combat spam (one fight can log hundreds of non-announcement reports)
  for i = #reps - 1, math.max(0, #reps - 2000), -1 do
    if #out.events >= 8 then break end
    local r = reps[i]
    local text = dfhack.df2utf(r.text)
    if r.flags.announcement and #out.events < 8 and not text:find(' cancels ') and not quiet_masterwork(r) then
      out.events[#out.events + 1] = { text = text, year = r.year, type = df.announcement_type[r.type], id = r.id }
    end
  end
  -- big events for the Herald's illustrated "Breaking News" (deaths, sieges, moods, artifacts, migrants...)
  local BIG = {}
  for _, n in ipairs{'CITIZEN_DEATH','PET_DEATH','BERSERK_CITIZEN','CITIZEN_TANTRUM','POSSESSED_TANTRUM','STRANGE_MOOD',
      'ARTIFACT_BEGUN','MADE_ARTIFACT','NAMED_ARTIFACT','MEGABEAST_ARRIVAL','WEREBEAST_ARRIVAL','BEAST_AMBUSH','NIGHT_ATTACK_STARTS',
      'GHOST_ATTACK','BUILDING_TOPPLED_BY_GHOST','MIGRANT_ARRIVAL','MIGRANT_ARRIVAL_NAMED','D_MIGRANTS_ARRIVAL','CARAVAN_ARRIVAL',
      'FIRST_CARAVAN_ARRIVAL','BIRTH_CITIZEN','MARRIAGE','CAVE_COLLAPSE','STRUCK_DEEP_METAL','FEATURE_DISCOVERY',
      'MASTERPIECE_CRAFTED','SOLDIER_BECOMES_MASTER','AMBUSH_DEFENDER','AMBUSH_RESIDENT'} do BIG[n] = true end
  out.big = {}
  local seen_type = {}   -- newest one of each kind, so a run of masterpieces doesn't crowd out a death
  for i = #reps - 1, math.max(0, #reps - 300), -1 do
    local r = reps[i]
    if #out.big >= 6 then break end
    local tn = df.announcement_type[r.type]
    if r.flags.announcement and tn and not quiet_masterwork(r) then
      local text = (BIG[tn] or tn:find('SIEGE') or tn:find('INVASION')) and dfhack.df2utf(r.text)
      if not text then
        -- sieges have no single announcement type; catch them by wording
        local t = dfhack.df2utf(r.text)
        if t:find('vile force') or t:find('siege') then text = t; tn = 'SIEGE' end
      end
      if text and not seen_type[tn] then
        seen_type[tn] = true
        out.big[#out.big + 1] = { id = r.id, type = tn, text = text, year = r.year, tick = r.time }
      end
    end
  end
  -- the Herald's desks (Health & Waterworks, the War Office, Public Works):
  -- the project scripts' own site data parsed into numbers, plus counts over
  -- the citizens and squads. No map scans; every piece is pcall'd on its own.
  local function sd(k)
    local okd, v = pcall(dfhack.persistent.getSiteData, k, {})
    return (okd and type(v) == 'table') and v or {}
  end
  local function num(s, pat)
    local v = type(s) == 'string' and s:match(pat) or nil
    return v and tonumber(v) or nil
  end
  local function short(u)
    return (dfhack.df2utf(dfhack.units.getReadableName(u)):gsub(',.*$', ''):gsub('%s*"[^"]*"', ''))
  end
  pcall(function()   -- the infirmary (dfai-hospital-water) and the wounded right now
    local h = sd('dfai-hospital-water')
    local l = type(h.last) == 'string' and not h.last:find('^error') and h.last or nil
    local H = { froze = h.froze and true or false, lasting = tonumber(h.lasting) }
    if l then
      H.hospitals = num(l, '^(%d+) hospital')
      H.served = num(l, '(%d+) beside lasting water')
      H.beds = num(l, '%((%d+) beds there%)')
      H.waters = num(l, '(%d+) lasting water point')
    end
    local wounded, thirsty, names = 0, 0, {}
    -- same patient test as the hospital helper (scars + going prone in a
    -- crowd are not patients)
    local okp, hw = pcall(reqscript, 'dfai-hospital-water')
    local patient = okp and hw.is_patient or function(u) return #u.body.wounds > 0 and u.flags1.on_ground end
    for _, u in ipairs(citizens) do
      if patient(u) then
        wounded = wounded + 1
        if (u.counters2.thirst_timer or 0) >= 40000 then
          thirsty = thirsty + 1
          if #names < 3 then names[#names + 1] = short(u) end
        end
      end
    end
    H.wounded, H.thirsty, H.thirsty_names = wounded, thirsty, names
    out.health = H
  end)
  pcall(function()   -- the deep fort over the cavern lake (dfai-deepfort)
    local d = sd('dfai-deepfort')
    local site = type(d.site) == 'table' and d.site or nil
    local l = type(d.last) == 'string' and d.last or ''
    if not site and l == '' then return end
    local D = {}
    if site then
      D.z, D.cavern, D.lake, D.phase = site.z, site.cavern, site.lake and true or false, site.phase
      if type(site.corridor) == 'table' then D.corridor = site.corridor.n end
    end
    local a, b = l:match('(%d+) of (%d+) to go')
    if a then D.stair_left, D.stair_total = tonumber(a), tonumber(b) end
    a, b = l:match('corridor at level %-?%d+: (%d+) of (%d+)')
    if a then D.dug, D.corridor = tonumber(a), tonumber(b) end
    a, b = l:match('waits for (%d+) citizens %((%d+) now%)')
    if a then D.waits, D.pop = tonumber(a), tonumber(b) end
    if l:find('rooms and a well ordered') or l:find('^deep fort at level') then D.rooms = true end
    if l:find('^looking for a cavern lake') then D.looking = true end
    out.deepfort = D
  end)
  pcall(function()   -- public works: the curtain wall, the mist generator, the catacombs
    local P = {}
    local wl = sd('dfai-walls').last
    if type(wl) == 'string' and not wl:find('error') then
      local W = { side = wl:match('gate on the (%a+) side') }
      local a, b = wl:match('(%d+) of (%d+) segments up')
      if a then W.done, W.total = tonumber(a), tonumber(b) end
      a = wl:match('standing, (%d+) segments')
      if a then W.done, W.total, W.standing = tonumber(a), tonumber(a), true end
      W.trees = num(wl, ', (%d+) waiting on trees')
      if wl:find('wait for %d+ citizens') then W.waits = num(wl, 'wait for (%d+) citizens') end
      if wl:find('on hold') then W.hold = true end
      P.walls = W
    end
    local ml = sd('dfai-mist').last
    if type(ml) == 'string' and not ml:find('error') then
      local M = {}
      if ml:find('running') then M.stage, M.water, M.clouds = 'running', num(ml, '(%d)/7'), num(ml, '(%d+) mist clouds')
      elseif ml:find('priming') then M.stage, M.water = 'priming', num(ml, '(%d)/7')
      elseif ml:find('windmills are still') then M.stage = 'becalmed'
      elseif ml:find('not joined') then M.stage = 'broken'
      elseif ml:find('machines %d+ left') then
        M.stage, M.left, M.mills, M.mills_total = 'machines', num(ml, 'machines (%d+) left'), num(ml, 'windmills (%d+) of'), num(ml, 'windmills %d+ of (%d+)')
      elseif ml:find('statues and the holes') then M.stage, M.left, M.statues = 'shaft', num(ml, ': (%d+) left'), num(ml, '%((%d+) of 4 statues')
      elseif ml:find('digging the pump chamber') then M.stage, M.left = 'dig', num(ml, '(%d+) tiles left')
      elseif ml:find('waits') or ml:find('on hold') then M.stage = 'waits' end
      if M.stage then P.mist = M end
    end
    local c = sd('dfai-catacomb')
    local tombs, free = 0, 0
    for _, t in ipairs(df.global.world.buildings.other.ZONE_TOMB) do
      tombs = tombs + 1
      if t.assigned_unit_id == -1 then free = free + 1 end
    end
    local C = { tombs = tombs, free = free }
    local cl = type(c.last) == 'string' and c.last or ''
    local a, b = cl:match('digging the new catacomb wing: (%d+) of (%d+)')
    if a then C.stage, C.done, C.total = 'dig', tonumber(a), tonumber(b) end
    a = cl:match('furnishing the new catacomb wing: (%d+) of 18')
    if a then C.stage, C.done, C.total = 'furnish', tonumber(a), 18 end
    if cl:find('^new catacomb wing ready') then C.stage = 'ready' end
    if type(c.census) == 'table' then C.unburied, C.reachable = tonumber(c.census.unburied), tonumber(c.census.reachable) end
    P.catacomb = C
    out.works = P
  end)
  pcall(function()   -- the war office: squads armed (dfai-armory's rule), invaders, guard posts
    local okA, A = pcall(reqscript, 'dfai-armory')
    local M = { squads = 0, soldiers = 0, armed = 0, invaders = 0 }
    local ent = df.global.plotinfo.main.fortress_entity
    for _, id in ipairs(ent and ent.squads or {}) do
      local sq = df.squad.find(id)
      if sq then
        local okc, n, a = false, 0, 0
        if okA and A.squad_arms then okc, n, a = pcall(A.squad_arms, sq) end
        if okc and n > 0 then M.squads, M.soldiers, M.armed = M.squads + 1, M.soldiers + n, M.armed + a end
      end
    end
    -- captives don't count: the execution pit's pen keeps raiders with their
    -- invader flags, walled off underground (run 301: the war office read "28
    -- invaders on the map" with 27 of them at the pit bottom, alert 0). Same
    -- test as the room tour's captive(): an indoor tile outside the fort's
    -- walk group.
    local okS, S = pcall(reqscript, 'dfai-surface')
    local fg = okS and S.fort_group and S.fort_group() or 0
    for _, u in ipairs(df.global.world.units.active) do
      if dfhack.units.isInvader(u) and dfhack.units.isAlive(u) and not u.flags1.caged and not u.flags1.chained then
        local f = dfhack.maps.getTileFlags(u.pos)
        local g = dfhack.maps.getWalkableGroup(u.pos)
        local pen = f and not f.outside and fg ~= 0 and g ~= 0 and g ~= fg
        if pen then M.captives = (M.captives or 0) + 1 else M.invaders = M.invaders + 1 end
      end
    end
    local okg, g = pcall(reqscript, 'dfai-guard')
    if okg and type(g.state) == 'table' then
      M.posts = type(g.state.posts) == 'table' and #g.state.posts or 0
      M.hold_inside = g.state.box ~= nil
      M.muster = g.state.gate ~= nil
    end
    out.military = M
  end)
end
-- the holiday (party mode): live numbers for the Herald's article and timer
if out.ok then
  local okh, hol = pcall(reqscript, 'dfai-holiday')
  if okh and hol.report then
    local okr, r = pcall(hol.report)
    if okr then out.holiday = r end
  end
end
print(json.encode(out))
