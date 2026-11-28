Harmony = {version="0.3.1"}
local H=Harmony
local function copy(v)
 if type(v)~="table" then return v end
 local t={};for k,x in pairs(v) do t[k]=copy(x) end;return t
end
H.Copy=copy
function H.GuideOwned(id)
 return id=="accept" or id=="turnin" or id=="dialog" or id=="flight"
end
H.features={
 {id="accept",title="Accept quests",keys={OneForAll={"autoAccept"},Polestar={"behavior.autoAccept"}},note="OneForAll: general quests. Polestar: guide quests only."},
 {id="turnin",title="Turn in quests",keys={OneForAll={"autoTurnIn"},Polestar={"behavior.autoTurnin"}},note="Both leave multiple reward choices to you."},
 {id="repair",title="Repair gear",keys={OneForAll={"autoRepair"},Polestar={"qol.autoRepair"}},note="Existing guild-funds preferences are preserved."},
 {id="junk",title="Sell junk",keys={OneForAll={"sellJunk"},Polestar={"qol.sellJunk"}},note="Each provider retains its own keep/junk lists; Harmony does not merge lists."},
 {id="flight",title="Open flight map",keys={OneForAll={"flightMapNow"},Polestar={"qol.flightAutoOpen"}},note="Opens the map; does not choose or purchase a flight."},
 {id="dialog",title="NPC dialogue shortcuts",keys={OneForAll={"gossipVendor","gossipBank","gossipTrainer","gossipAuction","gossipStable","gossipGuildBank","gossipTabard","gossipBattle"},Polestar={"qol.skipGossip","qol.stepGossip"}},note="OneForAll: service NPCs. Polestar: single-option and guide-directed dialogue."},
}
function H.Available(provider)
 if provider=="OneForAll" then return type(OneForAllDB)=="table" end
 return provider=="Polestar" and type(Polestar)=="table" and type(Polestar.Get)=="function" and type(Polestar.Set)=="function" and type(Polestar.GetStored)=="function"
end
function H.GuideProtected(id)
 return H.GuideOwned(id) and H.Available("Polestar")
end
function H.Choices(id)
 local choices={"Keep"}
 if not H.GuideProtected(id) then choices[#choices+1]="Off" end
 for _,provider in ipairs({"OneForAll","Polestar"}) do
  if H.Available(provider) and (not H.GuideProtected(id) or provider=="Polestar") then choices[#choices+1]=provider end
 end
 return choices
end
function H.Read(provider,key)
 if not H.Available(provider) then error(provider.." is not ready.") end
 if provider=="Polestar" then return Polestar.GetStored(key) end
 return OneForAllDB.qol and OneForAllDB.qol[key]
end
function H.Effective(provider,key)
 if provider=="Polestar" then return Polestar.Get(key)==true end
 local v=H.Read(provider,key)
 -- Inspected OneForAll 6.3.0 defaults: managed switches are off except flightMapNow.
 if v==nil then return key=="flightMapNow" end
 return v==true
end
function H.Write(provider,key,value)
 if H.IsProtected and H.IsProtected(provider) then error(provider.." settings are protected.") end
 if provider=="Polestar" then Polestar.Set(key,value)
 else OneForAllDB.qol=OneForAllDB.qol or {};OneForAllDB.qol[key]=value end
end
function H.Init()
 HarmonyDB=HarmonyDB or {};HarmonyDB.profiles=HarmonyDB.profiles or {}
 HarmonyDB.characters=HarmonyDB.characters or {}
 local name,realm
 if UnitFullName then name,realm=UnitFullName("player") end
 H.character=(name or "Player").."-"..(realm or (GetRealmName and GetRealmName()) or "Realm")
 if not HarmonyCharDB then
  local profile=H.character
  -- Never attach a new character silently to someone else's profile.
  local i=2;while HarmonyDB.profiles[profile] do profile=H.character.." "..i;i=i+1 end
  HarmonyDB.profiles[profile]={};HarmonyCharDB={profile=profile}
 end
 HarmonyCharDB.history=HarmonyCharDB.history or {}
 if not HarmonyDB.profiles[HarmonyCharDB.profile] then
  HarmonyCharDB.profile=H.character
  HarmonyDB.profiles[H.character]=HarmonyDB.profiles[H.character] or {}
 end
 if HarmonyCharDB.scanLogin==nil then HarmonyCharDB.scanLogin=true end
 if HarmonyCharDB.showAlerts==nil then HarmonyCharDB.showAlerts=true end
 H.profile=HarmonyCharDB.profile
 HarmonyDB.characters[H.character]=H.profile
 if H.Protection then H.Protection() end
end
function H.Assignments() return HarmonyDB.profiles[H.profile] end
function H.Recommend()
 local result={}
 for _,f in ipairs(H.features) do
  local questing=H.GuideProtected(f.id)
  if questing then
   result[f.id]=H.Available("Polestar") and "Polestar" or "Keep"
  else
   result[f.id]=H.Available("OneForAll") and "OneForAll" or H.Available("Polestar") and "Polestar" or "Keep"
  end
 end
 return result
end
function H.NewProfile(name,source)
 name=(name or ""):match("^%s*(.-)%s*$")
 if name=="" or #name>40 or HarmonyDB.profiles[name] then error("Use a new profile name, up to 40 characters.") end
 if source and not HarmonyDB.profiles[source] then error("Unknown source profile") end
 HarmonyDB.profiles[name]=source and copy(HarmonyDB.profiles[source]) or {}
 if source and H.Protection then HarmonyDB.protection[name]=copy(HarmonyDB.protection[source] or {Polestar=true,OutplayedCombat=true}) end
 H.SelectProfile(name)
end
function H.SelectProfile(name)
 assert(HarmonyDB.profiles[name],"Unknown profile")
 H.profile=name;HarmonyCharDB.profile=name;HarmonyCharDB.managed=false
 HarmonyDB.characters[H.character]=name
 if H.Protection then H.Protection() end
 -- Selecting a profile never silently changes other addons.
end
function H.ProfileUsers(name,otherCharactersOnly)
 local names={};for character,profile in pairs(HarmonyDB.characters) do
  if profile==name and (not otherCharactersOnly or character~=H.character) then names[#names+1]=character end
 end
 table.sort(names);return table.concat(names,", ")
end
function H.Scan()
 local findings={}
 for _,f in ipairs(H.features) do
  local enabled={}
  for _,provider in ipairs({"OneForAll","Polestar"}) do
   if H.Available(provider) then
    for _,key in ipairs(f.keys[provider]) do
     if H.Effective(provider,key) then enabled[#enabled+1]=provider;break end
    end
   end
  end
  if #enabled>1 then
   findings[#findings+1]=f.title..": OneForAll and Polestar both have helpers enabled."
  elseif H.GuideProtected(f.id) and enabled[1]=="OneForAll" then
   findings[#findings+1]=f.title..": OneForAll automation competes with your Polestar guide preference."
  end
 end
 local ok,plan,blocked=pcall(H.Plan,H.Assignments())
 if not ok then findings[#findings+1]="Profile needs attention: "..tostring(plan)
 else
  if #plan>0 then findings[#findings+1]=#plan.." settings differ from your selected profile." end
  if blocked and #blocked>0 then findings[#findings+1]=#blocked.." differences are protected; Harmony will leave them unchanged." end
 end
 H.lastScan={findings=findings,time=GetServerTime(),inventory=H.Inventory()}
 return H.lastScan
end
function H.Plan(assignments)
 local changes,blocked={},{}
 for _,f in ipairs(H.features) do
  local owner=assignments[f.id] or "Keep"
  if H.GuideProtected(f.id) and owner~="Keep" and owner~="Polestar" then
   error(f.title..": reserved for Polestar. Choose Polestar or Keep.")
  end
  if owner~="Keep" then
   if owner~="Off" and not (f.keys[owner] and H.Available(owner)) then error(f.title..": selected provider is unavailable.") end
   for _,provider in ipairs({"OneForAll","Polestar"}) do
    -- Guide ownership removes competing helpers without changing any Polestar
    -- guide switches, including deliberately disabled ones.
    if H.Available(provider) and not (H.GuideOwned(f.id) and provider=="Polestar") then
     for _,key in ipairs(f.keys[provider]) do
      local wanted=owner==provider
      if H.Effective(provider,key)~=wanted then
       local row={provider=provider,key=key,before=H.Read(provider,key),after=wanted,title=f.title}
       if H.IsProtected and H.IsProtected(provider) then blocked[#blocked+1]=row else changes[#changes+1]=row end
      end
     end
    end
   end
  end
 end
 return changes,blocked
end
local function restore(rows)
 local errors={}
 for i=#rows,1,-1 do
  local row=rows[i];local ok,err=pcall(H.Write,row.provider,row.key,row.before)
  if not ok then errors[#errors+1]=tostring(err) end
 end
 return #errors==0,table.concat(errors,"; ")
end
function H.Apply(assignments,reviewed)
 if InCombatLockdown() then error("Leave combat before applying Harmony settings.") end
 local plan=H.Plan(assignments)
 if reviewed then
  if #plan~=#reviewed then error("Settings changed since review. Review again.") end
  for i,row in ipairs(plan) do local old=reviewed[i]
   if row.provider~=old.provider or row.key~=old.key or row.before~=old.before or row.after~=old.after then error("Settings changed since review. Review again.") end
  end
 end
 local history=HarmonyCharDB.history
 local snapshot={rows=copy(plan),time=GetServerTime(),profile=H.profile,previousManaged=HarmonyCharDB.managed,previousAssignments=copy(H.Assignments())}
 -- Save the recovery record before the first setter runs.
 history[#history+1]=snapshot
 local completed={}
 for _,row in ipairs(plan) do
  completed[#completed+1]=row
  local ok,err=pcall(H.Write,row.provider,row.key,row.after)
  if not ok then
   local rolled,why=restore(completed)
   if rolled then table.remove(history) end
   error("Apply failed: "..tostring(err)..(rolled and "; previous settings restored." or "; restore incomplete: "..why))
  end
 end
 while #history>10 do table.remove(history,1) end
 HarmonyDB.profiles[H.profile]=copy(assignments);HarmonyCharDB.managed=true
 return #plan
end
function H.Undo()
 if InCombatLockdown() then error("Leave combat before restoring settings.") end
 local history=HarmonyCharDB.history;local snapshot=history[#history]
 if not snapshot then error("No Harmony changes to restore on this character.") end
 for _,row in ipairs(snapshot.rows) do
  if not H.Available(row.provider) then error(row.provider.." must be loaded before restoring.") end
  if H.IsProtected and H.IsProtected(row.provider) then error(row.provider.." is protected. Unprotect it before restoring its settings.") end
 end
 local ok,err=restore(snapshot.rows);if not ok then error("Restore incomplete; backup retained: "..err) end
 HarmonyDB.profiles[snapshot.profile]=copy(snapshot.previousAssignments)
 HarmonyCharDB.managed=false -- restored settings remain untouched on the next login
 table.remove(history)
 return #snapshot.rows
end
function H.Inventory()
 if H.AddonInventory then return H.AddonInventory() end
 local list={};local a=C_AddOns
 if not a or not a.GetNumAddOns then return list end
 for i=1,a.GetNumAddOns() do
  local name,title=a.GetAddOnInfo(i)
  list[#list+1]={name=name,title=title or name,supported=name=="OneForAll" or name=="Polestar",loaded=a.IsAddOnLoaded(name)}
 end
 return list
end
function H.LoginScan()
 if not HarmonyCharDB.scanLogin then return end
 local scan=H.Scan()
 if #scan.findings>0 and HarmonyCharDB.showAlerts then
  if InCombatLockdown() then H.pendingAlert=true
  elseif H.Open then H.Open("Overview");H.SetMessage("Login scan found conflicts. Nothing was changed.") end
 end
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent",function(_,event)
 if event=="PLAYER_LOGIN" then H.Init();C_Timer.After(2,H.LoginScan)
 elseif H.pendingAlert then H.pendingAlert=nil;if HarmonyCharDB.showAlerts and HarmonyCharDB.scanLogin then H.LoginScan() end end
end)
