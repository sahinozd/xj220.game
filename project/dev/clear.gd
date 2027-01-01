extends Node
# --clear=FROM,TO: builds these circuits and counts the trees on or right beside the road
func begin(g,list:String):
	var q=list.split(","); var all=0
	for i in range(int(q[0]),int(q[1])+1):
		await g.load_circuit(i); var n=0; var least=1e9
		for c in g.world.crowns:
			var m=g.T.near(c.x,c.z); least=minf(least,m)
			if m<12.0: n+=1
		all+=n; print("CLEAR %2d %-20s trees on the road %3d, closest %.1f m"%[i,g.T.d.name,n,least])
	print("CLEAR total ",all); g.bye()
