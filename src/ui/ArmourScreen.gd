class_name ArmourScreen
extends RefCounted
## The Armourer's forge in Lastlight: every piece of the waking being's set, what state it is in, what
## it gives, and the three things the forge does. Mend makes a piece whole again. Change puts on another
## form of the piece that you have forged before. Reforge makes a tempered piece into its next form.
## Everything is paid from the bank.

const WIDTH := 1240.0


static func _icon(being: String, slot: String, form: int) -> Control:
	var tex := Assets.texture("icon_%s_t%d" % [Gear.asset(being, slot), maxi(form, 1)])
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(92, 92)
	holder.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.05, 0.07, 0.9), Color(1, 1, 1, 0.08), 6, 4))
	if tex != null:
		var pic := UI.picture(tex, Vector2(84, 84), false)
		pic.name = "Pic"
		holder.add_child(pic)
	return holder


static func open(main) -> Modal:
	var being: String = String(main.life.get("being", "knight"))
	var set_info: Dictionary = Gear.SETS[being]
	var st := Gear.state(being)
	var who: String = String(G.BEINGS[being]["name"])
	var m := Modal.make("THE ARMOURER'S FORGE", WIDTH, 0.8,
		"%s wears %s. Each piece is its own: it wears down under blows, breaks apart at nothing, and stays broken until it is mended here." % [who, set_info["set"]])
	var bank_l := UI.label("", 24, G.C_EMBER_HOT)
	m.add(bank_l)
	var whole_l := UI.wrapped("", 20, G.C_BONE, WIDTH - 60.0)
	m.add(whole_l)
	var rows: Dictionary = {}
	for slot in Gear.SLOTS:
		var row := UI.hbox(16)
		var icon_box := Control.new()
		icon_box.custom_minimum_size = Vector2(92, 92)
		row.add_child(icon_box)
		var words := UI.vbox(2)
		words.custom_minimum_size.x = 520.0
		var name_l := UI.label("", 25, G.C_BONE)
		var gift_l := UI.label("", 19, G.C_DIM)
		var temper_l := UI.label("", 19, G.C_DIM)
		words.add_child(name_l)
		words.add_child(gift_l)
		words.add_child(temper_l)
		row.add_child(words)
		var mend := UI.button("", Callable(), 20, 170.0)
		var change := UI.button("", Callable(), 20, 190.0)
		var reforge := UI.button("", Callable(), 20, 200.0)
		row.add_child(mend)
		row.add_child(change)
		row.add_child(reforge)
		m.add(row)
		rows[slot] = {"icon": icon_box, "name": name_l, "gift": gift_l, "temper": temper_l, "mend": mend, "change": change, "reforge": reforge, "form": -1}
	var mend_all := UI.button("", Callable(), 24, WIDTH - 60.0)
	m.add(mend_all)

	var refresh := func():
		var bank: int = int(Save.bank["embers"])
		bank_l.text = "%d embers banked" % bank
		var w: Dictionary = set_info["whole"]
		whole_l.text = "%s  ·  with all four worn and whole, %s.  %s" % [w["name"], w["text"],
			"It holds." if Gear.whole(st) else "It does not hold: %d of 4 are whole." % Gear.count_intact(st)]
		whole_l.add_theme_color_override("font_color", G.C_EMBER_HOT if Gear.whole(st) else G.C_DIM)
		for slot in Gear.SLOTS:
			var r: Dictionary = rows[slot]
			var f := Gear.form(st, slot)
			if int(r["form"]) != f:
				r["form"] = f
				for c in (r["icon"] as Control).get_children():
					c.queue_free()
				(r["icon"] as Control).add_child(_icon(being, slot, f))
			var broke := Gear.broken(st, slot)
			(r["name"] as Label).text = Gear.line(being, st, slot).split("  ·  ")[0] + "   " + ("BROKEN" if broke else "%d / %d" % [int(ceil(Gear.dur(st, slot))), int(Gear.dur_max(slot, maxi(f, 1)))])
			(r["name"] as Label).add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if broke else Gear.form_color(being, maxi(f, 1)))
			(r["gift"] as Label).text = ("Gives nothing while it is broken (whole: %s)" if broke else "%s") % Gear.gift_text(being, slot, maxi(f, 1))
			var need := Gear.temper_need(st, slot)
			var best := Gear.best(st, slot)
			if need <= 0:
				(r["temper"] as Label).text = "Its last form."
			elif Gear.ready(st, slot):
				(r["temper"] as Label).text = "Tempered: ready to become the %s." % Gear.piece_name(being, slot, best + 1)
			else:
				(r["temper"] as Label).text = "Temper %d / %d  ·  kills made while it is worn and whole" % [Gear.temper(st, slot), need]
			(r["temper"] as Label).add_theme_color_override("font_color", G.C_EMBER_HOT if Gear.ready(st, slot) else G.C_DIM)
			var cost := Gear.repair_cost(st, slot)
			(r["mend"] as Button).text = "Whole" if cost <= 0 else "Mend  ·  %d" % cost
			(r["mend"] as Button).disabled = cost <= 0 or bank < cost
			var other := Gear.next_owned(st, slot)
			(r["change"] as Button).text = "Only form" if other == f else "Wear %s" % Gear.ROMAN[other - 1]
			(r["change"] as Button).disabled = other == f
			var rc := Gear.reforge_cost(st, slot)
			(r["reforge"] as Button).text = "Last form" if need <= 0 else "Reforge  ·  %d" % rc
			(r["reforge"] as Button).disabled = not Gear.ready(st, slot) or bank < rc
		var all_cost := Gear.repair_all_cost(st)
		mend_all.text = "Everything worn is whole" if all_cost <= 0 else "Mend everything worn  ·  %d embers" % all_cost
		mend_all.disabled = all_cost <= 0 or bank < all_cost

	for slot in Gear.SLOTS:
		var s: String = slot
		var r: Dictionary = rows[slot]
		(r["mend"] as Button).pressed.connect(func():
			var cost := Gear.repair_cost(st, s)
			if cost > 0 and Save.spend(cost, "forge"):
				Gear.repair(st, s)
				Sfx.play("parry", -6.0, 0.7)
				main.gear_changed("mend", s)
			refresh.call())
		(r["change"] as Button).pressed.connect(func():
			var other := Gear.next_owned(st, s)
			if other != Gear.form(st, s) and Gear.change(st, s, other):
				Sfx.play("ui_open", -6.0)
				main.gear_changed("change", s)
			refresh.call())
		(r["reforge"] as Button).pressed.connect(func():
			var rc := Gear.reforge_cost(st, s)
			if Gear.ready(st, s) and Save.spend(rc, "forge"):
				Gear.reforge(st, s)
				Sfx.play("weapon", -3.0)
				main.gear_changed("reforge", s)
				main.hud.toast("%s forged." % Gear.worn_name(being, st, s), Gear.form_color(being, Gear.form(st, s)))
			refresh.call())
	mend_all.pressed.connect(func():
		var cost := Gear.repair_all_cost(st)
		if cost > 0 and Save.spend(cost, "forge"):
			Gear.repair_all(st)
			Sfx.play("parry", -6.0, 0.7)
			main.gear_changed("mend", "chest")
		refresh.call())
	m.add_close("Leave")
	refresh.call()
	m.focus_first()
	return m
