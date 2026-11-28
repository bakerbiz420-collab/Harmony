"""Actual Harmony family grouping, protection and addon state transactions."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent/'.testdeps'))
from lupa import LuaRuntime
r=Path(__file__).parent
L=LuaRuntime()
L.execute('''
combat=false;UnitFullName=function() return 'Tester','Realm' end;UnitName=function() return 'Tester' end
InCombatLockdown=function() return combat end;GetServerTime=function() return 1 end
CreateFrame=function() return {RegisterEvent=function() end,SetScript=function() end} end
OneForAllDB={qol={autoAccept=true,autoRepair=true}}
local values={['behavior.autoAccept']=true,['qol.autoRepair']=true}
Polestar={Get=function(k) return values[k] end,GetStored=function(k) return values[k] end,Set=function(k,v) values[k]=v end}
records={
 {name='Polestar',on=true,deps={}},
 {name='Polestar_Options',on=true,lod=true,deps={'Polestar'}},
 {name='Polestar_Nav',on=true,lod=true,deps={'Polestar'}},
 {name='Polestar_Nav_EK',on=false,lod=true,deps={'Polestar_Nav'}},
 {name='Polestar_Unrelated',on=true,deps={}},
 {name='OutplayedCombat',on=true,deps={}},
 {name='OutplayedCombat_Rogue',on=true,deps={'OutplayedCombat'}},
 {name='Consumer',on=true,deps={'Library'}},
 {name='Library',on=true,deps={}},
 {name='OneForAll',on=true,deps={}},
 {name='Blizzard_Test',on=true,deps={}}
}
local function record(name) for _,v in ipairs(records) do if v.name==name then return v end end end
writes={};C_AddOns={
 GetNumAddOns=function() return #records end,
 GetAddOnInfo=function(id) local v=type(id)=='number' and records[id] or record(id);return v.name,v.name,'',true end,
 IsAddOnLoaded=function(name) return record(name).on end,
 GetAddOnEnableState=function(name,who) assert(who=='Tester');return record(name).on and 2 or 0 end,
 GetAddOnDependencies=function(name) return table.unpack(record(name).deps) end,
 IsAddOnLoadOnDemand=function(name) return record(name).lod==true end,
 IsAddOnDefaultEnabled=function() return true end,
 GetAddOnMetadata=function() end,
 EnableAddOn=function(name,who) assert(who=='Tester');if fail==name then fail=nil;error('injected') end;record(name).on=true;writes[#writes+1]=name end,
 DisableAddOn=function(name,who) assert(who=='Tester');if fail==name then fail=nil;error('injected') end;record(name).on=false;writes[#writes+1]=name end
}
ReloadUI=function() reloaded=true end
''')
for f in ['Core.lua','Addons.lua']:
    L.execute((r/'Harmony'/f).read_text(encoding='utf-8'))
L.execute('''
local h=Harmony;h.Init()
local families,index=h.Families();local by={};for _,f in ipairs(families) do by[f.id]=f end
assert(#families==6 and #by.Polestar.members==4)
assert(by.Polestar_Unrelated and by.Consumer and by.Library,'A prefix or dependency alone cannot merge distinct addons')
assert(#by.OutplayedCombat.members==2 and not by.Blizzard_Test)
assert(h.IsProtected('Polestar_Options') and h.IsProtected('OutplayedCombat_Rogue'))
local plan,blocked=h.Plan({repair='OneForAll'})
assert(#plan==0 and #blocked==1 and blocked[1].provider=='Polestar')
assert(not pcall(h.Write,'Polestar','qol.autoRepair',false))
h.SetProtected('OneForAll',true)
local p,b=h.Plan({accept='Polestar'});assert(#p==0 and #b==1)
h.SetProtected('OneForAll',false)
h.SetProtected('Polestar',false)
local p=h.Plan({repair='OneForAll'});assert(#p==1)
h.Apply({repair='OneForAll'},p)
h.SetProtected('Polestar',true);assert(not pcall(h.Undo),'Undo cannot override newly protected settings')
h.SetProtected('Polestar',false);h.Undo()
local source=h.profile;h.SetProtected('OneForAll',true);h.NewProfile('Copied',source)
assert(h.IsProtected('OneForAll'));h.SetProtected('OneForAll',false)
assert(HarmonyDB.protection[source].OneForAll,'Profile copies have independent protection maps')
-- Staging makes no API writes. Disabling a family is allowed even if its settings are protected.
h.SetProtected('Polestar',true);h.StageFamily('Polestar',false)
assert(#writes==0)
h.StageFamily('Polestar',true);assert(not next(h.addonDraft),'Cancel staged disable preserves disabled modules')
h.StageFamily('Polestar',false)
local p=h.AddonPlan();assert(#p==3)
h.ApplyAddonPlan(p);assert(#writes==3 and h.reloadNeeded)
h.StageFamily('Polestar',true);h.ApplyAddonPlan(h.AddonPlan())
assert(index.Polestar_Nav_EK.enabled==false and C_AddOns.GetAddOnEnableState('Polestar_Nav_EK','Tester')==0,'Reenable restores prior module selection')
-- An enabled unrelated dependent blocks disabling its dependency.
h.StageFamily('Library',false);assert(not pcall(h.AddonPlan));h.addonDraft={}
h.StageFamily('Consumer',false);h.StageFamily('Library',false);h.ApplyAddonPlan(h.AddonPlan())
h.StageFamily('Consumer',true);local p=h.AddonPlan();assert(#p==2,'Required dependency is explicitly added to review')
h.ApplyAddonPlan(p)
-- Failure restores prior enable states, and retains staged edits.
h.StageFamily('OutplayedCombat',false);local p=h.AddonPlan();fail='OutplayedCombat_Rogue'
assert(not pcall(h.ApplyAddonPlan,p))
assert(C_AddOns.GetAddOnEnableState('OutplayedCombat','Tester')>0 and C_AddOns.GetAddOnEnableState('OutplayedCombat_Rogue','Tester')>0)
assert(next(h.addonDraft))
combat=true;assert(not pcall(h.StageFamily,'OneForAll',false));assert(not pcall(h.ReloadNow));combat=false
assert(not pcall(h.ReloadNow),'Pending addon choices prevent accidental loss on reload')
h.addonDraft={};h.ReloadNow();assert(reloaded)
''')
print('PASS: addon family metadata/dependencies, default and copied protection, apply/undo guards, staging, dependency review, rollback, module restore and reload')
