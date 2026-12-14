# BetterUNC Check Environment TODO

Audit of `BetterUNCCheckEnv.lua` against UNC, debUNC and BetterUNC. Updated 2026-12-12.

## Suite model

- `test(name, aliases, callback, alsoDebunc)` - UNC base test. Counted for UNC and BetterUNC, and for debUNC only when `alsoDebunc` is true.
- `btest` - betterUNC only.
- `debtest` - debUNC (and betterUNC).

Rule: merge debUNC's assertions into the body first, then set the flag. Never relabel a test whose body does not check debUNC's requirements; that inflates the debUNC score. `btest` stays for betterUNC-only tests.

## Numbers

- UNC: 106 tests, all present.
- debUNC: 193 tests = 92 shared with UNC + 101 debUNC only.
- debUNC only: 41 absent, 4 only covered through an alias, 31 registered as `btest`, 11 already `debtest`, rest covered.
- Shared UNC/debUNC: 51 not counted for debUNC, 30 counted but their bodies still need a debUNC pass.
- UNC only (14): leave as `test` without the flag - Drawing, WebSocket, crypt.base64decode, crypt.base64encode, isrbxactive, messagebox, queue_on_teleport, rconsoleclear, rconsolecreate, rconsoledestroy, rconsoleinput, rconsoleprint, rconsolesettitle, setrbxclipboard.

## Done

- [x] Added a `-- debUNC exclusive` section with `waitFor` and `callAsync` helpers ported from debUNC.
- [x] Merged 11 shared tests with debUNC assertions: checkcaller, getgenv, getrenv, isreadonly, cache.iscached, cache.invalidate, cache.replace, cloneref, compareinstances, getgc, isfile.
- [x] Removed 33 executor-scoped tests.
- [x] Added every debUNC test: 12 earlier (comparefunctions, debug.getcallstack, debug.getregistry, debug.info, gettenv, getclipboard, renamefile, getmodules, getoriginalenv, getfunctionreferences, getobjectreferences, hooksignal) plus 34 library/executor ones (DirectoryWatcher, MessageBox, Regex, Signal, comm channels, game.HttpGet/HttpPost, actors, render step list, iscorescript, issignalhooked, isstackhidden, newlclosure, oth, raknet, require, restoresignal, runonactor, runonthread, saveinstance, trampolinecall, writecustomasset).
- [ ] Deepen the presence-only tests (saveinstance, trampolinecall, writecustomasset, oth.get_root_callback, oth.get_original_thread) into behaviour checks like the debUNC reference.
- [x] BetterIris GUI: score header, All/Failing/UNC/debUNC/BetterUNC filters, results table with suite tags and failure messages. Falls back to console when the loader cannot load.
- [x] Ported 11 debUNC-only tests: crypt.random, crypt.hmac, debug.isvalidlevel, getfilesize, getfflagtype, makewriteable, appendfileasync, readfileasync, writefileasync, loadfileasync, movefile.

## debUNC only: add as `debtest` (41)

- [x] DirectoryWatcher.new - added
- [x] MessageBox.new - added
- [x] Regex.Escape - added
- [x] Regex.new - added
- [x] Signal.new - added
- [x] comparefunctions - added
- [x] createcommchannel - added
- [x] game.HttpGet - added
- [x] game.HttpPost - added
- [x] getactorfromthread - added
- [x] getactorthreads - added
- [x] getclipboard - added
- [x] getcommchannel - added
- [x] getfunctionreferences - added
- [x] getmodules - added
- [x] getobjectreferences - added
- [x] getoriginalenv - added
- [x] gettenv - added
- [x] hooksignal - added
- [x] iscorescript - added
- [x] issignalhooked - added
- [x] isstackhidden - added
- [x] newlclosure - added
- [x] oth.get_original_thread - added
- [x] oth.get_root_callback - added
- [x] oth.hook - added
- [x] oth.is_hook_thread - added
- [x] oth.unhook - added
- [x] raknet.addreceivehook - added
- [x] raknet.addsendhook - added
- [x] raknet.receive - added
- [x] raknet.removereceivehook - added
- [x] raknet.removesendhook - added
- [x] raknet.send - added
- [x] renamefile - added
- [x] require - added
- [x] restoresignal - added
- [x] runonthread - added
- [x] saveinstance - added
- [x] trampolinecall - added
- [x] writecustomasset - added

## debUNC only: merge into the existing test, then `debtest` (4)

- [ ] clearqueueonteleport
- [x] getrendersteppedlist - added
- [ ] queueonteleport
- [x] runonactor - added

## `btest` that debUNC also has: merge debUNC checks, then `debtest` (33)

- [ ] base64decode
- [ ] base64encode
- [ ] cansignalreplicate
- [ ] clear_teleport_queue
- [ ] decompile
- [ ] filtergc
- [ ] fireproximityprompt
- [ ] firesignal
- [ ] firetouchinterest
- [ ] get_renderstepped_list
- [ ] getactors
- [ ] getallthreads
- [ ] getfpscap
- [ ] getfunctionbytecode
- [ ] gethiddenproperties
- [ ] gethwid
- [ ] getmenv
- [ ] getobjects
- [ ] getproperties
- [ ] getsignalarguments
- [ ] getsignalargumentsinfo
- [ ] getsignalwhitelist
- [ ] isexecutorthread
- [ ] isfunctionhooked
- [ ] isnetworkowner
- [ ] isnewcclosure
- [ ] isparallel
- [ ] keyclick
- [ ] keypress
- [ ] makereadonly
- [ ] replicatesignal
- [ ] setfflag
- [ ] setnamecallmethod

## Shared UNC/debUNC: add `alsoDebunc` after merging (51)

- [ ] Drawing.Fonts
- [ ] WebSocket.connect
- [ ] appendfile
- [x] cache.iscached - body matched debUNC, flag verified
- [x] cache.replace - merged folder/child checks
- [ ] cleardrawcache
- [ ] clonefunction
- [x] compareinstances - merged different-parts check
- [ ] crypt.decrypt
- [ ] crypt.generatebytes
- [ ] crypt.generatekey
- [ ] crypt.hash
- [ ] debug.getconstant
- [ ] debug.getprotos
- [ ] debug.getupvalue
- [ ] debug.getupvalues
- [ ] debug.setconstant
- [ ] debug.setstack
- [ ] debug.setupvalue
- [ ] delfile
- [ ] dofile
- [ ] fireclickdetector
- [ ] getcallbackvalue
- [ ] getconnections
- [ ] getcustomasset
- [x] getgc - merged getgc(true/false) and newproxy trap checks
- [x] getgenv - merged cross-chunk + getfenv coverage
- [ ] gethui
- [ ] getinstances
- [ ] getloadedmodules
- [ ] getnilinstances
- [ ] getrenderproperty
- [ ] getrunningscripts
- [ ] getscripthash
- [ ] getscripts
- [ ] identifyexecutor
- [ ] iscclosure
- [ ] isexecutorclosure
- [x] isreadonly - merged non-frozen table check
- [ ] isrenderobj
- [ ] isscriptable
- [ ] loadfile
- [ ] loadstring
- [ ] mouse1click
- [ ] mouse1press
- [ ] mouse1release
- [ ] mouse2click
- [ ] mouse2press
- [ ] mouse2release
- [ ] mousemoveabs
- [ ] mousemoverel
- [ ] mousescroll
- [ ] newcclosure
- [ ] setfpscap
- [ ] sethiddenproperty
- [ ] setrawmetatable
- [ ] setreadonly
- [ ] setrenderproperty
- [ ] setscriptable
- [ ] setthreadidentity

## Shared UNC/debUNC: already `alsoDebunc`, verify body (30)

- [ ] Drawing.new
- [x] cache.invalidate - merged rawequal precondition and rename propagation
- [x] checkcaller - merged task.spawn/pcall checks
- [x] cloneref - merged typeof/rawequal/pivot checks
- [ ] crypt.encrypt
- [ ] debug.getconstants
- [ ] debug.getinfo
- [ ] debug.getproto
- [ ] debug.getstack
- [ ] delfolder
- [ ] getcallingscript
- [ ] gethiddenproperty
- [ ] getnamecallmethod
- [ ] getrawmetatable
- [x] getrenv - merged game globals list
- [ ] getscriptbytecode
- [ ] getscriptclosure
- [ ] getsenv
- [ ] getthreadidentity
- [ ] hookfunction
- [ ] hookmetamethod
- [x] isfile - merged delete-then-check
- [ ] isfolder
- [ ] islclosure
- [ ] listfiles
- [ ] lz4compress
- [ ] lz4decompress
- [ ] makefolder
- [ ] readfile
- [ ] request
- [ ] setclipboard
- [ ] writefile

## Removed: executor-scoped tests

Dropped 33 `btest` blocks whose globals only one executor implements, so the score reflects the shared API instead of a single executor's extensions:

`getreg`, `getinstancecache`, `getgamestate`, `getluastate`, `getactorstates`, `get_current_actor`, `create_comm_channel`, `get_comm_channel`, `getdeletedactors`, `getdestroyedactors`, `getconnectionfunction`, `getconnectionthread`, `isconnectionenabled`, `setconnectionenabled`, `isluaconnection`, `iswaitingconnection`, `isgamescriptconnection`, `getsimulationradius`, `getproximitypromptduration`, `setproximitypromptduration`, `readbinarystring`, `getbspval`, `getpcd`, `getpcdprop`, `iscustomcclosure`, `dumpbytecode`, `getscriptsthatrun`, `getmousepos`, `iswindowactive`, `glooperror`, `detour_function`, `is_delta_closure`, `isdeltafunction`.

Kept because several executors ship them: `makewritable`, `iswritable`, `httpget`, `httppost`, `rconsoleinfo/warn/err/hide/show`, `zstdcompress`, `zstddecompress`, `getcallstack`.
