extends Node2D

@onready var raketa: Sprite2D = $Raketa
@onready var ui_label: Label = $UI

# Základní vlastnosti hráče
var rychlost_rakety: float = 520.0
var skore: int = 0
var zivoty: int = 3
var hra_skoncila: bool = false
var je_leveling_up: bool = false

# Systém úrovní a XP
var uroven: int = 1
var xp_aktualni: int = 0
var xp_potrebne: int = 150 # Zvýšený základ pro těžší levelování

# Vylepšení (Upgrades) a jejich MAX levely
var kadence: float = 0.28             # Začínáme pomaleji
var uroven_kulomet: int = 1
var max_uroven_kulomet: int = 5

var uroven_spread: int = 1            # 1 = jeden, 2 = dva, 3 = tři lasery
var max_uroven_spread: int = 3

# Seznamy objektů
var strely: Array = []
var asteroidy: Array = []

# Časovače
var cas_strelby: float = 0.0
var cas_spawnu: float = 0.0
var interval_spawnu: float = 0.8
var obtiznost_cas: float = 0.0

var velikost_okna: Vector2

func _ready() -> void:
	velikost_okna = get_viewport_rect().size
	RenderingServer.set_default_clear_color(Color(0.02, 0.02, 0.05))
	
	raketa.position = Vector2(velikost_okna.x / 2.0, velikost_okna.y - 80.0)
	raketa.scale = Vector2(0.7, 0.7)
	aktualizuj_ui()

func aktualizuj_ui() -> void:
	if je_leveling_up or hra_skoncila:
		return
		
	var delka_baru: int = 10
	var zaplneno: int = int((float(xp_aktualni) / float(xp_potrebne)) * delka_baru)
	zaplneno = clamp(zaplneno, 0, delka_baru)
	
	var bar_text: String = "["
	for k in range(delka_baru):
		if k < zaplneno:
			bar_text += "█"
		else:
			bar_text += "░"
	bar_text += "]"

	ui_label.text = "SKÓRE: %d  |  ŽIVOTY: %d  |  LVL %d %s (%d/%d)\n[WASD/Šipky] Pohyb  |  [MEZERNÍK] Střelba  |  [U] Cheat" % [
		skore, zivoty, uroven, bar_text, xp_aktualni, xp_potrebne
	]

func _process(delta: float) -> void:
	if hra_skoncila or je_leveling_up:
		return

	# Zvyšování obtížnosti časem
	obtiznost_cas += delta
	interval_spawnu = max(0.15, 0.8 - (obtiznost_cas * 0.008)) # Spawnuje se rychleji a rychleji

	# --- 1. POHYB RAKETY ---
	var smer = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): smer.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): smer.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): smer.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): smer.y += 1
	
	if smer != Vector2.ZERO:
		raketa.position += smer.normalized() * rychlost_rakety * delta

	raketa.position.x = clamp(raketa.position.x, 30, velikost_okna.x - 30)
	raketa.position.y = clamp(raketa.position.y, 30, velikost_okna.y - 30)

	# --- 2. STŘELBA ---
	cas_strelby += delta
	if Input.is_key_pressed(KEY_SPACE) and cas_strelby >= kadence:
		vystrel()
		cas_strelby = 0.0

	# --- 3. SPAWN NEPŘÁTEL ---
	cas_spawnu += delta
	if cas_spawnu >= interval_spawnu:
		vytvor_asteroid()
		cas_spawnu = 0.0

	# --- 4. CHEAT (U) ---
	if Input.is_physical_key_pressed(KEY_U):
		pridat_xp(xp_potrebne)

	# --- 5. POHYB STŘEL ---
	for i in range(strely.size() - 1, -1, -1):
		var strela = strely[i]
		var rychlost_vektor = strela.get_meta("vektor") as Vector2
		strela.position += rychlost_vektor * delta
		
		if strela.position.y < -30 or strela.position.x < -30 or strela.position.x > velikost_okna.x + 30:
			strela.queue_free()
			strely.remove_at(i)

	# --- 6. POHYB NEPŘÁTEL A KOLIZE ---
	var nasobic_rychlosti_nepratel = 1.0 + (obtiznost_cas / 50.0) # Nepřátelé létají časem rychleji

	for i in range(asteroidy.size() - 1, -1, -1):
		var ast = asteroidy[i]
		var v = ast.get_meta("rychlost_vec") as Vector2
		ast.position += (v * nasobic_rychlosti_nepratel) * delta
		ast.rotation += ast.get_meta("rotace") * delta
		
		var znicen = false
		for j in range(strely.size() - 1, -1, -1):
			var paprsek = strely[j]
			if paprsek.position.distance_to(ast.position) < 38.0:
				var hp = ast.get_meta("hp") - 1
				paprsek.queue_free()
				strely.remove_at(j)
				
				if hp <= 0:
					vytvor_efekt_vybuchu(ast.position, ast.modulate)
					ast.queue_free()
					asteroidy.remove_at(i)
					
					var max_hp = ast.get_meta("max_hp")
					skore += 10 * max_hp
					pridat_xp(12 * max_hp) # Méně XP za kill
					znicen = true
					break
				else:
					ast.set_meta("hp", hp)
					vytvor_efekt_vybuchu(paprsek.position, Color(1, 1, 0.5))
					ast.modulate = Color(2.0, 2.0, 2.0)
					var t = create_tween()
					t.tween_property(ast, "modulate", ast.get_meta("barva"), 0.1)
					break
		
		if znicen: continue

		if ast.position.distance_to(raketa.position) < 42.0:
			vytvor_efekt_vybuchu(ast.position, Color(1, 0, 0))
			ast.queue_free()
			asteroidy.remove_at(i)
			
			zivoty -= 1
			aktualizuj_ui()
			
			raketa.modulate = Color(1, 0.2, 0.2)
			var t = create_tween()
			t.tween_property(raketa, "modulate", Color(1, 1, 1), 0.3)
			
			if zivoty <= 0: konec_hry()

		elif ast.position.y > velikost_okna.y + 60:
			ast.queue_free()
			asteroidy.remove_at(i)

# Logika zbraní s postupným vylepšováním
func vystrel() -> void:
	if uroven_spread == 1:
		vytvor_jednu_strelu(raketa.position + Vector2(0, -30), Vector2(0, -950))
	elif uroven_spread == 2:
		# Dvě střely vedle sebe
		vytvor_jednu_strelu(raketa.position + Vector2(-15, -20), Vector2(-80, -950))
		vytvor_jednu_strelu(raketa.position + Vector2(15, -20), Vector2(80, -950))
	elif uroven_spread >= 3:
		# Tři střely (klasický rozptyl)
		vytvor_jednu_strelu(raketa.position + Vector2(0, -30), Vector2(0, -950))
		vytvor_jednu_strelu(raketa.position + Vector2(-20, -15), Vector2(-280, -900))
		vytvor_jednu_strelu(raketa.position + Vector2(20, -15), Vector2(280, -900))

func vytvor_jednu_strelu(pos: Vector2, rychlost_vektor: Vector2) -> void:
	var strela = Sprite2D.new()
	strela.texture = raketa.texture
	strela.scale = Vector2(0.1, 0.45)
	strela.modulate = Color(0.2, 1.0, 0.5)
	strela.position = pos
	strela.set_meta("vektor", rychlost_vektor)
	strela.rotation = rychlost_vektor.angle() + PI/2 # Natočení střely po směru letu
	add_child(strela)
	strely.append(strela)

func vytvor_asteroid() -> void:
	var ast = Sprite2D.new()
	ast.texture = raketa.texture
	
	var r = randf()
	var hp = 1
	var rychlost_vec = Vector2.ZERO
	var barva = Color(0.8, 0.5, 0.2)
	var skala = 0.8

	if r < 0.25:
		barva = Color(1.0, 0.25, 0.25)
		skala = 0.65
		hp = 1 + int(obtiznost_cas / 60.0)
		var start_pos = Vector2(randf_range(40, velikost_okna.x - 40), -40)
		var smer_k_hraci = (raketa.position - start_pos).normalized()
		rychlost_vec = smer_k_hraci * randf_range(350.0, 500.0)
		ast.position = start_pos
	elif r < 0.55:
		barva = Color(0.65, 0.35, 0.9)
		skala = 1.35
		hp = 3 + int(obtiznost_cas / 20.0) # Zvyšování HP rychleji
		rychlost_vec = Vector2(0, randf_range(160.0, 260.0))
		ast.position = Vector2(randf_range(40, velikost_okna.x - 40), -40)
	else:
		barva = Color(0.8, 0.5, 0.2)
		skala = randf_range(0.7, 1.0)
		hp = 1 + int(obtiznost_cas / 80.0)
		rychlost_vec = Vector2(0, randf_range(250.0, 450.0))
		ast.position = Vector2(randf_range(40, velikost_okna.x - 40), -40)

	ast.scale = Vector2(skala, skala)
	ast.modulate = barva
	ast.set_meta("rychlost_vec", rychlost_vec)
	ast.set_meta("rotace", randf_range(-4.0, 4.0))
	ast.set_meta("hp", hp)
	ast.set_meta("max_hp", hp)
	ast.set_meta("barva", barva)
	
	add_child(ast)
	asteroidy.append(ast)

func pridat_xp(castka: int) -> void:
	xp_aktualni += castka
	if xp_aktualni >= xp_potrebne:
		xp_aktualni -= xp_potrebne
		uroven += 1
		xp_potrebne = int(xp_potrebne * 1.5) # Každý level vyžaduje o 50% víc XP
		spustit_level_up()
	else:
		aktualizuj_ui()

func spustit_level_up() -> void:
	je_leveling_up = true
	
	# Dynamický text podle dosaženého levelu abilit
	var text_kulomet = "[1] Rychlejší střelba (LVL %d/%d)" % [uroven_kulomet + 1, max_uroven_kulomet] if uroven_kulomet < max_uroven_kulomet else "[1] Rychlejší střelba (MAX)"
	var text_spread = "[2] Více střel (LVL %d/%d)" % [uroven_spread + 1, max_uroven_spread] if uroven_spread < max_uroven_spread else "[2] Více střel (MAX)"
	var text_zivot = "[3] Oprava lodě (+1 Život)"
	
	ui_label.text = "=== LEVEL UP! (ÚROVEŇ %d) ===\nVyber si vylepšení:\n\n%s\n%s\n%s" % [uroven, text_kulomet, text_spread, text_zivot]

func _unhandled_input(event: InputEvent) -> void:
	if hra_skoncila and event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()
		return
		
	if je_leveling_up and event is InputEventKey and event.pressed:
		if event.keycode == KEY_1 and uroven_kulomet < max_uroven_kulomet:
			uroven_kulomet += 1
			kadence -= 0.045
			ukoncit_level_up()
		elif event.keycode == KEY_2 and uroven_spread < max_uroven_spread:
			uroven_spread += 1
			ukoncit_level_up()
		elif event.keycode == KEY_3:
			zivoty += 1
			ukoncit_level_up()

func ukoncit_level_up() -> void:
	je_leveling_up = false
	aktualizuj_ui()

func vytvor_efekt_vybuchu(pos: Vector2, barva: Color) -> void:
	var castice = Sprite2D.new()
	castice.texture = raketa.texture
	castice.position = pos
	castice.modulate = barva
	castice.scale = Vector2(0.5, 0.5)
	add_child(castice)
	
	var t = create_tween()
	t.parallel().tween_property(castice, "scale", Vector2(1.4, 1.4), 0.2)
	t.parallel().tween_property(castice, "modulate:a", 0.0, 0.2)
	t.tween_callback(castice.queue_free)

func konec_hry() -> void:
	hra_skoncila = true
	raketa.hide()
	ui_label.text = "GAME OVER!\nDosáhl jsi Úrovně: %d  |  Konečné Skóre: %d\nZmáčkni [R] pro novou hru." % [uroven, skore]
