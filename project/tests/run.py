"""Run real Lua 5.1 core checks and mocked Roblox entry-point smoke checks.

No external Python packages. --lua-dll selects an existing Lua 5.1 runtime.
This does not render UI or execute Delta/Roblox.
"""
from pathlib import Path
import argparse
import ctypes
import hashlib
import json
import zlib
from datetime import datetime, timezone

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--lua-dll', default=r'C:\Program Files\obs-studio\bin\64bit\lua51.dll')
args = parser.parse_args()
if not Path(args.lua_dll).is_file():
    parser.error('Supply an installed Lua 5.1 DLL with --lua-dll')
lua = ctypes.CDLL(args.lua_dll)
lua.luaL_newstate.restype = ctypes.c_void_p
lua.luaL_openlibs.argtypes = [ctypes.c_void_p]
lua.luaL_loadbuffer.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_size_t, ctypes.c_char_p]
lua.luaL_loadbuffer.restype = ctypes.c_int
lua.lua_pcall.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int]
lua.lua_pcall.restype = ctypes.c_int
lua.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(ctypes.c_size_t)]
lua.lua_tolstring.restype = ctypes.c_void_p
lua.lua_close.argtypes = [ctypes.c_void_p]
lua.lua_getfield.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_char_p]
lua.lua_tonumber.argtypes = [ctypes.c_void_p, ctypes.c_int]
lua.lua_tonumber.restype = ctypes.c_double

def execute(source, name, compile_only=False, count_result=False):
    state = lua.luaL_newstate()
    if not state:
        raise RuntimeError('Lua state allocation failed')
    try:
        lua.luaL_openlibs(state)
        raw = source.encode('utf-8')
        result = lua.luaL_loadbuffer(state, raw, len(raw), name.encode('utf-8'))
        if result == 0 and not compile_only:
            result = lua.lua_pcall(state, 0, 0, 0)
        if result != 0:
            length = ctypes.c_size_t()
            pointer = lua.lua_tolstring(state, -1, ctypes.byref(length))
            raise RuntimeError(ctypes.string_at(pointer, length.value).decode('utf-8', errors='replace'))
        if count_result:
            lua.lua_getfield(state, -10002, b'ZG_CHECKS')
            return int(lua.lua_tonumber(state, -1))
    finally:
        lua.lua_close(state)

def module(name):
    return '(function()\n' + (ROOT / name).read_text(encoding='utf-8') + '\nend)()'

bundle = (ROOT.parent / 'zerogravity-ui.lua').read_text(encoding='utf-8')
execute(bundle, 'zerogravity-bundle-syntax', compile_only=True)
print('Bundle syntax accepted by Lua 5.1 (Luau runtime unverified).')
core_checks = execute('local Core = ' + module('core.lua') + '\nlocal test = ' + module('tests/core.spec.lua') + '\nZG_CHECKS = test(Core)', 'core-regressions', count_result=True)
assert ']====]' not in bundle
smoke = '''
local checks = 0
local function check(value, message) assert(value, message); checks = checks + 1 end
local boot = assert(loadstring(BUNDLE))
local previous
for index = 1, 10 do
    local session = boot()
    check(mock.heartbeat:Count() == 1, "Re-execution must leave one heartbeat connection")
    check(#mock.gui:GetChildren() == 2, "Re-execution must leave one UI root and one progress root")
    if previous then check(previous.runtime.core.destroyed, "Previous runtime must be closed") end
    mock.advance(2)
    check(session.runtime.snapshot.levelCandidate == 35, "Runtime must read level candidate")
    check(session.runtime.snapshot.seaCandidate == 1, "Runtime must map imported Sea identifier")
    check(session.runtime.snapshot.targetVerified == false, "Mock must not mark target verified")
    previous = session
end
local runtime = previous.runtime
local ok = runtime:scan()
check(ok, "Discovery must start in target game")
for _ = 1, 10 do mock.advance(0.1) end
check(#runtime.candidates == 5 and runtime.candidates[2].name == "SilverChest", "Discovery must report targeted candidates without mesh noise")
check(not runtime.core.tasks.discovery, "Discovery must finish")
mock.findButton(previous.gui, "Settings").Activated:Fire()
mock.findButton(previous.gui, "Lưu ngay").Activated:Fire()
check(runtime.core.dirty == false, "Unsupported file save must fail without repeated autosave")
mock.findButton(previous.gui, "Stop All").Activated:Fire()
check(runtime.core:count() == 0 and not runtime.core.config.monitor, "Stop All must stop real tasks and preference")
mock.advance(2)
check(runtime.core:count() == 0, "Stopped tasks must stay stopped")
mock.findButton(previous.gui, "Đặt lại").Activated:Fire()
check(runtime.core.config.monitor and runtime.core:count() == 1, "Reset must restore monitor once")
mock.findButton(previous.gui, "Diagnostics").Activated:Fire()
mock.findButton(previous.gui, "Tạo và chép báo cáo").Activated:Fire()
check(runtime.lastExport ~= "", "Export must work without clipboard API")
local originalSample = runtime.sample
runtime.sample = function() error("UI_CALLBACK_FIXTURE") end
mock.findButton(previous.gui, "Làm mới").Activated:Fire()
check(previous.boot.failed and previous.boot.text.Text:find("UI_CALLBACK_FIXTURE", 1, true), "UI callback errors must remain visible")
runtime.sample = originalSample
mock.player.CharacterRemoving:Fire()
check(mock.player.CharacterAdded:Count() == 1, "Character listeners must not accumulate")
previous.gui:Destroy()
check(runtime.core.destroyed and mock.heartbeat:Count() == 0, "Close must release heartbeat and runtime")
check(mock.player.CharacterAdded:Count() == 0 and mock.player.CharacterRemoving:Count() == 0, "Close must release player listeners")
check(#mock.gui:GetChildren() == 0, "Close must also remove progress UI")
local getService = game.GetService
game.GetService = function(self, name)
    if name == "HttpService" then error("LOAD_RUNTIME_FIXTURE") end
    return getService(self, name)
end
check(boot() == nil, "Module initialization failure must be caught")
game.GetService = getService
local failureGui = mock.gui:FindFirstChild("ZerogravityBoot")
check(failureGui ~= nil, "Module failure must retain visible diagnostic UI")
local failureText = failureGui:GetChildren()[1]:GetChildren()[1].Text
check(failureText:find("ERROR @ LOAD_RUNTIME", 1, true) and failureText:find("LOAD_RUNTIME_FIXTURE", 1, true), "Failure must identify module stage and exception")
failureGui:Destroy()
local newInstance = Instance.new
Instance.new = function(class)
    if class == "UIStroke" then error("UI_CREATE_FIXTURE") end
    return newInstance(class)
end
check(boot() == nil, "UI construction failure must be caught")
Instance.new = newInstance
failureGui = mock.gui:FindFirstChild("ZerogravityBoot")
check(failureGui ~= nil and not mock.gui:FindFirstChild("ZerogravityHub"), "Failed partial UI must be cleaned while keeping error banner")
failureText = failureGui:GetChildren()[1]:GetChildren()[1].Text
check(failureText:find("ERROR @ UI_CREATE", 1, true) and failureText:find("UI_CREATE_FIXTURE", 1, true), "UI construction stage must be reported")
check(mock.heartbeat:Count() == 0, "Failed startup must not retain heartbeat")
failureGui:Destroy()
print("Mocked Roblox entry-point checks passed: " .. checks)
ZG_CHECKS = checks
'''
entry_checks = execute('local mock = ' + module('tests/roblox_mock.lua') + '\nlocal BUNDLE = [====[' + bundle + ']====]\n' + smoke, 'mock-client-smoke', count_result=True)
world_checks = execute('local mock = ' + module('tests/roblox_mock.lua') + '\nlocal session = assert(loadstring([====[' + bundle + ']====]))()\nlocal test = ' + module('tests/world.spec.lua') + '\nZG_CHECKS = test(session, mock)', 'world-esp-behavior', count_result=True)
farm_checks = execute('local mock = ' + module('tests/roblox_mock.lua') + '\nlocal Profile = ' + module('profile.lua') + '\nlocal Farm = ' + module('farm.lua') + '\nlocal boot = assert(loadstring([====[' + bundle + ']====]))\nlocal test = ' + module('tests/farm.spec.lua') + '\nZG_CHECKS = test(boot,mock,Farm)', 'farm-behavior', count_result=True)
probe = (ROOT.parent / 'zerogravity-smoke.lua').read_text(encoding='utf-8')
execute(probe, 'standalone-probe-syntax', compile_only=True)
execute('local mock = ' + module('tests/roblox_mock.lua') + '\n' + probe + '''
local gui = assert(mock.gui:FindFirstChild("ZGSmoke"), "Probe must create visible root")
local button = gui:GetChildren()[1]
assert(button.Text:find("EXECUTE OK", 1, true), "Probe must show success text")
button.Activated:Fire()
assert(not mock.gui:FindFirstChild("ZGSmoke"), "Probe must close on tap")
print("Standalone probe checks passed: 3")
''', 'standalone-probe-smoke')

diagnostic = (ROOT.parent / 'zerogravity-diagnostic.lua').read_text(encoding='utf-8')
execute(diagnostic, 'diagnostic-syntax', compile_only=True)
diagnostic_spec = r"""
local count = 0
local function check(value, message) assert(value, message); count = count + 1 end
check(diag.output.Text:find("DIAGNOSTIC READY", 1, true), "Harness must start visibly")
diag.run.Activated:Fire()
check(diag.output.Text:find("trống", 1, true), "Empty input must be diagnosed")
diag.input.Text = BUNDLE:sub(1, 400)
diag.run.Activated:Fire()
check(diag.output.Text:find("chưa khớp", 1, true), "Truncated paste must be diagnosed")
diag.import.Activated:Fire()
check(diag.output.Text:find("Không có API", 1, true), "Missing clipboard API must have a visible fallback")
getclipboard = function() return BUNDLE end
diag.import.Activated:Fire()
check(diag.input.Text == BUNDLE, "Clipboard import must retain complete source")
getclipboard = function() error("CLIPBOARD_FIXTURE") end
diag.import.Activated:Fire()
check(diag.output.Text:find("CLIPBOARD_FIXTURE", 1, true), "Clipboard failure must remain visible")
local compiler = loadstring
loadstring = nil
diag.run.Activated:Fire()
check(diag.output.Text:find("loadstring", 1, true), "Missing compiler must be reported")
loadstring = compiler
diag.input.Text = string.char(239,187,191) .. BUNDLE:gsub("\n", "\r\n") .. "   \n"
diag.run.Activated:Fire()
check(diag.output.Text:find("RUN OK", 1, true), "Normalized complete source must compile and run")
local hub = mock.gui:FindFirstChild("ZerogravityHub")
check(hub ~= nil, "Dynamic compilation must launch the actual hub")
diag.close.Activated:Fire()
check(not mock.gui:FindFirstChild("ZGDiagnostic"), "Harness must close independently")
check(mock.gui:FindFirstChild("ZerogravityHub") ~= nil, "Closing diagnostic must retain running hub")
hub:Destroy()
check(mock.heartbeat:Count() == 0, "Dynamically loaded hub must clean its heartbeat")
print("Diagnostic interaction checks passed: " .. count)
ZG_CHECKS = count
"""
diagnostic_checks = execute('local mock = ' + module('tests/roblox_mock.lua') + '\nlocal BUNDLE = [====[' + bundle + ']====]\nlocal diag = (function()\n' + diagnostic + '\nend)()\n' + diagnostic_spec, 'diagnostic-smoke', count_result=True)
for fixture, expected in [
    ('local =', 'COMPILE ERROR'),
    ('error("DIAGNOSTIC_RUNTIME_FIXTURE")', 'RUNTIME ERROR'),
    ('return nil', 'Hub đã dừng'),
]:
    raw = (fixture + '\n').encode('utf-8')
    source = (ROOT / 'diagnostic.lua').read_text(encoding='utf-8').replace('__EXPECTED_BYTES__', str(len(raw))).replace('__EXPECTED_CHECKSUM__', str(zlib.adler32(raw)))
    script = 'local mock = ' + module('tests/roblox_mock.lua') + '\nlocal diag = (function()\n' + source + '\nend)()\n'
    script += 'diag.input.Text = ' + json.dumps(fixture, ensure_ascii=False) + '\ndiag.run.Activated:Fire()\n'
    script += 'assert(diag.output.Text:find(' + json.dumps(expected, ensure_ascii=False) + ',1,true), "Failure must be reported on screen")\n'
    execute(script, 'diagnostic-failure-fixture')
    diagnostic_checks += 1

result = {
    'checkedAtUtc': datetime.now(timezone.utc).isoformat(),
    'bundleSha256': hashlib.sha256((ROOT.parent / 'zerogravity-ui.lua').read_bytes()).hexdigest(),
    'diagnosticSha256': hashlib.sha256((ROOT.parent / 'zerogravity-diagnostic.lua').read_bytes()).hexdigest(),
    'syntaxRuntime': 'Installed OBS Lua 5.1 DLL',
    'coreChecks': core_checks, 'mockClientChecks': entry_checks, 'worldChecks': world_checks, 'farmChecks': farm_checks,
    'standaloneProbeChecks': 3, 'diagnosticChecks': diagnostic_checks,
    'luauRuntimeVerified': False, 'deltaRuntimeVerified': False,
    'renderingVerified': False,
}
(ROOT.parent / 'zerogravity-test-results.json').write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
print('Target rendering, networking, persistence APIs and Delta execution remain unverified.')
