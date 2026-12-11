-- Run with: luajit test/run.lua   (from the mod directory)
package.path = "./?.lua;" .. package.path

local lang = assert(loadfile("src/lang.lua"))()
assert(loadfile("src/commands.lua"))(lang)

local pass, fail = 0, 0

local function check (name, cond, extra)
	if cond then pass = pass + 1 else
		fail = fail + 1
		print("FAIL: " .. name .. (extra and (" -> " .. tostring(extra)) or ""))
	end
end

-- mock bot that records calls
local function new_bot ()
	local bot = { log = {}, x = 0, rnd = 1 }
	local function rec (name)
		return function (self, ...)
			local parts = { name }
			for _, a in ipairs({ ... }) do parts[#parts + 1] = tostring(a) end
			self.log[#self.log + 1] = table.concat(parts, " ")
			return true, 0
		end
	end
	for _, n in ipairs({ "move", "turn", "dig", "place", "interact", "craft" }) do bot[n] = rec(n) end
	function bot:transfer (verb, item, stack)
		self.log[#self.log + 1] = verb .. (stack and "_stack " or " ") .. tostring(item)
		return true, 0
	end
	function bot:chat (t) self.log[#self.log + 1] = "chat " .. t return true, 0 end
	function bot:detect (dir, item) return dir == "front" and item == "default:stone" end
	function bot:node (dir) return "air" end
	function bot:contains (item) return item == "a:b" end
	function bot:fits () return true end
	function bot:count () return 7 end
	function bot:coord () return 3 end
	function bot:facing () return "north" end
	function bot:random (n) return n end

	-- events: pending holds { handler, args } to deliver; idle_hook runs when nothing is pending
	bot.pending, bot.idles = {}, 0
	function bot:event_register (ctx, kind, radius, handler)
		self.log[#self.log + 1] = "register " .. kind .. " " .. tostring(radius) .. " " .. handler
		self.registered = (self.registered or 0) + 1
		return true, 0
	end
	function bot:event_count () return self.registered or 0 end
	function bot:event_next () return table.remove(self.pending, 1) end
	function bot:event_idle ()
		self.idles = self.idles + 1
		if self.idle_hook then self.idle_hook(self) end
		return 0.1
	end
	return bot
end

-- the events package, as the mod registers it
do
	local f = assert(io.open("packages/events.cog", "rb"))
	lang.register_package("events", f:read("*a"), {})
	f:close()
end

do
	local f = assert(io.open("packages/pathfind.cog", "rb"))
	lang.register_package("pathfind", f:read("*a"), {})
	f:close()
end

-- run text; returns log string, error message
local function run (text, opts)
	local unit, err = lang.compile_text(text)
	if not unit then return nil, err end

	local bot = new_bot()
	if (opts or {}).setup then opts.setup(bot) end
	local yields = 0
	local ctx = lang.new_ctx({ bot = bot, budget = (opts or {}).budget,
		yield = function () yields = yields + 1 end })
	ctx.alias = function (s) return s end

	local ok, e = pcall(lang.run, unit, ctx)
	if not ok then
		if type(e) == "table" and e.stop then return table.concat(bot.log, ";"), nil, yields end
		return table.concat(bot.log, ";"), lang.format_error(e), yields
	end
	return table.concat(bot.log, ";"), nil, yields
end

local function expect (name, text, want, opts)
	local log, err = run(text, opts)
	check(name, log == want and not err, "got " .. tostring(log) .. " / " .. tostring(err))
end

local function expect_err (name, text, pattern)
	local log, err = run(text)
	check(name, err and err:find(pattern), tostring(err))
end

-- basics
expect("move/turn", "move forward\nturn left\ndig front_up", "move forward;turn left;dig front_up")
expect("forward alias", "dig forward_down", "dig front_down")
expect("place item", "place front default:stone", "place front default:stone")
expect("place bare", "place front", "place front")
expect("pull bare", "pull", "pull nil")
expect("pull stack", "pull_stack a:b", "pull_stack a:b")

-- variables and arithmetic
expect("set/add", "set x = 2\nadd x 3\nchat x", "chat 5")
expect("precedence", "set x = 2 + 3 * 4\nchat x", "chat 14")
expect("parens", "set x = (2 + 3) * 4\nchat x", "chat 20")
expect("string concat", 'set s = "a" + 1\nchat s', "chat a1")
expect("join", 'set s = "ab"\njoin s "cd"\nchat s', "chat abcd")
expect("division", "set x = 7 / 2\nchat x", "chat 3.5")
expect("mod", "set x = 7 % 4\nchat x", "chat 3")
expect("mod cmd", "set x = 7\nmod x 4\nchat x", "chat 3")

-- control flow
expect("if true", "if 1 < 2\n  chat \"y\"\nelse\n  chat \"n\"", "chat y")
expect("if else", "if 2 < 1\n  chat \"y\"\nelse\n  chat \"n\"", "chat n")
expect("else if", "set v = 2\nif v = 1\n  chat \"one\"\nelse if v = 2\n  chat \"two\"\nelse\n  chat \"many\"", "chat two")
expect("repeat", "repeat 3\n  move forward", "move forward;move forward;move forward")
expect("loop counter", "loop counter < 3\n  chat counter", "chat 0;chat 1;chat 2")
expect("loop var", "set i = 0\nloop i < 3\n  chat i\n  add i 1", "chat 0;chat 1;chat 2")
expect("repeat counter", "repeat 3\n  chat counter", "chat 0;chat 1;chat 2")
expect("break", "repeat 10\n  if counter = 2\n    break\n  chat counter", "chat 0;chat 1")
expect("continue", "repeat 4\n  if even counter\n    continue\n  chat counter", "chat 1;chat 3")
expect("forever+break", "forever\n  chat \"x\"\n  break", "chat x")
expect("nested loops", "repeat 2\n  repeat 2\n    move forward", "move forward;move forward;move forward;move forward")
expect("and/or/not", "if not 0 and (1 or 0)\n  chat \"ok\"", "chat ok")
expect("compare strings", 'if "a" != "b"\n  chat "ne"', "chat ne")
expect("matches", 'if "hello" matches "^he"\n  chat "m"', "chat m")

-- queries
expect("detect", "if detect front default:stone\n  dig front", "dig front")
expect("detect none", "if detect back\n  dig back", "")
expect("count", "set n = count a:b\nchat n", "chat 7")
expect("contains", "if contains a:b\n  chat \"has\"", "chat has")
expect("even/odd", "if odd 3 and even 4\n  chat \"eo\"", "chat eo")
expect("stop", "chat \"a\"\nstop\nchat \"b\"", "chat a")
expect("random", "set r = random 6\nchat r", "chat 6")

-- functions
expect("fn basic", "fn go n\n  repeat n\n    move forward\ncall go 2", "move forward;move forward")
expect("fn return", "fn double v\n  return v * 2\nset r = call double 4\nchat r", "chat 8")
expect("fn nested call", "fn a\n  move up\nfn b\n  call a\n  call a\ncall b", "move up;move up")
expect("fn recursion", "fn down n\n  if n > 0\n    move down\n    call down (n - 1)\ncall down 3", "move down;move down;move down")
expect("fn expr arg", "fn add2 a b\n  return a + b\nchat call add2 2 3", "chat 5")
expect("fn local scope", "set x = 1\nfn f\n  set x = 5\n  set y = 9\ncall f\nchat x", "chat 5")
expect("fn params shadow", "set a = 1\nfn f a\n  set a = 9\ncall f 2\nchat a", "chat 1")
expect("return in loop", "fn f\n  repeat 5\n    if counter = 1\n      return counter\n  return 99\nchat call f", "chat 1")
expect("return top", "chat \"a\"\nreturn\nchat \"b\"", "chat a")
expect("comment", "# hi\nmove up\n  # indented comment\nmove down", "move up;move down")
expect("blank lines", "move up\n\n\nmove down", "move up;move down")

-- packages
lang.register_package("util", "fn twice\n  move up\n  move up\nfn go n\n  repeat n\n    call twice\n")
lang.register_package("deep", "use util\nfn four\n  call twice\n  call twice\n")
expect("pkg qualified", "call util.twice", "move up;move up")
expect("pkg use", "use util\ncall go 1", "move up;move up")
expect("pkg depends", "use deep\ncall four", "move up;move up;move up;move up")
expect("pkg expr", "use util\nrepeat 1\n  call twice", "move up;move up")

-- errors
expect_err("unknown cmd", "frobnicate", "unknown command")
expect_err("bad dir", "dig sideways", "not a valid direction")
expect_err("dir missing", "dig", "needs a direction")
expect_err("extra token", "move forward now", "unexpected 'now'")
expect_err("unset var", "chat zzz", "has no value")
expect_err("else orphan", "else", "without")
expect_err("break outside", "break", "outside a loop")
expect_err("bad indent", "move up\n    move down", "unexpected indent")
expect_err("unknown fn", "call nope", "unknown function")
expect_err("unknown pkg", "use nope", "unknown package")
expect_err("fn nested", "if 1\n  fn f\n    move up", "top level")
expect_err("fn dup", "fn f\n  stop\nfn f\n  stop", "twice")
expect_err("call without keyword", "fn f\n  stop\nf", "use 'call f'")
expect("last arg expr", "fn f a\n  chat a\ncall f 1 + 1", "chat 2")
expect_err("var is command", "set count = 1", "variable name")
expect_err("div zero", "set x = 1 / 0", "divide by zero")
expect_err("arith text", 'set x = "a" * 2', "needs numbers")
expect_err("deep recursion", "fn f\n  call f\ncall f", "too deep")
expect_err("action as value", "set x = move", "is an action")
expect_err("error line", "move up\nmove up\nset q = 1 / 0", "line 3")

-- yielding keeps long loops responsive
do
	local _, err, yields = run("repeat 1000\n  set a = 1", { budget = 50 })
	check("budget yields", not err and yields >= 20, tostring(yields))
end

-- events
do
	local prog = "use events\n"
		.. "fn on_chat player msg\n  chat msg\n  chat player\n  call events.leave\n"
		.. "call events.register_chat \"on_chat\"\n"
		.. "call events.process\n"
		.. "chat \"after\""
	local log, err = run(prog, { setup = function (b)
		b.pending = { { handler = "on_chat", args = { "bob", "hi" } } }
	end })
	check("event handler runs, leave ends process", log == "register chat 0 on_chat;chat hi;chat bob;chat after" and not err,
		tostring(log) .. " / " .. tostring(err))

	-- idle: process yields until something arrives
	local log2, err2, yields = run(prog, { setup = function (b)
		b.idle_hook = function (self)
			if self.idles == 3 then
				self.pending = { { handler = "on_chat", args = { "amy", "yo" } } }
			end
		end
	end })
	check("process waits when idle", log2 == "register chat 0 on_chat;chat yo;chat amy;chat after" and yields == 3,
		tostring(log2) .. " / " .. tostring(err2) .. " / " .. tostring(yields))

	-- more parameters than the event carries are empty, extra event values are dropped
	local log3 = run("use events\nfn h a b c\n  chat length c\n  call events.leave\n"
		.. "call events.register_bot \"h\"\ncall events.process", { setup = function (b)
		b.pending = { { handler = "h", args = { "x", "y", "z", "dropped" } } }
	end })
	check("handler gets the event arguments", log3 == "register bot 0 h;chat 1", tostring(log3))

	-- radius goes through
	local log4 = run("use events\nfn h a\n  stop\ncall events.register_entities 4 \"h\"")
	check("register_entities passes radius", log4 == "register entities 4 h", tostring(log4))
	local log5 = run("use events\nfn h a\n  stop\ncall events.register \"items\" 2 \"h\"")
	check("generic register", log5 == "register items 2 h", tostring(log5))
	local log6 = run("use events\nfn h tick missed\n  stop\ncall events.register_timer 25 \"h\"")
	check("register_timer passes the tenths", log6 == "register timer 25 h", tostring(log6))
	local log7 = run("use events\nfn h a\n  stop\ncall events.register \"timer\" 300 \"h\"")
	check("generic register timer", log7 == "register timer 300 h", tostring(log7))

	-- the README's timer example compiles and hands out ticks
	local log8, err8 = run("use events\nfn on_timer tick\n  pull\n  if tick % 10 = 0\n    chat \"still sorting\"\n"
		.. "fn on_chat player message\n  if message matches \"stop\"\n    call events.leave\n"
		.. "call events.register_timer 60 \"on_timer\"\ncall events.register_chat \"on_chat\"\ncall events.process",
		{ setup = function (b)
			b.pending = { { handler = "on_timer", args = { 9, 0 } }, { handler = "on_timer", args = { 10, 0 } },
				{ handler = "on_chat", args = { "amy", "stop" } } }
		end })
	check("timer example", log8 == "register timer 60 on_timer;register chat 0 on_chat;pull nil;pull nil;chat still sorting" and not err8,
		tostring(log8) .. " / " .. tostring(err8))

	expect_err("process needs a registration", "use events\ncall events.process", "nothing to process")

	-- handlers found by name
	local unit = lang.compile_text("use events\nfn h\n  stop")
	check("find_fn own", lang.find_fn(unit, "h") ~= nil)
	check("find_fn package", lang.find_fn(unit, "events.leave") ~= nil)
	check("find_fn used package", lang.find_fn(unit, "leave") ~= nil)
	check("find_fn unknown", lang.find_fn(unit, "nope") == nil)
end

-- punch, entity and pathfinding reach the bot
do
	local function setup (steps_to_go, fail_at)
		return function (b)
			function b:punch (dir, item) self.log[#self.log + 1] = "punch " .. dir .. " " .. tostring(item) return true, 0 end
			function b:entity_at (dir) return dir == "front" and "mobs:zombie" or "" end
			function b:path_plan (ctx, x, y, z)
				self.log[#self.log + 1] = "plan " .. x .. " " .. y .. " " .. z
				self.left = steps_to_go
				return steps_to_go
			end
			function b:path_plan_entity (ctx, name)
				self.log[#self.log + 1] = "plan_entity " .. name
				self.left = steps_to_go
				return steps_to_go
			end
			function b:path_step (ctx)
				if self.left == fail_at then self.left = -1 return -1 end
				self.left = self.left - 1
				self.log[#self.log + 1] = "step " .. self.left
				return self.left
			end
			function b:path_left () return self.left or -1 end
			function b:path_cancel () self.log[#self.log + 1] = "cancel" end
		end
	end

	local log = run('punch front\npunch back_up "a:sword"\nif entity front = "mobs:zombie"\n  chat "zombie"',
		{ setup = setup(0) })
	check("punch and entity", log == "punch front nil;punch back_up a:sword;chat zombie", tostring(log))

	local g = run('use pathfind\nset r = call pathfind.goto 1 2 3\nchat r', { setup = setup(3) })
	check("goto walks the whole path", g == "plan 1 2 3;step 2;step 1;step 0;chat 0", tostring(g))

	local f = run('use pathfind\nset r = call pathfind.goto 1 2 3\nchat r', { setup = setup(3, 2) })
	check("goto reports a failure", f == "plan 1 2 3;step 2;chat -1", tostring(f))

	local u = run('use pathfind\nset r = call pathfind.goto_entity "mobs:zombie"\nchat r', { setup = setup(-1) })
	check("goto_entity unreachable", u == "plan_entity mobs:zombie;chat -1", tostring(u))

	local m = run('use pathfind\nset n = call pathfind.start 0 0 0\nset t = call pathfind.step\nchat n\nchat t\nchat call pathfind.left\ncall pathfind.cancel',
		{ setup = setup(2) })
	check("start, step, left, cancel", m == "plan 0 0 0;step 1;chat 2;chat 1;chat 1;cancel", tostring(m))
end

-- machine readings and switching reach the bot
do
	local log = run('chat machine_state front\nchat machine_level up\nchat network_level back\nchat node_timer down\nchat node_stock front "a:b"\nchat height_limit\nmachine_switch front "off"\nmachine_switch front true',
		{ setup = function (b)
			function b:machine_state (d) return d == "front" and "on" or "" end
			function b:machine_reading (d, key) return key .. ":" .. d end
			function b:node_timer (d) return 4 end
			function b:node_stock (d, item) return item == "a:b" and 12 or 0 end
			function b:height_limit () return 3 end
			function b:machine_switch (d, on) self.log[#self.log + 1] = "switch " .. d .. " " .. tostring(on) return true, 0 end
		end })
	check("machine queries and switch", log == "chat on;chat level:up;chat network_level:back;chat 4;chat 12;chat 3;switch front false;switch front true", tostring(log))
	expect_err("machine_switch needs on or off", 'machine_switch front "maybe"', "needs on or off")
end

-- chat commands reach the bot
do
	local log = run("say \"hi\"\nwhisper \"bob\" \"psst\"\ntell_bot \"scout\" \"go\"\ntell_bots \"all\"", { setup = function (b)
		function b:say (t) self.log[#self.log + 1] = "say " .. t return true, 0 end
		function b:whisper (p, t) self.log[#self.log + 1] = "whisper " .. p .. " " .. t return true, 0 end
		function b:tell_bot (n, t) self.log[#self.log + 1] = "tell_bot " .. n .. " " .. t return true, 0 end
		function b:tell_bots (t) self.log[#self.log + 1] = "tell_bots " .. t return true, 0 end
	end })
	check("say/whisper/tell_bot", log == "say hi;whisper bob psst;tell_bot scout go;tell_bots all", tostring(log))

	local q = run("if listeners > 1\n  chat listener 2", { setup = function (b)
		function b:listeners () return { "a/x", "a/y" } end
	end })
	check("listeners queries", q == "chat a/y", tostring(q))
end

-- the PNG reader behind the viewscreen's node colours (expected values from PIL)
do
	local png = assert(loadfile("src/png.lua"))()
	local want = {
		["gray.png"] = { 130, 130, 130 }, ["pal2bit.png"] = { 128, 121, 132 }, ["rgb.png"] = { 137, 123, 126 },
		["rgb_key.png"] = { 125, 134, 136 },   -- one colour is transparent (tRNS)
		["rgba.png"] = { 134, 138, 130 },      -- some pixels are transparent
		["strip.png"] = { 124, 125, 130 },     -- an animated strip: the first frame
	}
	for file, rgb in pairs(want) do
		local f = assert(io.open("test/fixtures/" .. file, "rb"))
		local data = f:read("*a")
		f:close()
		local r, g, b = png.average(data)
		check("png average " .. file, r == rgb[1] and g == rgb[2] and b == rgb[3],
			tostring(r) .. "," .. tostring(g) .. "," .. tostring(b))
	end
	check("png: not a png", png.average("hello") == nil)
	local f = assert(io.open("test/fixtures/rgb.png", "rb"))
	local data = f:read("*a")
	f:close()
	check("png: too big is skipped", png.average(data, 10) == nil)
end

-- the timer event itself (src/events.lua with a stand-in for the engine)
do
	local clock = 0
	local stub = function () end
	_G.core = {
		get_us_time = function () return clock * 1e6 end,
		register_globalstep = stub, register_on_chat_message = stub, register_on_chatcommand = stub,
		register_on_newplayer = stub, register_on_joinplayer = stub, register_on_leaveplayer = stub,
		get_meta = function () return { get_string = function () return "" end, get_int = function () return 0 end } end,
		check_player_privs = function () return true end,
	}
	local Bot = {}
	local cw = { lang = lang, Bot = Bot, S = function (t) return t end, running = {},
		settings = { tick = 0.1, chat_limit = 5, chat_window = 10, chatcommand_hidden = "", chatcommand_priv = "",
			event_max_radius = 6, event_max_interval = 3, event_timer_min = 1 } }
	assert(loadfile("src/events.lua"))(cw)

	local unit = lang.compile_text("fn h tick missed\n  stop")
	local bot = setmetatable({ pos = { x = 0, y = 0, z = 0 } }, { __index = Bot })
	local function new_ctx () return { unit = unit, bot = bot } end

	local function fails (seconds)
		local ok = pcall(Bot.event_register, bot, new_ctx(), "timer", seconds, "h")
		return not ok
	end
	check("timer: too short", fails(5))
	check("timer: zero", fails(0))
	check("timer: not a number", fails("soon"))
	check("timer: over a day", fails(864001))
	check("timer: one second (10 tenths) is fine", not fails(10))
	check("timer: unknown handler", pcall(Bot.event_register, bot, new_ctx(), "timer", 50, "nope") == false)

	local ctx = new_ctx()
	clock = 100
	Bot.event_register(bot, ctx, "timer", 50, "h")
	check("timer: nothing before the first interval", Bot.event_next(bot, ctx) == nil)
	check("timer: idle wakes no later than a tick", Bot.event_idle(bot, ctx) == 0.1)
	clock = 104.97
	check("timer: idle wakes for the tick", math.abs(Bot.event_idle(bot, ctx) - 0.03) < 1e-6, Bot.event_idle(bot, ctx))
	clock = 105
	local ev = Bot.event_next(bot, ctx)
	check("timer: first tick", ev and ev.handler == "h" and ev.args[1] == 1 and ev.args[2] == 0,
		ev and (ev.args[1] .. "," .. ev.args[2]))
	check("timer: once per beat", Bot.event_next(bot, ctx) == nil)
	clock = 110.2
	ev = Bot.event_next(bot, ctx)
	check("timer: second tick", ev and ev.args[1] == 2 and ev.args[2] == 0)

	-- a long handler: 3 beats (115, 120, 125) go by, then one tick, the rest missed
	clock = 127
	ev = Bot.event_next(bot, ctx)
	check("timer: late tick counts missed", ev and ev.args[1] == 3 and ev.args[2] == 2,
		ev and (ev.args[1] .. "," .. ev.args[2]))
	-- and it keeps its beat: next at 130, not 132
	clock = 129.9
	check("timer: keeps its beat (early)", Bot.event_next(bot, ctx) == nil)
	clock = 130
	ev = Bot.event_next(bot, ctx)
	check("timer: keeps its beat", ev and ev.args[1] == 4 and ev.args[2] == 0)

	-- one tick at most waits in the queue: other events are handled first
	local q = ctx.events.queue
	q[1] = { kind = "chat", handler = "h", args = { "a" } }
	q[2] = { kind = "chat", handler = "h", args = { "b" } }
	clock = 135
	ev = Bot.event_next(bot, ctx)            -- chat a; tick 5 queued behind chat b
	check("timer: other events first", ev and ev.args[1] == "a" and #q == 2 and q[2].kind == "timer")
	clock = 140
	ev = Bot.event_next(bot, ctx)            -- chat b; the 140 beat finds tick 5 still waiting
	local waiting = 0
	for _, e in ipairs(q) do if e.kind == "timer" then waiting = waiting + 1 end end
	check("timer: one in the queue at most", ev and ev.args[1] == "b" and waiting == 1, waiting)
	clock = 145
	ev = Bot.event_next(bot, ctx)            -- tick 5; the 145 beat is skipped too
	check("timer: the waiting tick", ev and ev.kind == "timer" and ev.args[1] == 5 and ev.args[2] == 0)
	clock = 150
	ev = Bot.event_next(bot, ctx)
	check("timer: skipped while one waited", ev and ev.args[1] == 6 and ev.args[2] == 2,
		ev and (ev.args[1] .. "," .. ev.args[2]))

	-- registering again restarts the count
	clock = 200
	Bot.event_register(bot, ctx, "timer", 20, "h")
	ctx.events.queue = {}
	clock = 202
	ev = Bot.event_next(bot, ctx)
	check("timer: registering again starts at 1", ev and ev.args[1] == 1 and ev.args[2] == 0)

	_G.core = nil
end

-- round trip
do
	local text = "fn f a\n  if a > 1\n    move up\n  else\n    move down\ncall f 2"
	local out = lang.to_text(lang.parse_text(text))
	check("text round trip", out == text, out)
	local t2 = lang.to_text(lang.parse_text("\tmove up\n"))
	check("tab indent", t2 == "  move up", t2)
end

print(string.format("%d passed, %d failed", pass, fail))
os.exit(fail == 0 and 0 or 1)
