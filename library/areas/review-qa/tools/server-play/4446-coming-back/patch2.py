import sys
for d in ('/home/user/mp','/home/user/dev'):
    p=d+'/games/clean-a-cat/tools/cloudcheck/ui-shim.luau'
    s=open(p).read()
    if 'UIShim.maps' in s: continue
    old='function methods.GetSortedMap(_, name) return methods.GetDataStore(nil, "m" .. name) end\n'
    assert old in s
    new='''UIShim.maps, UIShim.http = {}, {}
function methods.GetSortedMap(_, name)
	if UIShim.maps[name] then return UIShim.maps[name] end
	local d = {}
	local m
	local function live(k) local e = d[k] if e and e.dies <= env.os.time() then d[k] = nil e = nil end return e end
	m = {
		data = d,
		GetAsync = function(_, k) task.wait(0.05) local e = live(k) if e then return e.v, e.s end return nil end,
		SetAsync = function(_, k, v, exp, s) task.wait(0.05) d[k] = { v = copyArg(v), s = s, dies = env.os.time() + exp } end,
		RemoveAsync = function(_, k) task.wait(0.05) d[k] = nil end,
		UpdateAsync = function(_, k, fn, exp) task.wait(0.05) local e = live(k) local v, s = fn(e and copyArg(e.v), e and e.s) if v == nil then return nil end d[k] = { v = copyArg(v), s = s, dies = env.os.time() + exp } return v, s end,
		GetRangeAsync = function(_, _dir, n, _lo, hi)
			task.wait(0.05)
			local out = {}
			for k in table.clone(d) do local e = live(k) if e and (hi == nil or hi.sortKey == nil or (e.s or 0) < hi.sortKey) then table.insert(out, { key = k, value = copyArg(e.v), sortKey = e.s }) end end
			table.sort(out, function(a, b) return (a.sortKey or 0) < (b.sortKey or 0) end)
			while #out > n do table.remove(out) end
			return out
		end,
	}
	UIShim.maps[name] = m
	return m
end
function methods.GetSecret() return "key" end
function methods.JSONEncode(_, t) return t end
function methods.RequestAsync(_, r) table.insert(UIShim.http, { at = env.os.time(), url = r.Url, body = r.Body }) return UIShim.httpReply and UIShim.httpReply(r) or { Success = true, StatusCode = 200, Body = "{}" } end
'''
    s=s.replace(old,new)
    open(p,'w').write(s)
