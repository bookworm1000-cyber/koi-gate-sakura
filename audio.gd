extends Node
# Short close-up mechanics, with a separate voice for the long bell tail.
var clips={}
var players={}
var muted=false
var muted_until={}
var clock=0.
var rng=RandomNumberGenerator.new()

func _ready():
    rng.randomize()
    for i in 3:
        var idx=AudioServer.bus_count
        AudioServer.add_bus()
        AudioServer.set_bus_name(idx,["West","Cabinet","East"][i])
        var pan=AudioEffectPanner.new()
        pan.pan=(i-1)*.32
        AudioServer.add_bus_effect(idx,pan)
    var guard=AudioEffectHardLimiter.new()
    guard.ceiling_db=-1.8
    AudioServer.add_bus_effect(0,guard)
    for key in ["left","right","release","coil","contact","post","bumper","drive","shrine","strike","sweet","joya"]:
        var wav=AudioStreamWAV.load_from_file("res://foley/"+key+".wav")
        assert(wav!=null,key)
        clips[key]=wav
        players[key]=[]
        for i in (1 if key in ["shrine","coil"] else 4):
            var v=AudioStreamPlayer.new()
            add_child(v)
            v.stream=wav
            players[key].append(v)

func toggle():
    muted=not muted
    if muted:quiet()

func quiet():
    for group in players.values():
        for v in group:
            v.stop()
            if v.has_meta("fade"):
                v.get_meta("fade").kill()
                v.remove_meta("fade")
    muted_until.clear()
    emphasis_end=0.

func hit(key,gain,side=0,pitch=1.,gap=.065):
    if muted or clock<muted_until.get(key,0.):return
    if key=="shrine" and (players["shrine"][0].playing or players["joya"][0].playing):return
    if key in ["contact","post","bumper","release"] and clock<emphasis_end:gain-=5.
    for v in players[key]:
        if v.playing:continue
        muted_until[key]=clock+gap
        v.bus=["West","Cabinet","East"][clampi(side+1,0,2)]
        v.volume_db=gain
        v.pitch_scale=pitch*(1. if key in ["shrine","joya"] else rng.randf_range(.966,1.034))
        v.play()
        return

func paddle(k,down):
    var side=2*k-1
    if down:hit("left" if k==0 else "right",-12.5,side)
    else:hit("release",-18.,side,1.03,.11)

var emphasis_end=0.
func strike(side,perfect):
    emphasis_end=clock+.155
    hit("sweet" if perfect else "strike",-1. if perfect else -2.8,side,1.,.11)

func ring():
    if muted:return
    var chosen=null
    var oldest=null
    for v in players["joya"]:
        if not v.playing:
            chosen=v
            continue
        if oldest==null or v.get_playback_position()>oldest.get_playback_position():oldest=v
        if v.has_meta("fade"):continue
        var tw=v.create_tween()
        v.set_meta("fade",tw)
        tw.tween_property(v,"volume_db",-58.,.12)
        tw.tween_callback(v.stop)
        tw.tween_callback(v.remove_meta.bind("fade"))
    if chosen==null:chosen=oldest
    if chosen.has_meta("fade"):
        chosen.get_meta("fade").kill()
        chosen.remove_meta("fade")
    chosen.bus="Cabinet"
    chosen.volume_db=-6.3
    chosen.pitch_scale=1.
    chosen.play()
    emphasis_end=clock+.58
