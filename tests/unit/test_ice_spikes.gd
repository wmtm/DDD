extends GutTest
## Effet visuel « Pics de glace » : bornes demandées par l'auteur, sur beaucoup de graines.

const SEEDS := 300


func _effect(s: int) -> IceSpikes:
	var e := IceSpikes.new()
	e.auto_play = false
	autofree(e)
	e.setup(s)
	return e


func test_spikes_stay_in_the_requested_ranges() -> void:
	for s in SEEDS:
		var e := _effect(s)
		var big := e.spikes.filter(func(p: Dictionary) -> bool: return p["size"] == 1.0)
		assert_eq(big.size(), 1, "un seul grand pic")
		assert_eq(big[0]["pos"], Vector2.ZERO, "au centre")
		assert_between(rad_to_deg(big[0]["angle"]), -4.0, 4.0)
		assert_between(e.spikes.size() - 1, 2, 3)
		for p in e.spikes:
			if p["size"] == 1.0:
				continue
			assert_between(float(p["size"]), 0.15, 0.25)
			assert_between(absf(rad_to_deg(p["angle"])), 0.0, 4.0)
			assert_true(p["angle"] * p["pos"].x >= 0.0, "penché vers l'extérieur")
			assert_true(absf(p["pos"].x) / 128.0 + absf(p["pos"].y) / 64.0 <= 1.0, "dans la case")


func test_crosses_life_and_oscillation() -> void:
	for s in SEEDS:
		var e := _effect(s)
		assert_between(e.sparks.size(), 1, 3)
		for c in e.sparks:
			var life := float(c["life"])
			assert_between(life, 1.0, 1.5)
			assert_almost_eq(e.spark_size(c, 0.0), 0.0, 0.001)
			assert_almost_eq(e.spark_size(c, life), 0.0, 0.001)
			var t := 0.2
			while t < life - 0.2:
				assert_between(e.spark_size(c, t), 0.599, 1.001)
				t += 0.05


func test_growth_slows_down_at_the_end() -> void:
	var e := _effect(1)
	assert_almost_eq(e.spike_growth(0.0), 0.0, 0.001)
	assert_gt(e.spike_growth(0.11), 0.8, "déjà presque grand à mi-chemin")
	assert_almost_eq(e.spike_growth(0.22), 1.0, 0.001)


func test_same_seed_same_drawing_and_it_ends() -> void:
	var a := _effect(IceSpikes.seed_for(Vector2i(3, 4), 7))
	var b := _effect(IceSpikes.seed_for(Vector2i(3, 4), 7))
	assert_eq(a.spikes, b.spikes)
	assert_eq(a.sparks, b.sparks)
	watch_signals(a)
	for i in 100:
		a.advance(1.0 / 60.0)
	assert_signal_emit_count(a, "finished", 1)
