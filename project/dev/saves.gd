extends SceneTree
# saves a season, reads it back, compares it and empties the slot again (only when slot 8 is free); also reads a season in the old form
func _initialize():
	var c=Career.new()
	c.name="Test ö 1"
	c.two=true
	for r in 3: c.finish([18,0]+range(1,18)+[19])
	c.money=50000
	c.enter(8)
	c.healths[1][3]=.42
	c.helped=true
	if Career.files()[7]!=null: print("SAVES slot 8 is in use, writing not tested")
	else:
		var ok=Career.write(7,c.pack())
		var d=Career.unpack(Career.files()[7])
		for k in Career.KEEP: if c.get(k)!=d.get(k): print("SAVES differs ",k,": ",c.get(k)," -> ",d.get(k))
		print("SAVES written ",ok," ",d.name," money ",d.money," at ",d.at," done ",d.done," points ",d.pts.get(18)," ",d.pts.get(0))
		Career.write(7,null)
		print("SAVES slot empty again ",Career.files()[7]==null)
	var old=Career.unpack({"name":"Old","money":4321,"at":2,"health":[1.0,1.0,.2,1.0,1.0,1.0,1.0,1.0],"regions":{0:{"best":1,"next":-1,"pts":{"You":27,"V. Kessler":12}},2:{"best":0,"next":1,"pts":{"You":9}}},"races":4,"won":2,"over":false})
	print("SAVES old form: money ",old.money," at ",old.at," next ",old.next," done ",old.done," points ",old.pts," gearbox ",old.healths[0][2]," choosing ",old.choosing())
	quit()
