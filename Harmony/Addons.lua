local H=Harmony
local function player() return UnitName and UnitName("player") or H.character:match("^[^-]+") end
local function clean(s) return (s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")) end
function H.Protection()
 HarmonyDB.protection=HarmonyDB.protection or {}
 if not HarmonyDB.protection[H.profile] then HarmonyDB.protection[H.profile]={Polestar=true,OutplayedCombat=true} end
 return HarmonyDB.protection[H.profile]
end
function H.AddonInventory()
 local list={};local a=C_AddOns
 if not a or not a.GetNumAddOns then return list end
 local function meta(name,key) return a.GetAddOnMetadata and a.GetAddOnMetadata(name,key) end
 for i=1,a.GetNumAddOns() do
  local name,title,notes,loadable,reason=a.GetAddOnInfo(i)
  local deps=a.GetAddOnDependencies and {a.GetAddOnDependencies(name)} or {}
  local state=a.GetAddOnEnableState and a.GetAddOnEnableState(name,player())
  list[#list+1]={name=name,title=clean(title or name),notes=notes,reason=reason,loadable=loadable,
   dependencies=deps,partOf=meta(name,"X-Part-Of"),enabled=type(state)=="number" and state>0 or false,
   knownState=type(state)=="number",loaded=a.IsAddOnLoaded(name)==true,
   lod=a.IsAddOnLoadOnDemand and a.IsAddOnLoadOnDemand(name)==true or meta(name,"LoadOnDemand")=="1",
   supported=name=="OneForAll" or name=="Polestar",system=name:match("^Blizzard_")~=nil}
 end
 return list
end
function H.Families()
 local list=H.AddonInventory();local index={};for _,r in ipairs(list) do index[r.name]=r end
 local function requires(name,parent,seen)
  if name==parent then return true end
  seen=seen or {};if seen[name] then return false end;seen[name]=true
  for _,dep in ipairs(index[name] and index[name].dependencies or {}) do if requires(dep,parent,seen) then return true end end
  return false
 end
 local function root(r)
  -- Explicit family declaration, or prefix PLUS a verified required dependency.
  if r.partOf and index[r.partOf] and r.partOf~=r.name then return r.partOf end
  local candidates={}
  for name in pairs(index) do
   if r.name:sub(1,#name+1)==name.."_" and requires(r.name,name) then candidates[#candidates+1]=name end
  end
  table.sort(candidates,function(a,b) return #a<#b end)
  return candidates[1] or r.name
 end
 local function resolve(r,seen)
  seen=seen or {};if seen[r.name] then return r.name end;seen[r.name]=true
  local parent=root(r);return parent~=r.name and resolve(index[parent],seen) or parent
 end
 local families={};local order={}
 for _,r in ipairs(list) do
  if not r.system then
   local id=resolve(r);r.family=id
   if not families[id] then
    local main=index[id];local title=main.title
    if id=="OutplayedCombat" then title="Outplayed" end
    families[id]={id=id,title=title,members={},main=main};order[#order+1]=families[id]
   end
   table.insert(families[id].members,r)
  end
 end
 for _,f in ipairs(order) do table.sort(f.members,function(a,b) if a.name==b.name then return false elseif a.name==f.id then return true elseif b.name==f.id then return false else return a.name<b.name end end) end
 table.sort(order,function(a,b) return a.title:lower()<b.title:lower() end)
 return order,index
end
function H.IsProtected(addon)
 local protections=H.Protection()
 if protections[addon] then return true end
 for _,f in ipairs(H.Families()) do for _,m in ipairs(f.members) do if m.name==addon then return protections[f.id]==true end end end
 return false
end
function H.SetProtected(family,value)
 H.Protection()[family]=value==true
 H.review=nil
end
function H.StageFamily(family,enabled)
 if InCombatLockdown() then error("Leave combat before changing addon loading.") end
 local families,index=H.Families();local selected
 for _,f in ipairs(families) do if f.id==family then selected=f end end
 if not selected then error("Addon family no longer installed.") end
 local draft=H.Copy(H.addonDraft or {})
 if enabled and selected.main.enabled then
  -- Unchecking/rechecking an enabled family cancels the pending disable;
  -- it must not turn on previously disabled language/class modules.
  for _,m in ipairs(selected.members) do draft[m.name]=nil end
  H.addonDraft=draft;return
 end
 HarmonyCharDB.disabledFamilies=HarmonyCharDB.disabledFamilies or {}
 local saved=HarmonyCharDB.disabledFamilies[family]
 if not enabled then
  for _,m in ipairs(selected.members) do draft[m.name]=false end
 else
  for _,m in ipairs(selected.members) do
   local wanted
   if m.name==family then wanted=true
   elseif saved then wanted=saved[m.name]==true
   elseif C_AddOns.IsAddOnDefaultEnabled then wanted=C_AddOns.IsAddOnDefaultEnabled(m.name)==true
   else wanted=m.enabled end
   draft[m.name]=wanted
  end
  local visiting={}
  local function ensure(name)
   local r=index[name];if not r then error("Required addon is missing: "..name) end
   if visiting[name] then error("Circular addon dependency: "..name) end
   visiting[name]=true;draft[name]=true
   for _,dep in ipairs(r.dependencies) do ensure(dep) end
   visiting[name]=nil
  end
  for _,m in ipairs(selected.members) do if draft[m.name] then ensure(m.name) end end
 end
 for name,value in pairs(draft) do if not index[name] or value==index[name].enabled then draft[name]=nil end end
 H.addonDraft=draft
end
function H.AddonPlan()
 local _,index=H.Families();local plan={}
 local function wanted(name) if H.addonDraft and H.addonDraft[name]~=nil then return H.addonDraft[name] end;return index[name] and index[name].enabled end
 for name,enabled in pairs(H.addonDraft or {}) do
  local r=index[name];if not r or not r.knownState then error("Cannot read addon enable state: "..name) end
  if r.system then error("Built-in game addons cannot be changed here.") end
  if enabled~=r.enabled then plan[#plan+1]={name=name,before=r.enabled,after=enabled} end
 end
 -- Check the resulting setup, including unrelated dependent addons.
 for name,r in pairs(index) do
  if wanted(name) then
   for _,dep in ipairs(r.dependencies) do
    if not wanted(dep) and (H.addonDraft and (H.addonDraft[name]~=nil or H.addonDraft[dep]~=nil)) then
     error(name.." requires "..dep..". Enable its dependency or disable the dependent addon first.")
    end
   end
  end
 end
 table.sort(plan,function(a,b) return a.name<b.name end);return plan
end
function H.ApplyAddonPlan(reviewed)
 if InCombatLockdown() then error("Leave combat before applying addon changes.") end
 local plan=H.AddonPlan()
 if #plan~=#reviewed then error("Addon states changed. Review again.") end
 for i,row in ipairs(plan) do local prev=reviewed[i];if row.name~=prev.name or row.before~=prev.before or row.after~=prev.after then error("Addon states changed. Review again.") end end
 local a=C_AddOns;if not a.EnableAddOn or not a.DisableAddOn then error("Addon enable/disable API unavailable.") end
 local families=H.Families();local remember={}
 for _,f in ipairs(families) do
  if H.addonDraft and H.addonDraft[f.id]==false then
   remember[f.id]={};for _,m in ipairs(f.members) do remember[f.id][m.name]=m.enabled end
  end
 end
 local done={}
 for _,row in ipairs(plan) do
  done[#done+1]=row
  local ok,err=pcall(function()
   (row.after and a.EnableAddOn or a.DisableAddOn)(row.name,player())
   local state=a.GetAddOnEnableState(row.name,player())
   if (state>0)~=row.after then error("Enable state did not update: "..row.name) end
  end)
  if not ok then
   local failures={}
   for i=#done,1,-1 do local old=done[i];local reverted,why=pcall(old.before and a.EnableAddOn or a.DisableAddOn,old.name,player());if not reverted then failures[#failures+1]=tostring(why) end end
   error("Addon change failed: "..tostring(err)..(#failures>0 and "; rollback incomplete: "..table.concat(failures,"; ") or "; previous enable states restored."))
  end
 end
 for family,snapshot in pairs(remember) do HarmonyCharDB.disabledFamilies[family]=snapshot end
 H.addonDraft={};H.reloadNeeded=#plan>0 or H.reloadNeeded;return #plan
end
function H.ReloadNow()
 if InCombatLockdown() then error("Leave combat before reloading.") end
 if H.addonDraft and next(H.addonDraft) then error("Apply or discard pending addon changes before reloading.") end
 if H.HasUnsavedAssignments and H.HasUnsavedAssignments() then error("Apply or discard unsaved feature choices before reloading.") end
 ReloadUI()
end
