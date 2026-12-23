extends SceneTree
## drives the real game through menus and a race with synthetic key / controller events
var m; var st:=0; var t:=0.0; var log_:=[]
func key(k,d): var e=InputEventKey.new(); e.physical_keycode=k; e.keycode=k; e.pressed=d; Input.parse_input_event(e)
func btn(b,d): var e=InputEventJoypadButton.new(); e.device=0; e.button_index=b; e.pressed=d; Input.parse_input_event(e)
func ax(a,v): var e=InputEventJoypadMotion.new(); e.device=0; e.axis=a; e.axis_value=v; Input.parse_input_event(e)
func w(n:int): for i in n: await process_frame
func tap(k): key(k,true); await w(2); key(k,false); await w(2)
func ok(n:String,c:bool): print(("PASS " if c else "FAIL "),n)
func _initialize(): m=load("res://main.tscn").instantiate(); root.add_child(m); run()
func run():
	while m.state!="menu": await w(1)
	await w(3); ok("menu opens",m.ui.page=="main")
	await tap(KEY_DOWN); ok("arrow moves selection",m.ui.sel==1); await tap(KEY_UP); await tap(KEY_ENTER); ok("race setup page",m.ui.page=="setup" and m.set_.mode=="race")
	await tap(KEY_DOWN); await tap(KEY_RIGHT); ok("gearbox -> manual",m.ui.page=="setup"); print("  settings ",m.set_)
	var it=m.ui.items(); for i in it.size(): if String(it[i].t).begins_with("START ") and it[i].has("go") or String(it[i].t)=="START": m.ui.sel=i
	await w(1); await tap(KEY_ENTER); var n=0
	while m.state!="race" and n<900: await w(1); n+=1
	ok("race starts",m.state=="race"); var c=m.cars[-1]; print("  auto=",c.auto," gear=",c.gear)
	key(KEY_W,true); await w(45); ok("throttle accelerates %.0f km/h"%(c.speed*3.6),c.speed>10); var g=c.gear; ok("manual holds gear",g==1); await tap(KEY_E); await w(10); ok("E shifts up",c.gear==g+1); await tap(KEY_Q); await w(8); ok("Q shifts down",c.gear==g); await tap(KEY_E)
	var y=c.yaw; key(KEY_D,true); await w(10); key(KEY_D,false); ok("D steers right",wrapf(c.yaw-y,-PI,PI)<-0.01); await tap(KEY_C); ok("C changes camera",m.views[0].mode==1); key(KEY_W,false); key(KEY_S,true); await w(60); ok("S brakes %.0f"%(c.speed*3.6),c.speed<6.0); key(KEY_S,false)
	await tap(KEY_R); await w(2); ax(JOY_AXIS_TRIGGER_RIGHT,1.0); print("  pads ",Input.get_connected_joypads())
	await tap(KEY_ESCAPE); await w(2); ok("esc pauses",paused or m.ui.page=="pause"); var p0=c.pos; await w(10); ok("world frozen",c.pos.is_equal_approx(p0)); await tap(KEY_ESCAPE); await w(6); ok("esc resumes",not m.ui.showing); await tap(KEY_ESCAPE); await w(2)
	it=m.ui.items(); for i in it.size(): print("  pause item ",it[i].t)
	m.ui.sel=1; await tap(KEY_ENTER); n=0
	while m.state!="race" and n<900: await w(1); n+=1
	ok("restart from pause",m.state=="race" and m.cars[-1].lap==0); await tap(KEY_ESCAPE); await w(2); m.ui.sel=m.ui.items().size()-1; await tap(KEY_ENTER); await w(40); ok("quit to menu",m.state=="menu"); print("DONE"); quit()
