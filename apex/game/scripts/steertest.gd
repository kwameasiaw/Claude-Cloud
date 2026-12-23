extends SceneTree
## conflicting steering inputs: whatever was touched last must win, and the car must always be steerable
func ax(v): var e=InputEventJoypadMotion.new(); e.device=0; e.axis=JOY_AXIS_LEFT_X; e.axis_value=v; Input.parse_input_event(e); Input.flush_buffered_events()
func btn(b,d): var e=InputEventJoypadButton.new(); e.device=0; e.button_index=b; e.pressed=d; Input.parse_input_event(e); Input.flush_buffered_events()
func key(k,d): var e=InputEventKey.new(); e.physical_keycode=k; e.keycode=k; e.pressed=d; Input.parse_input_event(e); Input.flush_buffered_events()
func ptr(x): var e=InputEventMouseMotion.new(); e.position=Vector2(x,300); e.global_position=e.position; Input.parse_input_event(e); Input.flush_buffered_events()
func go(i,t:=1.0)->float: 
	var r=0.0
	for n in int(t*60): r=i.poll(1.0/60,40.0).steer
	return r
func ok(n,c,v): print("PASS " if c else "FAIL ",n," (%.2f)"%v)
func _initialize():
	await process_frame; await process_frame
	var W=float(root.size.x) # window units, not canvas units
	for d in ["kb","mouse"]:
		ptr(W*0.95); var i=Inp.new(d); if "force" in i: i.force=0
		ax(0.0); var v=go(i); ok(d+": pointer parked right, pad idle -> straight",absf(v)<0.02,v)
		ax(-1.0); v=go(i); ok(d+": pointer parked right, stick left -> full left",v<-0.95,v); ax(0.0); v=go(i); ok(d+": stick released -> straight",absf(v)<0.02,v)
		key(KEY_D,true); go(i); ax(-1.0); v=go(i); ok(d+": right key stuck, stick left -> full left",v<-0.95,v); ax(0.0); v=go(i); ok(d+": right key stuck, stick released -> straight",absf(v)<0.02,v)
		key(KEY_D,false); btn(JOY_BUTTON_DPAD_RIGHT,true); go(i); ax(-1.0); v=go(i); ok(d+": D-pad stuck right, stick left -> full left",v<-0.95,v); ax(0.0); v=go(i); ok(d+": D-pad stuck right, stick released -> straight",absf(v)<0.02,v)
		btn(JOY_BUTTON_DPAD_RIGHT,false); go(i,0.1); btn(JOY_BUTTON_DPAD_LEFT,true); v=go(i); ok(d+": D-pad still steers",v<-0.7,v); btn(JOY_BUTTON_DPAD_LEFT,false); v=go(i); ok(d+": D-pad released -> straight",absf(v)<0.02,v)
		key(KEY_A,true); v=go(i); ok(d+": keys still steer",v<-0.95,v); key(KEY_A,false); v=go(i); ok(d+": key released -> straight",absf(v)<0.02,v)
	ptr(W*0.5); var m=Inp.new("mouse"); go(m,0.2); ptr(W*0.9); var u=go(m); ok("mouse steering works",u>0.8,u); ptr(W*0.5); u=go(m); ok("mouse centred -> straight",absf(u)<0.02,u)
	print("DONE"); quit()
