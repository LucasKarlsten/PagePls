local addon = {}
assert(loadfile("PagePls/Pages.lua"))("PagePls", addon)
local function row(height, header) return {height = height, header = header} end
assert(#addon.paginate({}, 300) == 0)
assert(not addon.paginate({row(400)}, 300))
local pair = addon.paginate({row(72), row(36,true), row(72)}, 144)
assert(pair[1].last == 1 and pair[2].first == 2)
for capacity = 108, 500, 7 do
    local rows = {}
    for i = 1, 100 do
        rows[i] = i % 12 == 1 and row(36,true) or row(i % 5 == 0 and 52 or 72)
        local covered, offset = 0, 0
        for _, p in ipairs(addon.paginate(rows,capacity)) do
            assert(p.first == covered+1 and p.offset == offset and p.height <= capacity)
            local sum = 0
            for j=p.first,p.last do sum = sum + rows[j].height end
            assert(sum == p.height)
            covered, offset = p.last, offset + sum
        end
        assert(covered == i)
    end
end
print("5,700 pagination cases passed")

local queue, frames = {}, {}
C_Timer = { After = function(_,fn) table.insert(queue,fn) end }
local function flush()
    for _=1,10 do
        if #queue == 0 then return end
        table.remove(queue,1)()
    end
    error("layout did not settle")
end
SlashCmdList = {}
local function noop() end
local function widget()
    local f = {scripts={}, visible=true}
    function f:GetScript(key) return self.scripts[key] end
    function f:SetScript(key,fn) self.scripts[key] = fn end
    f.HookScript = f.SetScript
    function f:SetShown(on)
        local show = on and not self.visible
        self.visible = on
        if show and self.scripts.OnShow then self.scripts.OnShow() end
    end
    function f:Hide() self:SetShown(false) end
    function f:Show() self:SetShown(true) end
    function f:IsVisible() return self.visible end
    function f:CreateFontString() return self end
    function f:SetText(s) self.text = s end
    function f:SetEnabled(v) self.enabled = v end
    return setmetatable(f,{__index=function() return noop end})
end
function CreateFrame()
    local f = widget()
    table.insert(frames,f)
    return f
end
function hooksecurefunc(obj, name, fn) obj[name] = fn end
assert(loadfile("PagePls/PagePls.lua"))("PagePls",addon)
local event = frames[1].scripts.OnEvent
event(nil,"ADDON_LOADED","PagePls")
assert(#frames==1)
local browse,box,bar = widget(),widget(),widget()
LFGBrowseFrame = browse
browse.ScrollBox,browse.ScrollBar=box,bar
browse.CategoryDropdown={GetValue=function() return 2 end}
browse.ActivityDropdown={selectedValues={1}}
local rows,view={}, {Event={OnDataChanged="changed"}}
function view:RegisterCallback(_,fn) self.changed = fn end
function box:GetView() return view end
function box:GetDataProviderSize() return #rows end
function box:EnumerateDataProvider() return ipairs(rows) end
function box:GetElementExtent(i) return rows[i].height end
function box:GetNumPoints() return 1 end
local bottom,offset = 40,0
function box:GetPoint() return "BOTTOMRIGHT",browse,"BOTTOMRIGHT",-22,bottom end
function box:GetHeight() return 423-bottom end
function box:GetDerivedScrollRange()
    local h = 0
    for _,r in ipairs(rows) do h=h+r.height end
    return math.max(0,h-self:GetHeight())
end
function box:SetPoint(_,_,_,_,y)
    bottom = y
    bar:SetShown(self:GetDerivedScrollRange()>0)
    self.scripts.OnSizeChanged()
end
function box:ScrollToOffset(y,instant)
    assert(instant and y <= self:GetDerivedScrollRange())
    offset = y
end
local native = function() error("unexpected native scroll") end
box:SetScript("OnMouseWheel",native)
function box:IsMouseWheelEnabled() return true end
event(nil,"ADDON_LOADED","Blizzard_GroupFinder_VanillaStyle")
flush()
local pager,prev,nextButton,gap=frames[2],frames[3],frames[4],frames[5]
local function fill(count)
    rows = {}
    for i=1,count do
        local header = i==1 or i==6
        rows[i]={height=header and 36 or 72,data={dividerType=header or nil}}
    end
    view.changed()
    flush()
end
fill(13)
assert(pager.text=="Page 1 / 3" and not prev.enabled and not bar.visible)
assert(box:GetHeight()==324)
box.scripts.OnMouseWheel(box,-3)
flush()
assert(offset==324 and pager.text=="Page 2 / 3")
nextButton.scripts.OnClick()
flush()
assert(offset==648 and box:GetHeight()==216 and not nextButton.enabled)
gap.scripts.OnMouseWheel(gap,-1)
assert(offset==648)
fill(0)
fill(13)
assert(offset==648)
fill(9)
assert(pager.text=="Page 2 / 2")
browse.ActivityDropdown.selectedValues={2}
fill(13)
assert(offset==0)
box.scripts.OnMouseWheel(box,-1)
prev.scripts.OnClick()
flush()
assert(offset==0)
fill(2)
assert(not pager.visible and bottom==40 and box.scripts.OnMouseWheel==native)
fill(15)
SlashCmdList.PAGEPLS("off")
flush()
assert(bottom==40 and bar.visible and box.scripts.OnMouseWheel==native)
SlashCmdList.PAGEPLS("on")
flush()
assert(pager.visible and not bar.visible)
print("Late load, scroll, layout, refresh, filter and restore tests passed")

Minimap,GameTooltip=widget(),widget()
function Minimap:GetFrameLevel() return 1 end
function GameTooltip:IsOwned(owner) return self.owner==owner end
function GameTooltip:SetOwner(owner) self.owner=owner end
function GameTooltip:AddLine(line) self.lines=self.lines..line end
function GameTooltip:SetText(text) self.lines=text end
local art=widget()
function art:SetDesaturated(v) self.gray=v end
function art:SetTexture(v) self.path=v end
local create=CreateFrame
function CreateFrame(kind,name,parent)
    assert(kind=="Button" and name=="PagePlsMinimapButton" and parent==Minimap)
    local f=create()
    function f:CreateTexture(_,layer) return layer=="ARTWORK" and art or widget() end
    return f
end
event(nil,"PLAYER_LOGIN")
local button=frames[6]
assert(button and art.path=="Interface\\AddOns\\PagePls\\Icon.tga" and art.gray==false)
button.scripts.OnEnter()
button.scripts.OnClick()
flush()
assert(art.gray and not PagePlsDB.enabled and GameTooltip.lines:find("OFF"))
assert(bar.visible and box.scripts.OnMouseWheel==native)
button.scripts.OnClick()
flush()
assert(not art.gray and pager.visible and GameTooltip.lines:find("ON"))
SlashCmdList.PAGEPLS("off")
assert(art.gray)
button.scripts.OnLeave()
assert(not GameTooltip.visible)
print("Minimap toggle, tooltip and slash command sync passed")
