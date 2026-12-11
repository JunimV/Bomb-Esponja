extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var a=load("res://arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	for n in 50:
		a.reset()
		for q in a.boxes:
			assert(a.boxes[Vector2i(12,10)-q]==a.boxes[q])
			assert(not a.items.has(q))
		assert(a.walls.size()==30)
		assert(a.clear_cell(Vector2i(1,0)))
		assert(a.clear_cell(Vector2i(12,9)))
	a.boxes.clear()
	a.state="play"
	a.place(0)
	a.players[0].pos=Vector2i(2,0)
	a.place(0)
	assert(a.bombs.size()==1)
	a.players[0].cap=2
	a.place(0)
	a.boxes[Vector2i(3,0)]=2
	a.explode(Vector2i.ZERO)
	assert(a.bombs.is_empty())
	assert(a.fire.has(Vector2i(2,2)))
	assert(not a.fire.has(Vector2i(4,0)))
	assert(a.items[Vector2i(3,0)]==2)
	a.reset()
	a.state="play"
	a.boxes.clear()
	a.place(0)
	a.players[0].glove=true
	a.punch(a.players[0])
	assert(a.flights.has(Vector2i(3,0)) and a.bombs.is_empty())
	a.place(0)
	assert(a.bombs.is_empty())
	a._physics_process(0.2)
	assert(a.flights.size()==1 and not a.clear_cell(Vector2i(3,0)))
	a._physics_process(0.18)
	assert(a.flights.is_empty())
	assert(is_equal_approx(a.bombs[Vector2i(3,0)].ttl,1.87))
	assert(a.bombs.has(Vector2i(3,0)))
	a.bombs[Vector2i(3,0)].dir=Vector2i.RIGHT
	a._physics_process(0.016)
	assert(a.bombs.has(Vector2i(4,0)))
	a.reset()
	a.state="play"
	a.place(0)
	a.place(1)
	a._physics_process(2.3)
	assert(a.state=="end" and a.score==[0,0])
	a.reset()
	a.state="play"
	a.place(0)
	a._physics_process(2.3)
	assert(a.score==[0,1])
	a.state="play"
	a.sync_pads([2,7])
	a.sync_pads([7])
	assert(a.state=="pause" and a.pads==[-1,7])
	a.sync_pads([7,8])
	assert(a.pads==[8,7])
	var enter=InputEventKey.new()
	enter.keycode=KEY_ENTER
	enter.pressed=true
	a.state="end"
	a._input(enter)
	assert(a.state=="play" and a.players[0].alive and a.players[1].alive)
	print("TESTES OK")
	for out in a.audio.values(): out.stop()
	a.queue_free()
	await create_timer(0.2).timeout
	quit()
