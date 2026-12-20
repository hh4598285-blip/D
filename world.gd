extends Node3D

const CAR_SCRIPT = preload("res://scripts/player_car.gd")
const POLICE_SCRIPT = preload("res://scripts/police_car.gd")
const TRAFFIC_SCRIPT = preload("res://scripts/traffic_car.gd")
const PICKUP_SCRIPT = preload("res://scripts/pickup.gd")
const RIVAL_SCRIPT = preload("res://scripts/race_rival.gd")
const RADAR_SCRIPT = preload("res://scripts/radar.gd")
var player: PlayerCar
var hud: CanvasLayer
var mode := "FREE"
var cash := 2500
var reputation := 0
var selected_car := 0
var car_names = ["NEON GT", "VOLT-X", "PHANTOM R"]
var car_colors = [Color(0.0,0.85,1.0), Color(1.0,0.05,0.42), Color(0.6,0.2,1.0)]
var car_specs = [{"power":1900.0,"price":0},{"power":2350.0,"price":6500},{"power":2900.0,"price":15000}]
var owned = [true,false,false]
var mission_active := false
var mission_time := 0.0
var mission_duration := 95.0
var mission_target := Vector3(96,0,96)
var mission_reward := 2200
var mission_contract_name := "NIGHT COURIER"
var mission_targets := [Vector3(96,0,96), Vector3(-168,0,72), Vector3(144,0,-168), Vector3(-120,0,-144)]
var drift_seconds := 0.0
var drift_total := 0
var drift_award_step := 0
var district_name := "NEON CENTRAL"
var race_points = [Vector3(0,0,-30),Vector3(0,0,-72),Vector3(72,0,-72),Vector3(96,0,0),Vector3(72,0,72),Vector3(0,0,96),Vector3(-72,0,72),Vector3(-72,0,0),Vector3(0,0,-30)]
var race_index := 0
var race_time := 0.0
var police: PoliceCar
var wanted := 0
var world_rng := RandomNumberGenerator.new()
var touch_controls := {}
var garage_open := false
var day_clock := 0.0
var day_length := 360.0
var sun_light: DirectionalLight3D
var world_environment: WorldEnvironment
var nitro_bar: ProgressBar
var pickup_spawned := 0
var touch_button_refs: Array[Button] = []
var race_rivals: Array[RaceRival] = []
var radar: RadarHud

func _ready():
    world_rng.randomize()
    _save_load()
    _build_environment()
    _build_city()
    _build_landmarks()
    _spawn_player()
    _spawn_traffic()
    _build_race_markers()
    _spawn_pickups()
    _build_hud()
    _refresh_hud()

func _build_environment():
    var we = WorldEnvironment.new()
    world_environment = we
    var e = Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.008,0.006,0.025)
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.34,0.42,0.72)
    e.ambient_light_energy = 0.75
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    we.environment = e
    add_child(we)
    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-52,-25,0)
    sun_light.light_color = Color(0.52,0.58,1)
    sun_light.light_energy = 0.5
    add_child(sun_light)

func _mat(color: Color, glow: bool = false):
    var m=StandardMaterial3D.new()
    m.albedo_color=color
    m.metallic=0.55
    m.roughness=0.32
    if glow:
        m.emission_enabled=true
        m.emission=color
        m.emission_energy_multiplier=2.4
    return m

func _static_box(n: String, p: Vector3, s: Vector3, c: Color, glow: bool = false, collision: bool = true):
    var root=StaticBody3D.new() if collision else Node3D.new()
    root.name=n
    root.position=p
    var mi=MeshInstance3D.new()
    var bm=BoxMesh.new()
    bm.size=s
    mi.mesh=bm
    mi.material_override=_mat(c,glow)
    root.add_child(mi)
    if collision:
        var cs=CollisionShape3D.new()
        var bs=BoxShape3D.new()
        bs.size=s
        cs.shape=bs
        root.add_child(cs)
    add_child(root)
    return root

func _build_city():
    _static_box("CityFloor",Vector3(0,-0.65,0),Vector3(520,1,520),Color(0.018,0.02,0.045))
    for i in range(-8,9):
        var v=i*24.0
        _static_box("StreetNS",Vector3(v,-0.04,0),Vector3(10,0.12,520),Color(0.045,0.052,0.085))
        _static_box("StreetEW",Vector3(0,-0.035,v),Vector3(520,0.12,10),Color(0.045,0.052,0.085))
        _static_box("CyanLine",Vector3(v-4.8,0.06,0),Vector3(0.10,0.08,520),Color(0,0.8,1),true,false)
        _static_box("PinkLine",Vector3(v+4.8,0.06,0),Vector3(0.10,0.08,520),Color(1,0.02,0.48),true,false)
        _static_box("CyanLineEW",Vector3(0,0.06,v-4.8),Vector3(520,0.08,0.10),Color(0,0.8,1),true,false)
        _static_box("PinkLineEW",Vector3(0,0.06,v+4.8),Vector3(520,0.08,0.10),Color(1,0.02,0.48),true,false)
    for x in range(-8,8):
        for z in range(-8,8):
            if abs(x)<=1 and abs(z)<=1: continue
            var h=world_rng.randf_range(10,38)
            var w=world_rng.randf_range(7,11)
            var d=world_rng.randf_range(7,11)
            var p=Vector3(x*24+world_rng.randf_range(-3,3),h/2,z*24+world_rng.randf_range(-3,3))
            var colors=[Color(0.045,0.05,0.11),Color(0.09,0.025,0.10),Color(0.02,0.075,0.11)]
            _static_box("Tower",p,Vector3(w,h,d),colors.pick_random())
            var neon=Color(0,0.85,1) if world_rng.randf()<0.5 else Color(1,0.02,0.48)
            for f in range(1,int(h/3.8)):
                _static_box("Window",p+Vector3(0,-h/2+f*3.8,d/2+0.04),Vector3(w*0.72,0.18,0.06),neon,true,false)
    # Decorative elevated skyway
    _static_box("SkywayDeck",Vector3(0,5,-120),Vector3(180,0.8,8),Color(0.04,0.055,0.10))
    for x in range(-80,90,8):
        _static_box("SkywayRail",Vector3(x,5.8,-124),Vector3(0.18,1.2,0.18),Color(0,0.9,1),true,false)

func _build_landmarks():
    _static_box("GARAGE",Vector3(15,2,13),Vector3(15,4,12),Color(0.025,0.05,0.09))
    _static_box("GarageSign",Vector3(15,4.6,6.8),Vector3(11,0.5,0.15),Color(0,0.95,1),true,false)
    _static_box("RACE_HQ",Vector3(-15,2,-13),Vector3(14,4,12),Color(0.07,0.02,0.08))
    _static_box("RaceSign",Vector3(-15,4.6,-6.8),Vector3(10,0.5,0.15),Color(1,0.02,0.45),true,false)
    _static_box("MissionBeacon",mission_target+Vector3(0,1,0),Vector3(2,2,2),Color(1,0.7,0.02),true,false)

func _make_car_body(parent:VehicleBody3D,color:Color):
    var chassis=MeshInstance3D.new()
    var bm=BoxMesh.new()
    bm.size=Vector3(2.05,0.58,4.1)
    chassis.mesh=bm
    chassis.material_override=_mat(color)
    parent.add_child(chassis)
    var cabin=MeshInstance3D.new()
    var cb=BoxMesh.new()
    cb.size=Vector3(1.45,0.48,1.8)
    cabin.mesh=cb
    cabin.position=Vector3(0,0.48,-0.25)
    cabin.material_override=_mat(Color(0.025,0.07,0.12))
    parent.add_child(cabin)
    for x in [-1.03,1.03]:
        for z in [-1.38,1.38]:
            var wh=VehicleWheel3D.new()
            wh.position=Vector3(x,-0.3,z)
            wh.radius=0.42
            wh.wheel_rest_length=0.18
            wh.use_as_steering=z<0
            wh.use_as_traction=z>0
            wh.wheel_friction_slip=3.7
            parent.add_child(wh)
            var wm=MeshInstance3D.new()
            var cyl=CylinderMesh.new()
            cyl.top_radius=0.37
            cyl.bottom_radius=0.37
            cyl.height=0.25
            wm.mesh=cyl
            wm.rotation_degrees.z=90
            wh.add_child(wm)

func _spawn_player():
    player=PlayerCar.new()
    player.name="PlayerCar"
    player.mass=1200
    player.position=Vector3(0,1.25,0)
    player.add_to_group("player")
    player.engine_power=car_specs[selected_car].power
    player.nitro_capacity=5.0
    add_child(player)
    _make_car_body(player,car_colors[selected_car])
    var cam=Camera3D.new()
    cam.position=Vector3(0,5.6,10.5)
    cam.rotation_degrees.x=-20
    cam.current=true
    cam.fov=78
    player.add_child(cam)

func _spawn_traffic():
    for i in range(14):
        var t=VehicleBody3D.new()
        t.name="Traffic_%02d"%i
        t.position=Vector3(world_rng.randf_range(-160,160),1,world_rng.randf_range(-160,160))
        t.script=TRAFFIC_SCRIPT
        t.route_axis=Vector3(1,0,0) if i%2==0 else Vector3(0,0,1)
        add_child(t)
        _make_car_body(t,[Color(0.15,0.17,0.23),Color(0.3,0.06,0.12),Color(0.04,0.22,0.25)].pick_random())

func _build_race_markers():
    for p in race_points:
        var ring=MeshInstance3D.new()
        var tor=TorusMesh.new()
        tor.inner_radius=2.2
        tor.outer_radius=2.45
        ring.mesh=tor
        ring.position=p+Vector3(0,1.4,0)
        ring.material_override=_mat(Color(1,0.03,0.48),true)
        add_child(ring)

func _spawn_pickups() -> void:
    for i in range(36):
        var pickup := Pickup.new()
        if i % 5 == 0:
            pickup.kind = "nitro"
            pickup.amount = 2
        else:
            pickup.kind = "credits"
            pickup.amount = 250
        var x := world_rng.randf_range(-225.0,225.0)
        var z := world_rng.randf_range(-225.0,225.0)
        # Keep pickups close to road lanes so they can be reached.
        if absf(x) < 8.0:
            x = 0.0
        elif absf(z) < 8.0:
            z = 0.0
        else:
            if world_rng.randf() < 0.5:
                x = roundf(x / 24.0) * 24.0
            else:
                z = roundf(z / 24.0) * 24.0
        pickup.position = Vector3(x,1.2,z)
        pickup.collected.connect(_on_pickup_collected)
        add_child(pickup)
        pickup_spawned += 1

func _on_pickup_collected(kind: String, amount: int) -> void:
    if kind == "credits":
        cash += amount
        reputation += 2
        _message("+%d קרדיטים נאספו!" % amount)
    elif kind == "nitro" and is_instance_valid(player):
        player.add_nitro(float(amount))
        _message("מכל ניטרו נאסף!")
    _refresh_hud()

func _build_hud():
    hud=CanvasLayer.new()
    add_child(hud)
    var root=Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(root)
    var title=_label(root,"CYBER RUSH  //  NEON DISTRICT",Vector2(24,16),25,Color(0,0.95,1))
    _label(root,"WASD / חצים לנהיגה  •  SPACE ניטרו  •  SHIFT דריפט  •  R מרוץ  •  G מוסך  •  M משימה  •  H תיקון",Vector2(24,52),14,Color(0.82,0.87,1))
    _label(root,"עיר פתוחה | מרוצים | משימות | משטרה",Vector2(24,78),14,Color(1,0.18,0.62))
    var district = _label(root,"DISTRICT: NEON CENTRAL",Vector2(24,96),12,Color(0.55,0.72,1.0))
    district.name = "District"
    var stats=_label(root,"",Vector2(24,116),22,Color(0,1,0.72))
    stats.name="Stats"
    nitro_bar = ProgressBar.new()
    nitro_bar.position = Vector2(24,145)
    nitro_bar.size = Vector2(210,18)
    nitro_bar.min_value = 0
    nitro_bar.max_value = 100
    root.add_child(nitro_bar)
    radar = RadarHud.new()
    radar.position = Vector2(1065, 18)
    radar.size = Vector2(180, 180)
    root.add_child(radar)
    _label(root,"RADAR",Vector2(1110,194),12,Color(0,0.9,1))
    var msg=_label(root,"",Vector2(24,172),17,Color(1,0.8,0.25))
    msg.name="Message"
    _button(root,"מרוץ R",Vector2(24,205),Vector2(135,42),func(): start_race())
    _button(root,"משימה M",Vector2(24,255),Vector2(135,42),func(): start_mission())
    _button(root,"מוסך G",Vector2(24,305),Vector2(135,42),func(): open_garage())
    _button(root,"תיקון רכב",Vector2(24,355),Vector2(135,42),func(): repair_car())
    _button(root,"שמור משחק",Vector2(24,405),Vector2(135,42),func(): save_game())
    _build_touch(root)
    _build_garage_panel(root)
    _build_mission_panel(root)

func _label(parent,text_value,pos,size,color):
    var l=Label.new()
    l.text=text_value
    l.position=pos
    l.add_theme_font_size_override("font_size",size)
    l.add_theme_color_override("font_color",color)
    parent.add_child(l)
    return l

func _button(parent,text_value,pos,size,callback):
    var b=Button.new()
    b.text=text_value
    b.position=pos
    b.size=size
    b.add_theme_font_size_override("font_size",16)
    b.add_theme_color_override("font_color",Color(0.88,0.98,1))
    var sb=StyleBoxFlat.new()
    sb.bg_color=Color(0.025,0.055,0.10,0.92)
    sb.border_color=Color(0,0.85,1)
    sb.set_border_width_all(2)
    sb.corner_radius_top_left=6
    sb.corner_radius_top_right=6
    sb.corner_radius_bottom_left=6
    sb.corner_radius_bottom_right=6
    b.add_theme_stylebox_override("normal",sb)
    b.pressed.connect(callback)
    parent.add_child(b)
    return b

func _build_touch(root):
    # Mobile controls are hold-to-drive rather than one-shot taps.
    _hold_button(root,"◀",Vector2(865,575),Vector2(72,72),"steer_left")
    _hold_button(root,"▶",Vector2(943,575),Vector2(72,72),"steer_right")
    _hold_button(root,"▲",Vector2(1095,520),Vector2(72,72),"accelerate")
    _hold_button(root,"▼",Vector2(1095,600),Vector2(72,72),"brake")
    _hold_button(root,"N₂O",Vector2(1173,520),Vector2(72,72),"nitro")
    _hold_button(root,"DRIFT",Vector2(1173,600),Vector2(72,72),"handbrake")

func _hold_button(root: Control, caption: String, pos: Vector2, size: Vector2, action: String) -> void:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.size = size
    b.add_theme_font_size_override("font_size", 17)
    b.add_theme_color_override("font_color", Color(0.88,0.98,1))
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.015,0.045,0.09,0.88)
    style.border_color = Color(0,0.85,1)
    style.set_border_width_all(2)
    style.corner_radius_top_left = 10
    style.corner_radius_top_right = 10
    style.corner_radius_bottom_left = 10
    style.corner_radius_bottom_right = 10
    b.add_theme_stylebox_override("normal",style)
    b.add_theme_stylebox_override("hover",style)
    b.add_theme_stylebox_override("pressed",style)
    root.add_child(b)
    b.button_down.connect(func():
        if is_instance_valid(player):
            player.set_touch_control(action,true)
    )
    b.button_up.connect(func():
        if is_instance_valid(player):
            player.set_touch_control(action,false)
    )
    b.tree_exiting.connect(func():
        if is_instance_valid(player):
            player.set_touch_control(action,false)
    )

func _tap_steer(direction):
    if player: player.steering=direction*0.42
func _tap_drive():
    if player: player.engine_force=player.engine_power
func _tap_nitro():
    if player: player.activate_nitro()

func _build_garage_panel(root):
    var panel=Panel.new()
    panel.name="GaragePanel"
    panel.position=Vector2(390,170)
    panel.size=Vector2(500,360)
    panel.visible=false
    root.add_child(panel)
    _label(panel,"NEON GARAGE  //  מוסך",Vector2(24,18),24,Color(0,0.9,1))
    _label(panel,"בחר רכב, קנה ושדרג את המכונה שלך.",Vector2(24,55),16,Color(0.9,0.9,1))
    _button(panel,"רכב קודם",Vector2(25,105),Vector2(125,44),func(): cycle_car(-1))
    _button(panel,"רכב הבא",Vector2(160,105),Vector2(125,44),func(): cycle_car(1))
    _button(panel,"קנה / בחר",Vector2(295,105),Vector2(160,44),func(): buy_or_select_car())
    _button(panel,"שדרוג מנוע 2,000$",Vector2(25,165),Vector2(210,44),func(): upgrade_engine())
    _button(panel,"צא מהמוסך",Vector2(295,165),Vector2(160,44),func(): close_garage())
    var info=_label(panel,"",Vector2(25,235),18,Color(1,0.7,0.2))
    info.name="GarageInfo"

func _build_mission_panel(root):
    var p=Panel.new()
    p.name="MissionPanel"
    p.position=Vector2(420,190)
    p.size=Vector2(430,230)
    p.visible=false
    root.add_child(p)
    _label(p,"CONTRACT: NIGHT COURIER",Vector2(20,18),22,Color(1,0.12,0.5))
    _label(p,"הגע לנקודת האיסוף לפני שהזמן נגמר. בכל פעם חוזה חדש ופרס גדול יותר.",Vector2(20,60),15,Color(0.9,0.9,1))
    _button(p,"התחל חוזה",Vector2(20,115),Vector2(170,45),func(): start_mission())
    _button(p,"סגור",Vector2(210,115),Vector2(170,45),func(): close_mission_panel())

func _update_drift_score(delta: float) -> void:
    var drifting := is_instance_valid(player) and player.linear_velocity.length() > 11.0 and (Input.is_action_pressed("handbrake") or player.touch.get("handbrake", false))
    if drifting:
        drift_seconds += delta
        drift_total += maxi(1, int(delta * player.linear_velocity.length() * 2.0))
        var step := int(drift_seconds / 5.0)
        if step > drift_award_step:
            drift_award_step = step
            cash += 150
            reputation += 3
            _message("DRIFT BONUS +150$ | מוניטין +3")
    else:
        drift_seconds = 0.0
        drift_award_step = 0

func _update_district_label() -> void:
    if not is_instance_valid(player) or not is_instance_valid(hud): return
    var x := player.global_position.x
    var z := player.global_position.z
    var next_district := "NEON CENTRAL"
    if x < -80 and z < -60:
        next_district = "OLD INDUSTRIAL"
    elif x > 80 and z < -60:
        next_district = "SKYLINE HEIGHTS"
    elif x < -80 and z > 60:
        next_district = "DOCKSIDE"
    elif x > 80 and z > 60:
        next_district = "SYNTH VALLEY"
    elif absf(x) > 150 or absf(z) > 150:
        next_district = "OUTER LOOP"
    district_name = next_district
    var label := hud.get_node_or_null("Control/District") as Label
    if label:
        label.text = "DISTRICT: " + district_name

func _refresh_hud():
    if not hud: return
    var kmh=int(player.linear_velocity.length()*3.6) if player else 0
    (hud.get_node("Control/Stats") as Label).text="SPEED %03d KM/H    CREDITS %06d$    REP %03d    WANTED %d/5"%[kmh,cash,reputation,wanted]
    if is_instance_valid(nitro_bar) and is_instance_valid(player):
        nitro_bar.value = player.get_nitro_ratio() * 100.0
    if is_instance_valid(radar):
        radar.player = player
        radar.police = police
        radar.rivals.clear()
        for rival in race_rivals:
            radar.rivals.append(rival)
    if mode=="RACE":
        var rival_lead := 0
        for rival in race_rivals:
            if is_instance_valid(rival): rival_lead = maxi(rival_lead, rival.get_progress())
        (hud.get_node("Control/Message") as Label).text="מרוץ | שער %d/%d | יריב מוביל %d/%d | %.1f שניות"%[race_index+1,race_points.size(),rival_lead,race_points.size(),race_time]
    elif mission_active:
        (hud.get_node("Control/Message") as Label).text="משימה פעילה | נותרו %.1f שניות"%[max(0,mission_duration-mission_time)]
    else:
        (hud.get_node("Control/Message") as Label).text="העיר שלך. מצא מרוץ, קח חוזה או סע בחופשיות."

func _process(delta):
    if not player: return
    if Input.is_key_pressed(KEY_R) and mode!="RACE": start_race()
    if Input.is_key_pressed(KEY_M) and not mission_active: start_mission()
    if Input.is_key_pressed(KEY_G) and not garage_open: open_garage()
    _update_drift_score(delta)
    _update_district_label()
    if mode=="RACE":
        race_time+=delta
        if player.global_position.distance_to(race_points[race_index])<9:
            race_index+=1
            if race_index>=race_points.size():
                var race_bonus := maxi(1200, 3500 - int(race_time * 12.0))
                cash+=race_bonus
                reputation+=50
                mode="FREE"
                race_index=0
                _clear_race_rivals()
                _message("ניצחת במרוץ! +%d קרדיטים | זמן %.1f שניות" % [race_bonus, race_time])
                save_game()
    if mission_active:
        mission_time+=delta
        if player.global_position.distance_to(mission_target)<12:
            mission_active=false
            cash+=mission_reward
            reputation+=25
            wanted=max(0,wanted-1)
            _message("החוזה %s הושלם! +%d קרדיטים" % [mission_contract_name, mission_reward])
            save_game()
        elif mission_time>=mission_duration:
            mission_active=false
            _message("המשימה נכשלה. נסה שוב.")
    if police and is_instance_valid(police):
        if player.global_position.distance_to(police.global_position)>100:
            wanted=max(0,wanted-1)
            police.queue_free()
            police=null
    _update_day_night(delta)
    _refresh_hud()

func _update_day_night(delta: float) -> void:
    day_clock = fmod(day_clock + delta, day_length)
    var phase := day_clock / day_length
    var daylight := (sin(phase * TAU - PI / 2.0) + 1.0) * 0.5
    if is_instance_valid(sun_light):
        sun_light.light_energy = lerpf(0.12, 0.9, daylight)
        sun_light.light_color = Color(0.28,0.38,0.75).lerp(Color(1.0,0.83,0.62), daylight)
        sun_light.rotation_degrees.x = lerpf(-8.0, -72.0, daylight)
    if is_instance_valid(world_environment) and world_environment.environment:
        world_environment.environment.ambient_light_energy = lerpf(0.22, 0.85, daylight)
        world_environment.environment.background_color = Color(0.006,0.008,0.035).lerp(Color(0.23,0.38,0.58), daylight)

func _input(event):
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_ESCAPE:
            if garage_open: close_garage()
            elif (hud.get_node("Control/MissionPanel") as Panel).visible: close_mission_panel()
            else: reset_car()
        if event.keycode==KEY_H: repair_car()

func start_race():
    if mode=="RACE": return
    mode="RACE"
    race_index=0
    race_time=0
    _message("מרוץ התחיל! עבור דרך כל שערי הניאון.")
    wanted=min(5,wanted+1)
    _spawn_police()
    _spawn_race_rivals()

func start_mission():
    if mission_active: return
    var contract_index := randi_range(0, mission_targets.size() - 1)
    mission_target = mission_targets[contract_index]
    var contracts := ["NIGHT COURIER", "DATA RUNNER", "NEON EXPRESS", "BLACK ICE DELIVERY"]
    mission_contract_name = contracts[contract_index]
    mission_reward = 1800 + contract_index * 650
    var beacon := get_node_or_null("MissionBeacon") as Node3D
    if beacon:
        beacon.position = mission_target + Vector3(0, 1, 0)
    mission_active=true
    mission_time=0
    mode="FREE"
    _message("חוזה %s: סע אל המשואה הצהובה. פרס: %d$" % [mission_contract_name, mission_reward])
    if not police and wanted>=2: _spawn_police()

func open_garage():
    garage_open=true
    (hud.get_node("Control/GaragePanel") as Panel).visible=true
    _update_garage()
    player.engine_force=0

func close_garage():
    garage_open=false
    (hud.get_node("Control/GaragePanel") as Panel).visible=false

func _update_garage():
    var panel=hud.get_node("Control/GaragePanel")
    var info=panel.get_node("GarageInfo")
    var price=car_specs[selected_car].price
    info.text="%s | כוח מנוע: %d | %s | מחיר: %d$"%[car_names[selected_car],int(car_specs[selected_car].power),("בבעלותך" if owned[selected_car] else "נעול"),price]

func cycle_car(step):
    selected_car=(selected_car+step+car_names.size())%car_names.size()
    _update_garage()

func buy_or_select_car():
    if not owned[selected_car]:
        var price=car_specs[selected_car].price
        if cash<price: _message("אין מספיק קרדיטים."); return
        cash-=price
        owned[selected_car]=true
    _replace_player_car()
    _update_garage()
    _message("הרכב %s מוכן לנסיעה!"%car_names[selected_car])
    save_game()

func _replace_player_car():
    var old_pos=player.global_position
    var old_basis=player.global_transform.basis
    player.queue_free()
    player=PlayerCar.new()
    player.name="PlayerCar"
    player.mass=1200
    player.position=old_pos+Vector3(0,0.4,0)
    player.add_to_group("player")
    player.engine_power=car_specs[selected_car].power
    add_child(player)
    _make_car_body(player,car_colors[selected_car])
    var cam=Camera3D.new()
    cam.position=Vector3(0,5.6,10.5)
    cam.rotation_degrees.x=-20
    cam.current=true
    player.add_child(cam)

func upgrade_engine():
    if cash<2000: _message("נדרשים 2,000 קרדיטים."); return
    cash-=2000
    car_specs[selected_car].power+=350
    if player: player.engine_power=car_specs[selected_car].power
    _update_garage()
    _message("שדרוג הותקן! כוח מנוע מוגבר.")
    save_game()

func repair_car():
    if player:
        player.global_position=Vector3(0,1.3,0)
        player.linear_velocity=Vector3.ZERO
        player.angular_velocity=Vector3.ZERO
        player.engine_force=0
        _message("הרכב תוקן והוחזר למוסך.")

func reset_car():
    repair_car()
    if mode == "RACE":
        mode = "FREE"
        _clear_race_rivals()
        _message("המרוץ בוטל.")

func _spawn_race_rivals() -> void:
    _clear_race_rivals()
    var colors := [Color(1.0,0.08,0.35), Color(0.45,0.2,1.0), Color(1.0,0.62,0.08)]
    for i in range(3):
        var rival := RaceRival.new()
        rival.name = "RaceRival_%d" % (i + 1)
        rival.position = Vector3((i - 1) * 4.0, 1.25, 8.0 + i * 3.0)
        for route_point in race_points:
            rival.route.append(route_point)
        rival.checkpoint_index = 1
        rival.engine_power = 1050.0 + i * 120.0
        add_child(rival)
        _make_car_body(rival, colors[i])
        race_rivals.append(rival)
    _message("שלושה יריבי AI הצטרפו למרוץ. עקוב אחריהם ברדאר!")

func _clear_race_rivals() -> void:
    for rival in race_rivals:
        if is_instance_valid(rival): rival.queue_free()
    race_rivals.clear()

func _spawn_police():
    if police and is_instance_valid(police): return
    police=PoliceCar.new()
    police.name="PursuitUnit"
    police.target=player
    police.position=player.global_position+Vector3(0,1,24)
    add_child(police)
    _make_car_body(police,Color(0.025,0.04,0.12))
    _message("ניידת בדרך! ברח מהמרדף.")

func _message(t):
    if hud: (hud.get_node("Control/Message") as Label).text=t

func close_mission_panel():
    (hud.get_node("Control/MissionPanel") as Panel).visible=false

func save_game():
    var data={"cash":cash,"rep":reputation,"owned":owned,"selected":selected_car,"powers":[car_specs[0].power,car_specs[1].power,car_specs[2].power],"drift_total":drift_total}
    var f=FileAccess.open("user://cyber_rush_save.json",FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(data))
        _message("ההתקדמות נשמרה.")

func _save_load():
    if not FileAccess.file_exists("user://cyber_rush_save.json"): return
    var f=FileAccess.open("user://cyber_rush_save.json",FileAccess.READ)
    var data=JSON.parse_string(f.get_as_text())
    if typeof(data)==TYPE_DICTIONARY:
        cash=int(data.get("cash",cash))
        drift_total=int(data.get("drift_total",drift_total))
        reputation=int(data.get("rep",reputation))
        owned=data.get("owned",owned)
        selected_car=clampi(int(data.get("selected",0)),0,car_names.size()-1)
        var powers=data.get("powers",[])
        for i in range(min(3,powers.size())): car_specs[i].power=float(powers[i])
