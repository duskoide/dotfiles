-- nvim --headless -u NONE -l home-manager/config/noctalia-plugins/screen-rotate/tests/widget.lua
local root = "home-manager/config/noctalia-plugins/screen-rotate/"
local captured, pending, args, notices = {}, nil, nil, {}
local accepted = true
local host = {
    setUpdateInterval = function(n) captured.interval = n end,
    runAsync = function(argv, cb) args, pending = argv, cb; return accepted end,
    notify = function(title, body) table.insert(notices, {title, body}) end,
    json = { decode = function(s) local ok,v=pcall(vim.json.decode,s);if ok then return v end end },
}
local bar = {}
for _, field in ipairs({"Text", "Tooltip", "Glyph", "Color", "GlyphColor"}) do
    bar["set" .. field] = function(value) captured[field] = value end
end
local function outputs(t) return '{"eDP-1":{"logical":{"transform":"' .. t .. '"}}}' end
local env = setmetatable({noctalia=host,barWidget=bar},{__index=_G})
setfenv(assert(loadfile(root.."widget.luau")),env)()
assert(captured.Text=="Rotate !")
env.update(); assert(captured.interval==5000)
assert(vim.deep_equal(args,{"niri","msg","--json","outputs"}))
pending({stdout=outputs("Normal"),exitCode=0})
assert(captured.Text=="Landscape" and captured.Glyph=="device-laptop")
env.onClick(); assert(captured.Text=="Rotate …")
assert(vim.deep_equal(args,{"niri","msg","output","eDP-1","transform","90"}))
local cb=pending; env.onClick(); assert(pending==cb) -- no overlapping commands
pending({exitCode=0}); assert(args[3]=="--json") -- re-reads real state
pending({stdout=outputs("90"),exitCode=0})
assert(captured.Text=="Portrait" and captured.Color=="primary")
env.onClick(); assert(args[6]=="normal"); pending({exitCode=0}); pending({stdout=outputs("Normal"),exitCode=0})
assert(captured.Text=="Landscape")
env.onIpc("portrait"); assert(args[6]=="90"); pending({exitCode=1,stderr="bad"})
assert(captured.Text=="Rotate !" and #notices==1)
env.update(); pending({stdout=outputs("270"),exitCode=0}); assert(captured.Text=="Portrait")
env.update(); pending({stdout=outputs("180"),exitCode=0}); assert(captured.Text=="Rotated 180")
env.update(); pending({stdout=outputs("Flipped90"),exitCode=0}); assert(captured.Text=="Rotated flipped90")
env.update(); pending({stdout='{"HDMI-A-1":{}}',exitCode=0}); assert(captured.Text=="Rotate !")
env.update(); pending({stdout="garbage",exitCode=1}); assert(captured.Text=="Rotate !")
assert(#notices==1) -- background polls never notify
accepted=false; env.onClick(); assert(captured.Text=="Rotate !" and #notices==2)
print("PASS: status, toggle both ways, IPC, busy guard, error handling")
