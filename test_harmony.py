"""Policy, transaction, profile and restore checks for Harmony's actual core."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent/'.testdeps'))
from lupa import LuaRuntime
L=LuaRuntime()
L.execute('''
OneForAllDB={qol={autoAccept=true,autoRepair=true,sellJunk=false,unrelated=42}}
local p={['behavior.autoAccept']=true,['qol.autoRepair']=true,['qol.sellJunk']=true}
Polestar={Get=function(k) if p[k]==nil then return false end return p[k] end,
 GetStored=function(k) return p[k] end,Set=function(k,v) p[k]=v end}
combat=false;InCombatLockdown=function() return combat end
GetServerTime=function() return 123 end
CreateFrame=function() return {RegisterEvent=function() end,SetScript=function() end} end
''')
L.execute((Path(__file__).parent/'Harmony/Core.lua').read_text(encoding='utf-8'))
L.execute('''
local h=Harmony;h.Init();local initial=h.profile
assert(not HarmonyCharDB.managed and OneForAllDB.qol.autoAccept)
local draft=h.Recommend();assert(draft.accept=='Polestar')
local plan=h.Plan(draft);assert(#plan>0)
assert(Polestar.Get('behavior.autoAccept'),'Review cannot change anything')
combat=true;assert(not pcall(h.Apply,draft,plan));assert(#HarmonyCharDB.history==0);combat=false
local changed=h.Apply(draft,plan);assert(changed>0 and HarmonyCharDB.managed)
assert(Polestar.Get('behavior.autoAccept') and not OneForAllDB.qol.autoAccept)
assert(not Polestar.Get('qol.autoRepair') and OneForAllDB.qol.autoRepair)
assert(OneForAllDB.qol.unrelated==42 and OneForAllDB.qol.sellJunk)
h.NewProfile('Healer',initial);assert(h.profile=='Healer' and not HarmonyCharDB.managed)
assert(h.Assignments().accept=='Polestar');h.SelectProfile(initial)
h.Undo();assert(Polestar.Get('behavior.autoAccept') and not OneForAllDB.qol.sellJunk)
assert(OneForAllDB.qol.flightMapNow==nil,'Restore preserves absent stored values')
assert(not HarmonyCharDB.managed)
-- stale reviews fail before the first mutation
local p=h.Plan(draft);OneForAllDB.qol.sellJunk=true
assert(not pcall(h.Apply,draft,p));assert(#HarmonyCharDB.history==0)
OneForAllDB.qol.sellJunk=false
-- a setter failure rolls back changes made earlier in the transaction
local setter=h.Write;local calls=0
h.Write=function(provider,key,v) calls=calls+1;if calls==3 then error('injected failure') end;setter(provider,key,v) end
assert(not pcall(h.Apply,draft));assert(#HarmonyCharDB.history==0)
assert(Polestar.Get('behavior.autoAccept') and not OneForAllDB.qol.sellJunk)
h.Write=setter
-- Guide ownership cannot be reassigned or switched off by Harmony.
assert(not pcall(h.Plan,{accept='Off'}));assert(not pcall(h.Plan,{dialog='OneForAll'}))
Polestar.Set('qol.stepGossip',false)
h.Apply({dialog='Polestar'})
assert(Polestar.GetStored('qol.stepGossip')==false,'Guide switch deliberately off remains off')
h.Undo()
-- Non-guide Off still disables both providers; Keep preserves unrelated features.
local off={repair='Off'};h.Apply(off)
assert(not OneForAllDB.qol.autoRepair and not Polestar.Get('qol.autoRepair'))
assert(OneForAllDB.qol.autoAccept and Polestar.Get('behavior.autoAccept'))
h.Undo();assert(OneForAllDB.qol.autoRepair)
local saved=Polestar;Polestar=nil
assert(not pcall(h.Plan,{accept='Polestar'}),'Unavailable provider fails closed')
assert(h.Recommend().accept=='OneForAll')
assert(table.concat(h.Choices('accept'),',')=='Keep,Off,OneForAll')
local p=h.Plan({accept='OneForAll'});h.Apply({accept='OneForAll'},p)
assert(OneForAllDB.qol.autoAccept);h.Undo()
h.Apply({accept='Off'});assert(not OneForAllDB.qol.autoAccept);h.Undo()
local ofa=OneForAllDB;OneForAllDB=nil
assert(h.Recommend().accept=='Keep' and table.concat(h.Choices('accept'),',')=='Keep,Off')
assert(not pcall(h.Plan,{repair='OneForAll'}),'Missing addons are never required or silently substituted')
Polestar=saved
assert(h.Recommend().accept=='Polestar' and table.concat(h.Choices('accept'),',')=='Keep,Polestar')
OneForAllDB=ofa
assert(h.GuideProtected('accept') and not pcall(h.Plan,{accept='OneForAll'}),'Installed guide protections remain intact')
''')
for p in (Path(__file__).parent/'Harmony').glob('*.lua'):
    L.execute('assert(load(...))',p.read_text(encoding='utf-8'))
print('PASS: Harmony review, defaults, profiles, conflict consolidation, rollback, nil restore, unavailable provider and combat guards; Lua syntax')
L.execute('''
UIParent={};UISpecialFrames={};SlashCmdList={};widgets={}
methods={}
function methods:SetScript(k,v) self.scripts=rawget(self,"scripts") or {};self.scripts[k]=v end
function methods:SetText(t) self.text=t end
function methods:GetText() return rawget(self,'text') or '' end
function methods:GetStringHeight() return 300 end
function methods:CreateFontString() return CreateFrame() end
function methods:CreateTexture() return CreateFrame() end
function methods:GetNormalTexture() return CreateFrame() end
function methods:SetShown(v) self.shown=v end
function methods:IsShown() return self.shown end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:Disable() self.disabled=true end
function methods:Enable() self.disabled=false end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
CreateFrame=function()
 local f=setmetatable({}, {__index=function(_,k) return methods[k] or function() end end})
 f.TitleText=setmetatable({}, {__index=methods});widgets[#widgets+1]=f;return f
end
C_AddOns={GetNumAddOns=function() return 3 end,GetAddOnInfo=function(i) return ({'OneForAll','Polestar','BetterX'})[i] end,IsAddOnLoaded=function() return true end}
''')
L.execute((Path(__file__).parent/'Harmony/UI.lua').read_text(encoding='utf-8'))
L.execute('''
Harmony.Open();assert(Harmony.window.shown and Harmony.pages.Overview.shown)
assert(#Harmony.Inventory()==3)
Harmony.draft.repair='Off';Harmony.Refresh();Harmony.SwitchTab('Features')
assert(Harmony.draft.repair=='Off' and Harmony.pages.Features.shown,'Tabs preserve working draft')
Harmony.applyButton.scripts.OnClick();assert(Harmony.reviewWindow.shown)
Harmony.confirm.scripts.OnClick();assert(Harmony.review==nil and HarmonyCharDB.managed)
assert(not OneForAllDB.qol.autoRepair)
''')
print('PASS: UI construction, addon inventory, review and apply button flow smoke test')
L.execute('''
methods.CreateTexture=function() return CreateFrame() end
methods.GetWidth=function() return 140 end
methods.GetHeight=function() return 140 end
Minimap=CreateFrame();GameTooltip=CreateFrame()
Harmony.CreateMinimapButton();assert(Harmony.minimap and Harmony.minimap.shown)
Harmony.minimap.scripts.OnEnter();Harmony.minimap.scripts.OnLeave()
local original=Harmony.minimap;Harmony.CreateMinimapButton();assert(Harmony.minimap==original)
local old=Harmony.Open;local clicked=false;Harmony.window=nil
Harmony.Open=function() clicked=true end
Harmony.minimap.dragged=false;Harmony.minimap.scripts.OnClick();assert(clicked);Harmony.Open=old
''')
print('PASS: minimap launcher creation, tooltip, single-instance guard and click dispatch')
L.execute('''
-- New character defaults, account sharing, independent copies and migration.
local oldProfiles=HarmonyDB.profiles
UnitFullName=function() return 'ExampleOne','RealmOne' end
HarmonyCharDB=nil;Harmony.Init()
assert(Harmony.profile=='ExampleOne-RealmOne' and HarmonyCharDB.scanLogin and HarmonyCharDB.showAlerts)
local first=Harmony.profile
HarmonyDB.profiles[first]={repair='OneForAll'}
Harmony.NewProfile('Independent',first)
Harmony.Assignments().repair='Polestar'
assert(HarmonyDB.profiles[first].repair=='OneForAll')
Harmony.SelectProfile(first)
assert(Harmony.ProfileUsers(first):find('ExampleOne%-RealmOne'))
UnitFullName=function() return 'ExampleTwo','RealmTwo' end
HarmonyCharDB=nil;Harmony.Init();assert(Harmony.profile=='ExampleTwo-RealmTwo')
Harmony.SelectProfile(first)
assert(Harmony.ProfileUsers(first):find('ExampleTwo%-RealmTwo') and Harmony.ProfileUsers(first):find('ExampleOne%-RealmOne'))
assert(Harmony.ProfileUsers(first,true)=='ExampleOne-RealmOne','Profile labels omit the current character and retain other users')
Harmony.Assignments().repair='Off';assert(HarmonyDB.profiles[first].repair=='Off')
-- Preserve an existing profile and disable legacy automatic reconciliation.
HarmonyCharDB={profile='Independent',managed=true};Harmony.Init()
assert(Harmony.profile=='Independent' and Harmony.Assignments().repair=='Polestar')
local opens=0;local scans=0;local realScan=Harmony.Scan;local realOpen=Harmony.Open
Harmony.Open=function() opens=opens+1 end
Harmony.Scan=function() scans=scans+1;return realScan() end
OneForAllDB.qol.autoAccept=true;Polestar.Set('behavior.autoAccept',true)
local before=OneForAllDB.qol.autoAccept
HarmonyCharDB.scanLogin=true;HarmonyCharDB.showAlerts=true;combat=false
Harmony.LoginScan();assert(opens==1 and scans==1)
assert(OneForAllDB.qol.autoAccept==before,'Login never applies duplicate-removal changes')
HarmonyCharDB.showAlerts=false;Harmony.LoginScan();assert(opens==1 and scans==2)
HarmonyCharDB.scanLogin=false;Harmony.LoginScan();assert(scans==2)
HarmonyCharDB.scanLogin=true;HarmonyCharDB.showAlerts=true;combat=true
Harmony.LoginScan();assert(Harmony.pendingAlert and opens==1)
combat=false
local scan=Harmony.Scan();assert(#scan.findings>0)
Harmony.Scan=realScan
Harmony.Open=realOpen
''')
print('PASS: character defaults, shared/copy profiles, migration, read-only login scan, alert controls and combat deferral')
L.execute((Path(__file__).parent/'Harmony/Addons.lua').read_text(encoding='utf-8'))
L.execute('''
Harmony.Init();Harmony.window=nil;Harmony.Open('Addons')
assert(Harmony.pages.Addons.shown and #Harmony.addonRows==3)
local count=#widgets;Harmony.RefreshAddons();assert(#widgets==count,'Addon rows are reused without frame leaks')
assert(Harmony.Protection().Polestar and Harmony.Protection().OutplayedCombat)
Harmony.addonSearch:SetText('BetterX');Harmony.RefreshAddons();assert(#Harmony.addonRows==1)
Harmony.addonSearch:SetText('');Harmony.RefreshAddons();assert(#Harmony.addonRows==3)
''')
print('PASS: Addons tab construction, default protection, search and pooled rows')
