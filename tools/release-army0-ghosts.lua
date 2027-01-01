-- Release the fort's ghost militia captains: alive fort-group members stuck
-- IN_ARMY in worldgen army 0 (df-ai bug, FIX_PLAN 190). For each: empty the
-- captain post (histfig2 keeps the name), empty squad place 0, drop the
-- POSITION link, turn the fort MEMBER link into FORMER_MEMBER, and take them
-- off the fort entity's histfig/nemesis lists. Nothing is freed (pool objects).
local dry = ({...})[1] ~= 'apply'
local pi = df.global.plotinfo
local ent = df.historical_entity.find(pi.group_id)
local active = {}
for _,u in ipairs(df.global.world.units.active) do active[u.id] = true end

local ghosts = {}
for _,hid in ipairs(ent.histfig_ids) do
  local hf = df.historical_figure.find(hid)
  local w = hf and hf.info and hf.info.whereabouts
  if hf and hf.died_year == -1 and w and w.army_id == 0
     and (w.state == df.whereabouts_type.army_died or w.state == df.whereabouts_type.army_survived)
     and not active[hf.unit_id] then
    local is_member = false
    for _,l in ipairs(hf.entity_links) do
      if l.entity_id == ent.id and l:getType() == df.histfig_entity_link_type.MEMBER then is_member = true end
    end
    if is_member then table.insert(ghosts, hf) end
  end
end
print((dry and 'DRY RUN: ' or '') .. #ghosts .. ' ghost(s) in army 0')

local function erase_value(vec, v)
  for i = #vec - 1, 0, -1 do if vec[i] == v then vec:erase(i) return true end end
  return false
end

for _,hf in ipairs(ghosts) do
  local name = dfhack.translation.translateName(hf.name, true)
  local notes = {}
  for _,a in ipairs(ent.positions.assignments) do
    if a.histfig == hf.id then
      table.insert(notes, 'post ' .. a.id .. ' squad ' .. a.squad_id)
      if not dry then
        a.histfig2 = hf.id
        a.histfig = -1
        a.assigned_army_controller_id = -1
      end
    end
  end
  for _,sid in ipairs(ent.squads) do
    local sq = df.squad.find(sid)
    if sq then
      for i,p in ipairs(sq.positions) do
        if p.occupant == hf.id then
          table.insert(notes, 'squad ' .. sid .. ' place ' .. i)
          if not dry then p.occupant = -1 end
        end
      end
    end
  end
  if not dry then
    for i = #hf.entity_links - 1, 0, -1 do
      local l = hf.entity_links[i]
      if l.entity_id == ent.id then
        local t = l:getType()
        if t == df.histfig_entity_link_type.POSITION then
          hf.entity_links:erase(i)
        elseif t == df.histfig_entity_link_type.MEMBER then
          local f = df.histfig_entity_link_former_memberst:new()
          f.entity_id = l.entity_id
          f.entity_vector_idx = l.entity_vector_idx
          f.link_strength = l.link_strength
          hf.entity_links[i] = f
        end
      end
    end
    erase_value(ent.histfig_ids, hf.id)
    local nem = dfhack.units.getNemesis and nil
    for _,n in ipairs(df.global.world.nemesis.all) do
      if n.figure == hf then erase_value(ent.nemesis_ids, n.id) break end
    end
  end
  print(hf.id, name, table.concat(notes, ', '))
end
print('fort histfigs', #ent.histfig_ids, 'nemesis', #ent.nemesis_ids, 'tasks.population', pi.tasks.population)
