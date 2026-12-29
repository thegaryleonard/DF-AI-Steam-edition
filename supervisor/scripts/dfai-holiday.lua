-- Holiday party mode (user: "holiday party mode (no jobs no masters)").
--
--   dfai-holiday start [days] [title...]   everyone downs tools for N game days (default 7)
--   dfai-holiday stop           back to work now
--   dfai-holiday                status
--
-- Every citizen's labors are saved and cleared (autolabor is paused so it
-- can't hand them back); with nothing to do, dwarves drink, eat, talk and
-- dance in the taverns. Squads are left alone, so the fort is still defended.
-- At the end every labor goes back exactly as it was and autolabor resumes.
-- The state lives in the save, so a reload mid-holiday still restores it.
--
-- Names and the fort calendar (user: "can i add custom titles to holidays?
-- or even better, have a calendar with fortwide holidays scheduled?"):
-- dfhack-config/dfai-holidays.json holds
--   {"calendar": [{"name": "Midwinter Revel", "month": "Opal", "day": 15, "days": 3}, ...],
--    "next_title": "..."}   (the desk's name for the next holiday it starts)
-- A calendar holiday starts on its day each year. If invaders are in the fort
-- that day it waits (up to a week) until they're gone.
--   dfai-holiday calendar     lists it
--@ module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-holiday'
local NOTIFY = (os.getenv('LOCALAPPDATA') or '') .. '/hermes/cache/dfai_notify.txt'

-- The fort this holiday belongs to. A new embark in the same DF session
-- (abandon/retire, then embark) can hand this script the LAST fort's saved
-- holiday: Chantedink's room tour sat in party mode on the old fort's
-- Harvest Fest. Every saved holiday is stamped with the fort's site id
-- (plotinfo.main.fortress_site, set at embark), and one from another fort,
-- or an unstamped one whose dwarves are none of ours, is dropped unread:
-- never restore another fort's labors onto this fort's units.
local function fort_site()
    local fs = df.global.plotinfo.main.fortress_site
    if fs then return fs.id end
    return dfhack.world.GetCurrentSiteId()
end
local function foreign(s)
    if not s.active then return false end
    if s.site ~= nil then return s.site ~= fort_site() end
    local mine, theirs = 0, 0
    for id in pairs(s.labors or {}) do
        local u = df.unit.find(tonumber(id))
        if u and dfhack.units.isCitizen(u) then mine = mine + 1 else theirs = theirs + 1 end
    end
    return theirs > 0 and mine == 0
end
local warned_site
local function load()
    local s = dfhack.persistent.getSiteData(KEY, {})
    local sid, fid = df.global.plotinfo.site_id, fort_site()
    if sid >= 0 and fid and sid ~= fid and warned_site ~= sid then
        warned_site = sid
        print(('[holiday] site data id %d is not this fort\'s site %d (stale plotinfo.site_id after an embark?)'):format(sid, fid))
    end
    if foreign(s) then
        print(('[holiday] dropping a saved holiday (%s) from another fort (site %s, this fort %s)'):format(tostring(s.title), tostring(s.site), tostring(fid)))
        local clean = {site = fid}
        dfhack.persistent.saveSiteData(KEY, clean)
        return clean
    end
    return s
end
local MONTHS = {'Granite', 'Slate', 'Felsite', 'Hematite', 'Malachite', 'Galena', 'Limestone', 'Sandstone', 'Timber', 'Moonstone', 'Opal', 'Obsidian'}
local CAL_FILE = dfhack.getDFPath() .. '/dfhack-config/dfai-holidays.json'
local DEFAULT_CAL = {calendar = {
    {name = 'The Feast of the First Pick', month = 'Granite', day = 1, days = 3},
    {name = 'Harvest Home', month = 'Sandstone', day = 14, days = 5},
    {name = 'The Midwinter Revel', month = 'Opal', day = 15, days = 3},
}}
local function read_cal()
    local f = io.open(CAL_FILE, 'r')
    if not f then
        local w = io.open(CAL_FILE, 'w')
        if w then w:write(require('json').encode(DEFAULT_CAL)) w:close() end
        return DEFAULT_CAL
    end
    local t = f:read('*a') f:close()
    local ok, c = pcall(require('json').decode, t)
    return ok and type(c) == 'table' and c or {calendar = {}}
end
local function write_cal(c)
    local w = io.open(CAL_FILE, 'w')
    if w then w:write(require('json').encode(c)) w:close() end
end
local function month_of(m)
    if type(m) == 'number' then return m end
    for i, n in ipairs(MONTHS) do if n:lower() == tostring(m):lower() then return i - 1 end end
end
local function ordinal(n) local x = ({'st', 'nd', 'rd'})[n % 10] if not x or (n % 100 >= 11 and n % 100 <= 13) then x = 'th' end return n .. x end
-- the calendar's next dates from today, soonest first
function upcoming(n)
    local yt = df.global.cur_year_tick
    local out = {}
    for _, h in ipairs(read_cal().calendar or {}) do
        local m = month_of(h.month)
        if m and h.day then
            local at = m * 33600 + (h.day - 1) * 1200
            local wait = at - (yt - yt % 1200)
            if wait < 0 then wait = wait + 403200 end
            out[#out + 1] = {name = h.name, days = h.days, date = ('%s %s'):format(ordinal(h.day), MONTHS[m + 1]), in_days = wait // 1200}
        end
    end
    table.sort(out, function(a, b) return a.in_days < b.in_days end)
    while n and #out > n do table.remove(out) end
    return out
end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function now_abs() return df.global.cur_year * 403200 + df.global.cur_year_tick end
local function notify(msg)
    local f = io.open(NOTIFY, 'a')
    if f then f:write(msg .. '\n') f:close() end
end
local function announce(msg)
    dfhack.gui.showAnnouncement(msg, COLOR_LIGHTMAGENTA, true)
    print('[holiday] ' .. msg)
end

-- the party in numbers, for the Herald (user: "definitely need a broadsheet
-- holiday article and timer")
local function stock(list)
    local n = 0
    for _, i in ipairs(list) do if not i.flags.rotten and not i.flags.garbage_collect then n = n + i.stack_size end end
    return n
end
local function drinks() return stock(df.global.world.items.other.DRINK) end
local function meals() return stock(df.global.world.items.other.FOOD) end
local PERF = {
    MUSIC_RECITAL = 'a music recital', STORYTELLING_EVENT = 'a story', POETRY_RECITAL = 'a poetry reading',
    DANCE_PERFORMANCE = 'a dance', DANCE = 'a dance', CHANT = 'a chant', SONG = 'a song', MUSIC = 'music',
}
local function hf_name(id)
    local hf = id and df.historical_figure.find(id)
    return hf and dfhack.df2utf(dfhack.translation.translateName(hf.name, false)) or nil
end
-- how many take part (each event type keeps its participants differently)
local function crowd(e)
    local ok, n = pcall(function() return #e.participants.units end)
    if ok and n then return n end
    ok, n = pcall(function() return #e.participants end)
    return ok and n or 0
end
-- who is doing what right now
local function party_now()
    local t = {talking = 0, performing = {}, playing = 0, praying = 0, serving = 0, dancing = 0}
    for _, a in ipairs(df.global.world.activities.all) do
        for _, e in ipairs(a.events) do
            local ty = e:getType()
            if ty == df.activity_event_type.Conversation or ty == df.activity_event_type.Socialize then t.talking = t.talking + crowd(e)
            elseif ty == df.activity_event_type.Play or ty == df.activity_event_type.PlayWithToy or ty == df.activity_event_type.MakeBelieve then t.playing = t.playing + crowd(e)
            elseif ty == df.activity_event_type.Prayer or ty == df.activity_event_type.Worship then t.praying = t.praying + crowd(e)
            elseif ty == df.activity_event_type.FillServiceOrder then t.serving = t.serving + 1
            elseif df.activity_event_performancest:is_instance(e) then
                local kind = df.performance_event_type[e.type] or 'PERFORMANCE'
                if kind:find('DANCE') then t.dancing = t.dancing + crowd(e) end
                t.performing[#t.performing + 1] = {id = e.event_id, kind = PERF[kind] or kind:lower():gsub('_event', ''):gsub('_', ' '),
                    by = hf_name(e.participants.histfigs[0]), crowd = crowd(e)}
            end
        end
    end
    return t
end

local function autolabor_on()
    local out = dfhack.run_command_silent('enable') or ''
    return out:match('autolabor:%s*on') ~= nil
end

local function begin(days, title)
    local s = load()
    if s.active then return 'already on holiday' end
    s.active, s.until_tick, s.days = true, now_abs() + days * 1200, days
    s.site = fort_site()
    if not title then
        -- the desk's name for this one, used once
        local c = read_cal()
        if c.next_title and c.next_title ~= '' then title = c.next_title c.next_title = nil write_cal(c) end
    end
    s.title = title
    s.autolabor = autolabor_on()
    if s.autolabor then dfhack.run_command_silent('disable', 'autolabor') end
    s.labors = {}
    local n = 0
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local on = {}
        for i, v in ipairs(u.status.labors) do
            if v then on[#on + 1] = i u.status.labors[i] = false end
        end
        s.labors[tostring(u.id)] = on
        n = n + 1
    end
    s.people = n
    s.party = {drinks0 = drinks(), meals0 = meals(), shows = {}, nshows = 0, peak = 0, started = now_abs()}
    save(s)
    local named = title and (dfhack.utf2df(title) .. '! ') or 'HOLIDAY! '
    announce(('%sThe overseer has declared %d day%s of rest. No jobs, no masters: to the taverns!'):format(named, days, days == 1 and '' or 's'))
    notify(('**%s** The overseer declared %d day%s off: all %d dwarves have downed tools and gone partying. (Squads stay on guard.)'):format(title or 'Holiday!', days, days == 1 and '' or 's', n))
    return ('holiday for %d days: %d dwarves off work'):format(days, n)
end

local function finish(why)
    local s = load()
    if not s.active then return 'not on holiday' end
    local back = 0
    for id, on in pairs(s.labors or {}) do
        local u = df.unit.find(tonumber(id))
        if u and not dfhack.units.isDead(u) then
            for _, i in ipairs(on) do u.status.labors[i] = true end
            back = back + 1
        end
    end
    if s.autolabor then dfhack.run_command_silent('enable', 'autolabor') end
    local P = s.party or {}
    s.active, s.labors, s.crew, s.mood_line, s.slab_line, s.care_line = false, nil, nil, nil, nil, nil
    s.last = {ended = now_abs(), people = back, why = why, days = s.days, started = P.started, title = s.title,
        drunk = P.drinks0 and math.max(0, P.drinks0 - drinks()) or nil, eaten = P.meals0 and math.max(0, P.meals0 - meals()) or nil,
        nshows = P.nshows, shows = P.shows, peak = P.peak}
    save(s)
    announce((s.last.title and (dfhack.utf2df(s.last.title) .. ' is over.') or 'The holiday is over.') .. ' Back to work!')
    notify(('**%s is over** (%s). %d dwarves are back at work.'):format(s.last.title or 'The holiday', why, back))
    return ('holiday over: %d dwarves back at work'):format(back)
end

-- the one job worth working on a holiday (user: "the only holiday job thats
-- worth working on a holiday is a strange mood missing item"): while a moody
-- dwarf still lacks an item, the dwarves who normally make that kind of item
-- (up to 3 per labor, from the labors they had before the holiday) get just
-- those labors back, so df-ai's mood orders (weave the cloth, tan the hide,
-- dig the gem...) get done. Once the mood has everything they go back to the party.
local NEED_LABORS = {
    SKIN_TANNED = {'BUTCHER', 'TANNER'}, CLOTH = {'WEAVER', 'PROCESS_PLANT', 'SPINNER'}, THREAD = {'PROCESS_PLANT', 'SPINNER'},
    ROUGH = {'MINE'}, SMALLGEM = {'CUT_GEM', 'MINE'}, BAR = {'SMELT', 'BURN_WOOD'}, WOOD = {'CUTWOOD'}, BOULDER = {'MINE'},
    BLOCKS = {'MASON'}, GLASS = {'GLASSMAKER'}, BONES = {'BUTCHER'}, SHELL = {'BUTCHER', 'FISH'}, CORPSEPIECE = {'BUTCHER'},
}
local PER_LABOR = 3
-- does the fort have one the moody dwarf can still take? (then it just has to
-- fetch it: nobody needs to make one)
local function on_hand(ji)
    local other = df.items_other_id[df.item_type[ji.item_type] or '']
    if not other then return true end   -- (bones and such: df-ai frees those itself)
    for _, it in ipairs(df.global.world.items.other[other]) do
        local f = it.flags
        -- the job item's own material type first (run 470): isSuitableMaterial
        -- passes raw glass (mat 4/5) for a "rough gem" ROUGH of mat_type 0, so
        -- 6 glass lumps read as "on hand" and no miner left the party to dig
        -- the gem vein df-ai had marked for a mood
        if not (f.in_job or f.forbid or f.dump or f.garbage_collect or f.trader or f.construction or f.in_building or f.owned)
            and (ji.mat_type == -1 or it:getMaterial() == ji.mat_type)
            and (ji.mat_type == -1 or ji.mat_index == -1 or it:getMaterialIndex() == ji.mat_index)
            and dfhack.job.isSuitableItem(ji, it:getType(), it:getSubtype())
            and dfhack.job.isSuitableMaterial(ji, it:getMaterial(), it:getMaterialIndex(), it:getType())
            and (ji.min_dimension <= 0 or not it.dimension or it.dimension >= ji.min_dimension) then
            local h = dfhack.items.getHolderUnit(it)
            if not h or h == nil then return true end
        end
    end
    return false
end
local function mood_needs()
    -- {labor index = true}, and a line for the Herald
    local want, who, items = {}, nil, {}
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local j = u.job.current_job
        if j and (df.job_type[j.job_type] or ''):find('^StrangeMood') then
            local got = {}
            for _, r in ipairs(j.items) do got[r.job_item_idx] = (got[r.job_item_idx] or 0) + 1 end
            for i, ji in ipairs(j.job_items.elements) do
                if (got[i] or 0) < 1 and not on_hand(ji) then
                    local key = df.item_type[ji.item_type] or 'NONE'
                    if key == 'NONE' and (ji.flags2.body_part or ji.flags2.bone) then key = 'BONES' end
                    for _, l in ipairs(NEED_LABORS[key] or {}) do if df.unit_labor[l] then want[df.unit_labor[l]] = true end end
                    items[#items + 1] = ({SKIN_TANNED = 'leather', ROUGH = 'a rough gem', SMALLGEM = 'a cut gem', BAR = 'metal bars', BONES = 'bones', BOULDER = 'a boulder', CORPSEPIECE = 'bones', THREAD = 'thread', CLOTH = 'cloth', WOOD = 'wood', BLOCKS = 'stone blocks', GLASS = 'glass', SHELL = 'shell'})[key] or key:lower():gsub('_', ' ')
                    who = who or u
                end
            end
        end
    end
    return want, who, items
end
-- ...and the memorial slabs (owner, Q&A: "making slabs and engraving them
-- should be kept up as much as strange mood stuff to keep ghosts away"):
-- while a slab job waits for a worker, the dwarves who cut slabs (MASON, or
-- CARPENTER for wooden ones), engrave them (ENGRAVER) and set them
-- (HAUL_FURNITURE: a Slab building is furniture) keep that labor. Labors as
-- DFHack autolabor maps the jobs (joblabormapper.cpp). Jobs held (suspended)
-- by dfai-ghost-watch until a blank slab exists don't count. Not digging:
-- the owner said digging waits for the holiday to end.
-- the skill a labor trains (MASON -> MASONRY), for ranking crew candidates
local LABOR_SKILL
function labor_skill(labor)
    if not LABOR_SKILL then
        LABOR_SKILL = {}
        for sk = df.job_skill._first_item, df.job_skill._last_item do
            local a = df.job_skill.attrs[sk]
            if a and a.labor and a.labor >= 0 and LABOR_SKILL[a.labor] == nil then LABOR_SKILL[a.labor] = sk end
        end
    end
    return LABOR_SKILL[labor]
end
-- A soldier whose squad is on duty this month never takes a job (run 195:
-- 31 of 34 idle soldiers had a whole-squad TRAIN order this month), so a
-- crew seat given to one is wasted. On duty = the squad holds a direct
-- order (kill list, move), or this month's routine has an order that needs
-- every filled position (min_count) or names this soldier's position.
function on_duty(u)
    if u.military.squad_id == -1 then return false end
    local sq = df.squad.find(u.military.squad_id)
    if not sq then return false end
    local ok, busy = pcall(function()
        if #sq.orders > 0 then return true end
        local e = sq.schedule.routine[sq.cur_routine_idx].month[df.global.cur_year_tick // 33600]
        local filled = 0
        for _, p in ipairs(sq.positions) do if p.occupant ~= -1 then filled = filled + 1 end end
        local pos = u.military.squad_position
        for _, o in ipairs(e.orders) do
            if o.min_count >= filled then return true end
            if pos >= 0 and pos < #o.positions and o.positions[pos] then return true end
        end
        return false
    end)
    return ok and busy or false
end
-- A crew member counts as working when his job is real work: not self-care,
-- rest or soldier chores (job classes LifeSupport/Leisure/TidyUp:
-- drinking, eating, sleeping, PickupEquipment, FillWaterskin*), unless the
-- job carries a labor of its own (GiveWater/GiveFood are the care crew's).
local SELF_CARE = {LifeSupport = true, Leisure = true, TidyUp = true}
function crew_working(u)
    local j = u.job.current_job
    if not j then return false end
    local a = df.job_type.attrs[j.job_type]
    if a.labor and a.labor >= 0 then return true end
    return not SELF_CARE[df.job_type_class[a.type] or '']
end
function slab_needs()
    local want, n = {}, 0
    local function add(l) if df.unit_labor[l] then want[df.unit_labor[l]] = true end end
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and not j.flags.suspend and not dfhack.job.getWorker(j) then
            if j.job_type == df.job_type.EngraveSlab then add('ENGRAVER') n = n + 1
            elseif j.job_type == df.job_type.ConstructSlab then
                local m = j.mat_type ~= -1 and dfhack.matinfo.decode(j.mat_type, j.mat_index)
                add(m and m.mode == 'plant' and 'CARPENTER' or 'MASON') n = n + 1
            elseif j.job_type == df.job_type.ConstructBuilding then
                local b = dfhack.job.getHolder(j)
                if b and b:getType() == df.building_type.Slab then add('HAUL_FURNITURE') n = n + 1 end
            end
        end
        l = l.next
    end
    return want, n
end
-- ...and the wounded (run 121: a 28-day Spring Break parked every labor
-- while 14 wounded lay in bed: 15 GiveWater and 7 DiagnosePatient jobs sat
-- unworked and 16 citizens went thirsty or hungry). While anyone is a patient,
-- the dwarves who had the care labors before the holiday keep them: giving
-- water and food (FEED_WATER_CIVILIANS), carrying the wounded to bed
-- (RECOVER_WOUNDED), and the doctors' labors, best-skilled first. Patients
-- themselves never count as crew.
local CARE_LABORS = {
    FEED_WATER_CIVILIANS = false, RECOVER_WOUNDED = false,
    DIAGNOSE = 'DIAGNOSE', SURGERY = 'SURGERY', BONE_SETTING = 'SET_BONE',
    SUTURING = 'SUTURE', DRESSING_WOUNDS = 'DRESS_WOUNDS',
}
function care_needs()
    local want, n, pat = {}, 0, {}
    local okr, hw = pcall(reqscript, 'dfai-hospital-water')
    if not okr or not hw.is_patient then return want, 0, pat end
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local ok, p = pcall(hw.is_patient, u)
        if ok and p then n = n + 1 pat[tostring(u.id)] = true end
    end
    if n > 0 then
        for l, sk in pairs(CARE_LABORS) do
            if df.unit_labor[l] then
                -- one carer per two patients for water, food and carrying; doctors 3
                want[df.unit_labor[l]] = {skill = sk and df.job_skill[sk] or nil,
                    n = sk and PER_LABOR or math.min(10, math.max(PER_LABOR, (n + 1) // 2))}
            end
        end
    end
    return want, n, pat
end
local function add_care_crew(s, crew)
    local cwant, npat, pat = care_needs()
    local ncare = {}
    for labor, w in pairs(cwant) do
        local cands = {}
        for id, on in pairs(s.labors or {}) do
            local u = not pat[id] and df.unit.find(tonumber(id))
            if u and not dfhack.units.isDead(u) and u.mood == -1 and not on_duty(u) then
                for _, i in ipairs(on) do
                    if i == labor then
                        cands[#cands + 1] = {id = id, sk = w.skill and dfhack.units.getEffectiveSkill(u, w.skill) or 0}
                        break
                    end
                end
            end
        end
        table.sort(cands, function(a, b) if a.sk ~= b.sk then return a.sk > b.sk end return a.id < b.id end)
        for k = 1, math.min(w.n, #cands) do
            local id = cands[k].id
            crew[id] = crew[id] or {}
            table.insert(crew[id], labor)
            ncare[id] = true
        end
    end
    local nc = 0
    for _ in pairs(ncare) do nc = nc + 1 end
    local had = s.care_line ~= nil
    if npat > 0 and nc > 0 then
        s.care_line = {patients = npat, crew = nc}
        if not had then
            announce(('%d wounded dwarf%s in bed: %d dwarves leave the party to tend them.'):format(npat, npat == 1 and '' or 's', nc))
        end
    else
        s.care_line = nil
        if had then announce('The wounded are cared for. The nurses go back to the party.') end
    end
end

function update_mood_crew(s)
    local want, who, items = mood_needs()
    local okw, swant, nslab = pcall(slab_needs)
    if not okw then swant, nslab = {}, 0 end
    local want_mood = {}
    for labor in pairs(want) do want_mood[labor] = true end
    for labor in pairs(swant) do want[labor] = true end
    -- Who gets a seat (run 194): the crew used to be the first PER_LABOR
    -- saved holders in table order. In a fort where everyone held MASON that
    -- was three soldiers with no masonry skill, two of them stuck in party
    -- conversations, so 15 slab and coffin jobs sat with no worker. Now the
    -- best-skilled come first (civilians on ties); a crew member idle for a
    -- game day while the jobs wait is benched for two days and the next one
    -- sits in.
    -- Run 195: soldiers whose squad is on duty this month (training, a
    -- station order for the whole squad, a kill list) never get a seat: they
    -- don't take jobs, and in both 255-256 holidays the crew cut nothing.
    -- Run 196: "idle" means not WORKING, not "no job". A soldier off duty in
    -- his uniform month held a slab seat all Harvest Fest 256 on soldier
    -- chores (PickupEquipment, FillWaterskinItem); any job reset his idle
    -- clock, so he was never benched and the seat cut nothing.
    local now = now_abs()
    s.crew_idle, s.bench = s.crew_idle or {}, s.bench or {}
    for id, since in pairs(s.crew_idle) do
        local u = df.unit.find(tonumber(id))
        if u and crew_working(u) then s.crew_idle[id] = nil
        elseif now - since >= 1200 then s.bench[id] = now + 2400 s.crew_idle[id] = nil end
    end
    for id, till in pairs(s.bench) do if now >= till then s.bench[id] = nil end end
    local crew = {}
    for labor in pairs(want) do
        local sk = labor_skill(labor)
        local cands = {}
        for id, on in pairs(s.labors or {}) do
            local u = df.unit.find(tonumber(id))
            if u and not dfhack.units.isDead(u) and u.mood == -1 and not s.bench[id] and not on_duty(u) then
                for _, i in ipairs(on) do
                    if i == labor then
                        cands[#cands + 1] = {id = id,
                            soldier = u.military.squad_id ~= -1 and 1 or 0,
                            sk = sk and dfhack.units.getEffectiveSkill(u, sk) or 0}
                        break
                    end
                end
            end
        end
        table.sort(cands, function(a, b)
            if a.sk ~= b.sk then return a.sk > b.sk end
            if a.soldier ~= b.soldier then return a.soldier < b.soldier end
            return a.id < b.id
        end)
        for k = 1, math.min(PER_LABOR, #cands) do
            local id = cands[k].id
            crew[id] = crew[id] or {}
            table.insert(crew[id], labor)
        end
    end
    for id in pairs(crew) do
        local u = df.unit.find(tonumber(id))
        if u and not crew_working(u) then s.crew_idle[id] = s.crew_idle[id] or now end
    end
    for id in pairs(s.crew_idle) do if not crew[id] then s.crew_idle[id] = nil end end
    local had = s.mood_line ~= nil
    local had_slab = s.slab_line ~= nil
    local nsc = 0
    for _, ls in pairs(crew) do
        for _, l in ipairs(ls) do if swant[l] then nsc = nsc + 1 break end end
    end
    if nslab > 0 and nsc > 0 then
        s.slab_line = {jobs = nslab, crew = nsc}
        if not had_slab then
            announce(('%d memorial slab job%s for the dead: %d dwarves leave the party to cut, engrave and set them.'):format(nslab, nslab == 1 and '' or 's', nsc))
        end
    else
        s.slab_line = nil
        if had_slab then announce('The memorial slabs are done. The slab crew goes back to the party.') end
    end
    local function list(t) return #t > 1 and table.concat(t, ', ', 1, #t - 1) .. ' and ' .. t[#t] or (t[1] or '') end
    s.crew = crew
    local nc = 0
    for _, ls in pairs(crew) do
        for _, l in ipairs(ls) do if not swant[l] or want_mood[l] then nc = nc + 1 break end end
    end
    if who and nc > 0 then
        s.mood_line = {who = (dfhack.df2utf(dfhack.units.getReadableName(who)):gsub(',.*$', '')), needs = list(items), crew = nc}
        if not had then
            announce(('%s is in a strange mood and still needs %s: %d dwarves put down their mugs to help.'):format(
                (dfhack.units.getReadableName(who):gsub(',.*$', '')), list(items), nc))
        end
    else
        if s.mood_line then announce('The moody dwarf has everything. The helpers go back to the party.') end
        s.mood_line = nil
    end
    local okc, err = pcall(add_care_crew, s, crew)
    if not okc then s.care_err = tostring(err) end
    s.crew = crew
    return crew
end

-- the fort calendar: a holiday starts on its day (once a year); invaders in
-- the fort put it off until they're gone, for up to a week
local function invaders()
    for _, u in ipairs(df.global.world.units.active) do
        if (u.flags1.active_invader or u.flags2.visitor_uninvited) and not dfhack.units.isDead(u) and dfhack.units.isActive(u)
            and not dfhack.maps.getTileFlags(u.pos).hidden then return true end -- (sealed-off beasts don't count)
    end
end
local MIN_CAL_POP = 20
-- Drink before a party (run 316): a holiday parks the brewers and the
-- farmers, and partygoers drink more. Sculpturebells (riverless, no water
-- at all) went into Harvest Fest 109 with 215 drinks for 89 dwarves, came
-- out with 109, had no plants left to brew, and four healthy dwarves died
-- of thirst early in 110. A calendar holiday waits (its 7-day window) until
-- the barrels hold DRINK_START per citizen, and any holiday ends early once
-- they fall under DRINK_END per citizen.
DRINK_START, DRINK_END = 3, 1
function drink_short(per)
    local pop = #dfhack.units.getCitizens(true)
    local d = drinks()
    return d < per * pop, d, pop
end
local function calendar_check(s)
    local yt = df.global.cur_year_tick
    local month, day = yt // 33600, (yt % 33600) // 1200 + 1
    s.cal_done = s.cal_done or {}
    for _, h in ipairs(read_cal().calendar or {}) do
        local m = month_of(h.month)
        local key = ('%d:%s'):format(df.global.cur_year, tostring(h.name))
        if m == month and h.day and day >= h.day and day <= h.day + 6 and not s.cal_done[key] then
            -- a young fort skips the calendar (run 305: a fresh 7-dwarf embark
            -- got the 28-day Spring Break in its first summer, every labor
            -- parked before a farm or still stood). The desk's start still works.
            local pop = #dfhack.units.getCitizens(true)
            if pop < MIN_CAL_POP then
                s.cal_done[key] = true
                save(s)
                announce(('%s is skipped this year: only %d dwarves, the fort needs at least %d before it can down tools.'):format(dfhack.utf2df(h.name or 'The holiday'), pop, MIN_CAL_POP))
                return
            end
            local short, d = drink_short(DRINK_START)
            if short then
                if s.cal_wait ~= key .. ':drink' then
                    s.cal_wait = key .. ':drink'
                    save(s)
                    announce(('%s is put off: only %d drinks in the barrels for %d dwarves.'):format(dfhack.utf2df(h.name or 'The holiday'), d, pop))
                end
            elseif invaders() then
                if s.cal_wait ~= key then
                    s.cal_wait = key
                    save(s)
                    announce(('%s is put off: there are invaders in the fort.'):format(dfhack.utf2df(h.name or 'The holiday')))
                end
            else
                s.cal_done[key], s.cal_wait = true, nil
                save(s)
                begin(math.max(1, math.min(28, tonumber(h.days) or 3)), h.name)
            end
            return
        end
    end
end

local function tick()
    local s = load()
    if not s.active then
        if (s.cal_at or 0) ~= df.global.cur_year_tick // 1200 then   -- once a game day... or a bit more
            s.cal_at = df.global.cur_year_tick // 1200
            calendar_check(s)
        end
        return
    end
    -- the mood crew, checked once a game hour
    local crew = s.crew or {}
    if (s.crew_at or -1) ~= now_abs() // 50 then
        s.crew_at = now_abs() // 50
        local ok, c = pcall(update_mood_crew, s)
        crew = ok and c or {}
        save(s)
        local okd, short = pcall(drink_short, DRINK_END)
        if okd and short then
            finish('the barrels are running dry')
            return
        end
    end
    -- citizens who arrived during the holiday join the party too
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        if not s.labors[tostring(u.id)] then
            local on = {}
            for i, v in ipairs(u.status.labors) do
                if v then on[#on + 1] = i u.status.labors[i] = false end
            end
            s.labors[tostring(u.id)] = on
            save(s)
        else
            -- something handed a labor back (autolabor, a noble): take it off again,
            -- except the mood crew's
            local keep = {}
            for _, l in ipairs(crew[tostring(u.id)] or {}) do keep[l] = true end
            for i, v in ipairs(u.status.labors) do
                if v and not keep[i] then u.status.labors[i] = false
                elseif keep[i] and not v then u.status.labors[i] = true end
            end
        end
    end
    -- the tally: every performance once, and the biggest crowd
    local P = s.party
    if not P then P = {drinks0 = drinks(), meals0 = meals(), shows = {}, nshows = 0, peak = 0, started = s.until_tick - s.days * 1200, late = true} s.party = P save(s) end
    local okp, now = pcall(party_now)
    if not okp then now = {performing = {}, talking = 0, playing = 0, dancing = 0} end
    local changed = false
    P.seen = P.seen or {}
    for _, sh in ipairs(now.performing) do
        if not P.seen[tostring(sh.id)] then
            P.seen[tostring(sh.id)] = true
            P.nshows = (P.nshows or 0) + 1
            if #P.shows < 12 then P.shows[#P.shows + 1] = {kind = sh.kind, by = sh.by, crowd = sh.crowd} end
            changed = true
        end
    end
    local busy = now.talking + now.playing + now.dancing
    for _, sh in ipairs(now.performing) do busy = busy + sh.crowd end
    if busy > (P.peak or 0) then P.peak, changed = busy, true end
    if changed then save(s) end
    if now_abs() >= s.until_tick then finish(('%d days are up'):format(s.days)) end
end

-- for the Herald: the holiday now (or the last one), in numbers
function report()
    local s = load()
    local r = {active = s.active and true or false, now = now_abs()}
    if s.active then
        local P = s.party or {}
        local now = party_now()
        r.days, r.until_tick, r.people, r.title = s.days, s.until_tick, s.people, s.title
        r.started = s.until_tick - s.days * 1200
        r.left_ticks = math.max(0, s.until_tick - now_abs())
        r.drunk = P.drinks0 and math.max(0, P.drinks0 - drinks()) or 0
        r.eaten = P.meals0 and math.max(0, P.meals0 - meals()) or 0
        r.counted_from = P.late and 'late' or 'start'
        r.nshows, r.shows, r.peak = P.nshows or 0, P.shows or {}, P.peak or 0
        r.talking, r.playing, r.praying, r.dancing, r.serving = now.talking, now.playing, now.praying, now.dancing, now.serving
        r.performing = now.performing
        local sq = 0
        for _, u in ipairs(dfhack.units.getCitizens(true)) do if u.military.squad_id ~= -1 then sq = sq + 1 end end
        r.on_guard = sq
        r.mood = s.mood_line
        r.slabs = s.slab_line
        r.care = s.care_line
    elseif s.last then
        r.last = s.last
    end
    r.upcoming = upcoming(3)
    r.waiting = s.cal_wait
    return r
end

function status()
    local s = load()
    local nx = upcoming(1)[1]
    local next_line = nx and ('; next on the calendar: %s, the %s (in %d days)'):format(nx.name, nx.date, nx.in_days) or '; nothing on the calendar'
    if s.active then
        local care = s.care_line and ('; %d tending %d wounded'):format(s.care_line.crew or 0, s.care_line.patients or 0) or ''
        return ('on holiday%s: %d dwarves partying, %.1f days left%s'):format(s.title and (' (' .. s.title .. ')') or '', s.people or 0, math.max(0, (s.until_tick - now_abs()) / 1200), care)
    end
    local okd, short, d, pop = pcall(drink_short, DRINK_START)
    local drink_line = okd and ('; drinks %d for %d dwarves (a holiday needs %d)%s'):format(d, pop, DRINK_START * pop, short and ', the next one waits' or '') or ''
    return 'at work' .. (s.last and (' (last holiday: %d dwarves came back)'):format(s.last.people or 0) or '') .. next_line .. drink_line
end

-- for other scripts (room tour, spectate keeper): a holiday on THIS fort?
function is_active() return load().active and true or false end

if dfhack_flags and dfhack_flags.module then return end

local args = {...}
local cmd = args[1] or 'status'
if cmd == 'start' then
    local days = math.max(1, math.min(28, tonumber(args[2]) or 7))
    local title = #args >= 3 and table.concat(args, ' ', 3) or nil
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', tick)
    dfhack.timeout(1, 'ticks', function() _G.dfai_holiday_last = begin(days, title) end)
    print(('holiday: %d days, starting on the next tick'):format(days))
elseif cmd == 'stop' then
    dfhack.timeout(1, 'ticks', function() _G.dfai_holiday_last = finish('the overseer called it off') end)
    print('holiday: ending on the next tick')
elseif cmd == 'calendar' then
    for _, h in ipairs(upcoming()) do print(('%-32s the %-16s %d days   (in %d days)'):format(h.name, h.date, h.days or 0, h.in_days)) end
elseif cmd == 'resume' then
    -- onMapLoad: keep watching a holiday that was running when the game saved
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', tick)
    print('holiday watch: ' .. status())
else
    print('holiday: ' .. status())
end
