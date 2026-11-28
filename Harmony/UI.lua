local H=Harmony
local ART="Interface\\AddOns\\Harmony\\Media\\Harmony"
local function larger(text)
 if not text or not text.GetFont then return end
 local face,size,flags=text:GetFont()
 if type(face)=="string" and type(size)=="number" then text:SetFont(face,size+1,flags) end
end
local function panel(parent,x,y,w,h)
 local f=CreateFrame("Frame",nil,parent,"BackdropTemplate");f:SetSize(w,h);f:SetPoint("TOPLEFT",x,y);f:EnableMouse(true)
 f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
 f:SetBackdropColor(.055,.085,.12,.98);f:SetBackdropBorderColor(.16,.26,.30,1);return f
end
local function label(parent,text,x,y,width,font)
 local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
 larger(f);f:SetPoint("TOPLEFT",x,y);f:SetWidth(width or 730);f:SetJustifyH("LEFT");f:SetText(text);return f
end
local function button(parent,text,x,y,width,fn,primary)
 local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
 b:SetSize(width or 150,primary and 36 or 28);b:SetPoint("TOPLEFT",x,y);b:SetText(text);b:SetScript("OnClick",fn)
 if primary then b:SetNormalFontObject("GameFontNormalLarge");b:SetNormalTexture("Interface\\Buttons\\WHITE8X8");b:GetNormalTexture():SetVertexColor(.10,.42,.35,1) end
 larger(b:GetFontString())
 return b
end
local function edit(parent,x,y,width)
 local e=CreateFrame("EditBox",nil,parent,"InputBoxTemplate");e:SetSize(width,28);e:SetPoint("TOPLEFT",x,y)
 larger(e);e:SetAutoFocus(false);e:SetMaxLetters(40);e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end);return e
end
function H.SetMessage(text) if H.message then H.message:SetText(text) end end
local function attempt(fn)
 local ok,msg=pcall(fn);H.SetMessage(ok and (msg or "Done.") or tostring(msg))
end
local function dirty()
 for _,f in ipairs(H.features) do if (H.draft[f.id] or "Keep")~=(H.Assignments()[f.id] or "Keep") then return true end end
 return false
end
H.HasUnsavedAssignments=function() return H.draft and dirty() or false end
local function choices(owner,entries,selectEntry)
 if H.picker then H.picker:Hide() end
 local p=panel(owner,180,-150,440,math.min(390,48+#entries*32));p:SetFrameStrata("FULLSCREEN_DIALOG")
 button(p,"Close",330,-8,100,function() p:Hide() end)
 local scroll=CreateFrame("ScrollFrame",nil,p,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",10,-42);scroll:SetPoint("BOTTOMRIGHT",-28,8)
 local body=CreateFrame("Frame",nil,scroll);body:SetSize(390,math.max(40,#entries*32));scroll:SetScrollChild(body)
 for i,entry in ipairs(entries) do local item=entry
  button(body,type(item)=="table" and item.label or item,0,-(i-1)*32,385,function() p:Hide();selectEntry(type(item)=="table" and item.value or item) end)
 end
 H.picker=p;p:Show()
end
function H.SwitchTab(name)
 H.tab=name
 for key,page in pairs(H.pages) do page:SetShown(key==name);H.tabs[key]:SetAlpha(key==name and 1 or .55) end
 if name=="Addons" then H.RefreshAddons() end
end
function H.Refresh(reset)
 if reset or not H.draft then H.draft=H.Copy(H.Assignments());H.review=nil end
 H.profileText:SetText("PROFILE  |cfff4dca5"..H.profile.."|r")
 H.dirtyText:SetText(dirty() and "|cffffc76bUnsaved assignment changes|r" or "Assignments match this profile")
 for i,f in ipairs(H.features) do H.rows[i]:SetText(H.draft[f.id] or "Keep") end
 local scan=H.lastScan or H.Scan();local findings=scan.findings
 local lines={#findings==0 and "|cff55dfbcNo conflicts found in supported features.|r" or "|cffffc76b"..#findings.." issue(s) need your attention.|r",""}
 for _,v in ipairs(findings) do lines[#lines+1]="• "..v end
 H.scanText:SetText(table.concat(lines,"\n"))
 local loaded=0;for _,a in ipairs(scan.inventory) do if a.loaded then loaded=loaded+1 end end
 local ready={};for _,provider in ipairs({"OneForAll","Polestar"}) do if H.Available(provider) then ready[#ready+1]=provider end end
 H.inventoryText:SetText(#scan.inventory.." installed addons • "..loaded.." loaded\nReady settings providers: "..(#ready>0 and table.concat(ready,", ") or "none")..". Other addons can be managed on Addons.")
 local others=H.ProfileUsers(H.profile,true)
 H.usersText:SetText(others~="" and ("Also used by:\n"..others) or "Changes are saved to this profile.")
 H.scanLogin:SetChecked(HarmonyCharDB.scanLogin);H.alerts:SetChecked(HarmonyCharDB.showAlerts)
end
local function profileChoice(copying)
 if dirty() then H.SetMessage("Apply or discard your assignment changes before changing profiles.");return end
 local entries={}
 for name in pairs(HarmonyDB.profiles) do
  local users=H.ProfileUsers(name,true);entries[#entries+1]={value=name,label=name..(users~="" and (" — also used by "..users) or "")}
 end
 table.sort(entries,function(a,b) return a.value<b.value end)
 choices(H.window,entries,function(name) attempt(function()
  if copying then H.NewProfile(H.profileName:GetText(),name) else H.SelectProfile(name) end
  H.Scan();H.Refresh(true);return copying and "Independent copy created. Choose Features, then Apply My Setup." or "Shared profile selected. Future saved edits are shared with its other characters."
 end) end)
end
function H.BeginReview()
 attempt(function()
  H.review=H.Plan(H.draft);H.reviewDraft=H.Copy(H.draft);H.reviewProfile=H.profile
  local _,blocked=H.Plan(H.draft);H.reviewBlocked=blocked or {}
  if not H.reviewWindow then
   local r=panel(H.window,80,-80,700,510);r:SetFrameStrata("FULLSCREEN_DIALOG");H.reviewWindow=r
   label(r,"One last look",20,-18,600,"GameFontNormalLarge")
   local scroll=CreateFrame("ScrollFrame",nil,r,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",20,-55);scroll:SetPoint("BOTTOMRIGHT",-35,80)
   local body=CreateFrame("Frame",nil,scroll);body:SetSize(625,900);scroll:SetScrollChild(body);H.reviewBody=label(body,"",0,0,620);H.reviewScrollBody=body
   button(r,"Back to editing",20,-455,180,function() r:Hide() end)
   H.confirm=button(r,"Confirm & Apply",450,-450,225,function() attempt(function()
    if not H.review then error("Protection or feature choices changed. Review your setup again.") end
    if H.profile~=H.reviewProfile then error("Profile changed. Review your setup again.") end
    local n=H.Apply(H.reviewDraft,H.review);r:Hide();H.Scan();H.Refresh(true)
    H.reloadNeeded=n>0 or H.reloadNeeded
    return "SUCCESS — "..n.." settings changed. "..#(H.reviewBlocked or {}).." protected differences left unchanged. Reload once to refresh addon visuals."
   end) end,true)
  end
  local lines={"Profile: "..H.profile}
  local others=H.ProfileUsers(H.profile,true)
  if others~="" then lines[#lines+1]="Also used by: "..others end
  lines[#lines+1]="";lines[#lines+1]="Your feature choices:"
  for _,f in ipairs(H.features) do lines[#lines+1]=f.title.." → "..(H.reviewDraft[f.id] or "Keep") end
  lines[#lines+1]="\nExact addon changes ("..#H.review.."):"
  for _,row in ipairs(H.review) do lines[#lines+1]=row.provider.." / "..row.key..": "..(H.Effective(row.provider,row.key) and "ON" or "OFF").." → "..(row.after and "ON" or "OFF") end
  if #H.reviewBlocked>0 then
   lines[#lines+1]="\nPROTECTED — these differences will NOT be changed:"
   for _,row in ipairs(H.reviewBlocked) do lines[#lines+1]=row.provider.." / "..row.key end
  end
  lines[#lines+1]="\nGuide internals, nameplates and unsupported settings stay unchanged.\nA restore snapshot is saved before applying. Login scans never apply changes."
  H.reviewBody:SetText(table.concat(lines,"\n"));local height=H.reviewBody:GetStringHeight()+30
  H.reviewBody:SetHeight(height);H.reviewScrollBody:SetHeight(height);H.reviewWindow:Show()
  return "Review your setup, then press Confirm & Apply to finish."
 end)
end
function H.Open(tab)
 if not H.profile then H.Init() end
 if not H.window then
  local w=panel(UIParent,0,0,860,660);w:ClearAllPoints();w:SetPoint("CENTER");w:SetFrameStrata("DIALOG");w:SetMovable(true);w:EnableMouse(true);H.window=w
  _G.HarmonyWindow=w;table.insert(UISpecialFrames,"HarmonyWindow")
  w:SetScript("OnHide",function() if H.picker then H.picker:Hide() end;if H.reviewWindow then H.reviewWindow:Hide() end;if H.addonReview then H.addonReview:Hide() end end)
  w:RegisterForDrag("LeftButton");w:SetScript("OnDragStart",w.StartMoving);w:SetScript("OnDragStop",w.StopMovingOrSizing)
  local icon=w:CreateTexture(nil,"ARTWORK");icon:SetSize(66,66);icon:SetPoint("TOPLEFT",18,-12);icon:SetTexture(ART)
  label(w,"HARMONY",100,-22,580,"GameFontNormalLarge");label(w,"Your addons. One clear plan.",100,-47,580)
  button(w,"×",805,-14,35,function() w:Hide() end)
  H.profileText=label(w,"",24,-88,800);H.dirtyText=label(w,"",24,-110,800)
  H.pages={};H.tabs={}
  for i,name in ipairs({"Overview","Features","Profiles & Settings","Addons"}) do
   local key=name;H.pages[key]=CreateFrame("Frame",nil,w);H.pages[key]:SetPoint("TOPLEFT",20,-183);H.pages[key]:SetSize(820,350)
   H.tabs[key]=button(w,key,24+(i-1)*205,-145,198,function() H.SwitchTab(key) end)
  end
  local overview=H.pages.Overview
  label(overview,"A quick check before you play",8,-5,780,"GameFontNormalLarge")
  H.scanText=label(overview,"",8,-42,785);H.scanText:SetHeight(140);H.scanText:SetJustifyV("TOP")
  button(overview,"Scan Now",8,-190,145,function() attempt(function() H.Scan();H.Refresh();return "Scan complete. No settings were changed." end) end)
  button(overview,"Use Suggested Setup",170,-190,210,function()
   H.draft=H.Recommend();H.Refresh();H.SwitchTab("Features");H.SetMessage("Suggested choices filled in. Adjust them, then press Apply My Setup.")
  end)
  H.inventoryText=label(overview,"",8,-240,780)
  label(overview,"ALWAYS PRESERVED  •  Guide internals  •  Nameplates  •  Unsupported settings",8,-300,780)
  local features=H.pages.Features;H.rows={}
  for i,f in ipairs(H.features) do local feature=f;local index=i;local y=-3-(i-1)*54
   label(features,f.title,8,y,205,"GameFontNormal");label(features,f.note,8,y-23,790)
   H.rows[i]=button(features,"Keep",235,y+5,175,function()
    local list=H.Choices(feature.id)
    choices(w,list,function(owner) H.draft[feature.id]=owner;H.review=nil;H.Refresh() end)
   end)
   label(features,H.GuideProtected(f.id) and "Polestar guide protected" or "Choose an available provider or Keep",440,y,350)
  end
  local profiles=H.pages["Profiles & Settings"]
  label(profiles,"Create a profile",8,-3,780,"GameFontNormalLarge")
  label(profiles,"New profile name",8,-38,170);H.profileName=edit(profiles,185,-33,230)
  local base=H.profile:sub(1,35);local suggested=base;local suffix=2
  while HarmonyDB.profiles[suggested] do suggested=base.." "..suffix;suffix=suffix+1 end
  H.profileName:SetText(suggested)
  button(profiles,"Create New Profile",435,-33,190,function() attempt(function()
   if dirty() then error("Apply or discard your assignment changes first.") end
   H.NewProfile(H.profileName:GetText());H.Scan();H.Refresh(true);return "Empty profile created. Use Suggested Setup or choose your own features."
  end) end)
  button(profiles,"Use Existing Profile",8,-80,205,function() profileChoice(false) end)
  button(profiles,"Copy Existing Profile",230,-80,205,function() profileChoice(true) end)
  label(profiles,"Use = share future edits. Copy = independent setup using the new name above.",8,-118,790)
  H.usersText=label(profiles,"",8,-150,790);H.usersText:SetHeight(48)
  local function checkbox(text,y,field)
   local c=CreateFrame("CheckButton",nil,profiles,"UICheckButtonTemplate");c:SetSize(26,26);c:SetPoint("TOPLEFT",8,y)
   label(profiles,text,42,y-6,740);c:SetScript("OnClick",function(self) HarmonyCharDB[field]=self:GetChecked()==true end);return c
  end
  H.scanLogin=checkbox("Scan at login (read-only)",-212,"scanLogin");H.alerts=checkbox("Show Harmony when a login scan finds conflicts",-246,"showAlerts")
  button(profiles,"Restore Previous Setup",8,-294,225,function() attempt(function()
   local n=H.Undo();H.Scan();H.Refresh(true);return n.." settings restored. Reload once to refresh addon visuals."
  end) end)
  button(profiles,"Addon inventory",250,-294,180,function()
   for _,a in ipairs(H.Inventory()) do print("Harmony: "..a.name..(a.supported and " — supported" or " — inventoried only")..(a.loaded and " (loaded)" or " (not loaded)")) end
   H.SetMessage("Full addon inventory printed to chat.")
  end)
  H.message=label(w,"Choose your setup, then press Apply My Setup to review and finish.",24,-550,805);H.message:SetHeight(42);H.message:SetJustifyV("TOP")
  button(w,"Discard Unsaved Changes",24,-610,220,function() H.Refresh(true);H.SetMessage("Unsaved assignment changes discarded.") end)
  H.applyButton=button(w,"Apply My Setup  →",545,-601,285,H.BeginReview,true)
  H.BuildAddonsTab()
  H.Refresh(true)
 end
 H.Refresh();H.SwitchTab(type(tab)=="string" and H.pages[tab] and tab or H.tab or "Overview");H.window:Show()
end
function H.BuildAddonsTab()
 local page=H.pages.Addons
 H.addonSearch=edit(page,15,-2,265)
 label(page,"Search main addons or their modules",300,-9,490)
 H.addonSearch:SetScript("OnTextChanged",function() H.RefreshAddons() end)
 H.addonStatus=label(page,"",10,-40,790)
 local scroll=CreateFrame("ScrollFrame",nil,page,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",5,-74);scroll:SetSize(785,217)
 local body=CreateFrame("Frame",nil,scroll);body:SetSize(755,220);scroll:SetScrollChild(body)
 H.addonBody=body;H.addonScroll=scroll;H.addonExpanded={};H.addonRows={};H.addonPool={}
 button(page,"Review Addon Changes",10,-310,225,H.ReviewAddonChanges)
 button(page,"Discard Addon Changes",245,-310,225,function() H.addonDraft={};H.RefreshAddons() end)
 button(page,"Reload Now",495,-310,160,function() attempt(H.ReloadNow) end)
end
function H.RefreshAddons()
 if not H.addonBody then return end
 -- WoW frames are not garbage collected; reuse a row per installed addon.
 for _,r in ipairs(H.addonRows) do r:Hide() end
 H.addonRows={}
 local function track(frame) H.addonRows[#H.addonRows+1]=frame;return frame end
 local query=H.addonSearch:GetText():lower();local families=H.Families();local y=0
 for _,f in ipairs(families) do
  local family=f;local match=(f.title.." "..f.id):lower():find(query,1,true)
  for _,m in ipairs(f.members) do if m.knownState and m.loaded and not m.enabled then H.reloadNeeded=true end end
  for _,m in ipairs(f.members) do if m.name:lower():find(query,1,true) then match=true end end
  if match then
   local row=H.addonPool[f.id]
   if not row then
    row=CreateFrame("Frame",nil,H.addonBody);row:SetSize(750,46);H.addonPool[f.id]=row
    row.expand=button(row,"+",0,-3,30,function() H.addonExpanded[family.id]=not H.addonExpanded[family.id];H.RefreshAddons() end)
    row.title=label(row,"",40,-4,300,"GameFontNormal");row.status=label(row,"",40,-24,340)
    row.enabled=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate");row.enabled:SetSize(26,26);row.enabled:SetPoint("TOPLEFT",385,-3);label(row,"Enabled",415,-9,90)
    row.protected=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate");row.protected:SetSize(26,26);row.protected:SetPoint("TOPLEFT",520,-3);label(row,"Protect settings",550,-9,180)
   end
   track(row);row:ClearAllPoints();row:SetPoint("TOPLEFT",0,-y);row:Show()
   row.expand:SetShown(#f.members>1);row.expand:SetText(H.addonExpanded[f.id] and "−" or "+")
   row.title:SetText(f.title)
   local state=f.main.loaded and "Loaded" or f.main.lod and "On demand" or "Not loaded"
   if f.main.reason and not f.main.loadable then state=state.." • "..f.main.reason end
   row.status:SetText(state..(#f.members>1 and (" • "..(#f.members-1).." modules") or ""))
   local enabled=row.enabled
   local wanted=f.main.enabled;if H.addonDraft and H.addonDraft[f.id]~=nil then wanted=H.addonDraft[f.id] end
   enabled:SetChecked(wanted)
   enabled:SetScript("OnClick",function(self) attempt(function() H.StageFamily(family.id,self:GetChecked()==true);H.RefreshAddons();return "Addon loading changes staged. Review them, then reload when ready." end);H.RefreshAddons() end)
   local protected=row.protected
   protected:SetChecked(H.Protection()[f.id]==true)
   protected:SetScript("OnClick",function(self) H.SetProtected(family.id,self:GetChecked()==true);H.Scan();H.Refresh();H.RefreshAddons();H.SetMessage("Protection saved for this profile. It blocks Harmony's edits, not your own addon options.") end)
   y=y+48
   if H.addonExpanded[f.id] or query~="" then
    for _,m in ipairs(f.members) do if m.name~=f.id then
     local sub=H.addonPool["module:"..m.name]
     if not sub then
      sub=CreateFrame("Frame",nil,H.addonBody);sub:SetSize(700,28);H.addonPool["module:"..m.name]=sub
      sub.title=label(sub,"",0,-3,420);sub.status=label(sub,"",430,-3,270)
     end
     track(sub);sub:ClearAllPoints();sub:SetPoint("TOPLEFT",40,-y);sub:Show();sub.title:SetText(m.title)
     local status=m.loaded and "Loaded" or m.lod and "On demand" or "Not loaded"
     local on=m.enabled;if H.addonDraft and H.addonDraft[m.name]~=nil then on=H.addonDraft[m.name] end
     sub.status:SetText((on and "Enabled" or "Disabled").." • "..status);y=y+30
    end end
   end
  end
 end
 H.addonBody:SetHeight(math.max(220,y))
 local pending=0;for _ in pairs(H.addonDraft or {}) do pending=pending+1 end
 H.addonStatus:SetText(#families.." main addons • "..pending.." pending changes"..(H.reloadNeeded and " • RELOAD NEEDED" or "").."\nProtect covers the whole family. Enable/disable applies only to this character.")
end
function H.ReviewAddonChanges()
 attempt(function()
  local plan=H.AddonPlan();if #plan==0 then return "No addon loading changes to apply." end
  if H.addonReview then H.addonReview:Hide() end
  local r=panel(H.window,80,-80,700,510);r:SetFrameStrata("FULLSCREEN_DIALOG");H.addonReview=r
  label(r,"Review addon loading changes",20,-18,650,"GameFontNormalLarge")
  local scroll=CreateFrame("ScrollFrame",nil,r,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",20,-60);scroll:SetPoint("BOTTOMRIGHT",-35,85)
  local body=CreateFrame("Frame",nil,scroll);body:SetSize(625,400);scroll:SetScrollChild(body)
  local lines={"These affect this character only. Required dependencies are included.","Disabling an addon does not delete its settings. Reload when ready.",""}
  for _,row in ipairs(plan) do lines[#lines+1]=(row.after and "ENABLE  " or "DISABLE  ")..row.name end
  local text=label(body,table.concat(lines,"\n"),0,0,620);local height=text:GetStringHeight()+30;text:SetHeight(height);body:SetHeight(height)
  button(r,"Back",20,-455,150,function() r:Hide() end)
  button(r,"Apply Addon Changes",410,-450,260,function() attempt(function()
   local n=H.ApplyAddonPlan(plan);r:Hide();H.Scan();H.Refresh();H.RefreshAddons();return n.." addon states saved. Reload Now when ready."
  end) end,true)
  return "Review the enable/disable list, including required dependencies."
 end)
end
SLASH_HARMONY1="/harmony"
SlashCmdList.HARMONY=function() H.Open("Overview") end

function H.CreateMinimapButton()
 if H.minimap or not Minimap then return end
 local b=CreateFrame("Button","HarmonyMinimapButton",Minimap)
 b:SetSize(32,32);b:SetFrameStrata("MEDIUM");b:SetFrameLevel(10)
 local icon=b:CreateTexture(nil,"ARTWORK");icon:SetAllPoints();icon:SetTexture(ART)
 b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
 local function position()
  local a=math.rad(HarmonyCharDB.minimapAngle or 225)
  b:ClearAllPoints();b:SetPoint("CENTER",Minimap,"CENTER",math.cos(a)*(Minimap:GetWidth()/2+8),math.sin(a)*(Minimap:GetHeight()/2+8))
 end
 b:RegisterForDrag("LeftButton")
 b:SetScript("OnDragStart",function()
  b.dragged=true
  b:SetScript("OnUpdate",function()
   local x,y=GetCursorPosition();local scale=Minimap:GetEffectiveScale();local cx,cy=Minimap:GetCenter()
   HarmonyCharDB.minimapAngle=math.deg(math.atan2(y/scale-cy,x/scale-cx));position()
  end)
 end)
 b:SetScript("OnDragStop",function() b:SetScript("OnUpdate",nil);position();C_Timer.After(.1,function() b.dragged=false end) end)
 b:SetScript("OnClick",function()
  if b.dragged then return end
  if H.window and H.window:IsShown() then H.window:Hide() else H.Open() end
 end)
 b:SetScript("OnEnter",function()
  GameTooltip:SetOwner(b,"ANCHOR_LEFT");GameTooltip:SetText("Harmony")
  GameTooltip:AddLine("Click: addon settings coordinator",1,1,1);GameTooltip:AddLine("Drag: move around the minimap",.7,.9,.8);GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
 position();b:Show();H.minimap=b
end
local launcher=CreateFrame("Frame")
launcher:RegisterEvent("PLAYER_LOGIN")
launcher:SetScript("OnEvent",function() if not H.profile then H.Init() end;H.CreateMinimapButton() end)
