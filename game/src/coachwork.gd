extends RefCounted
const S=preload("shapes.gd")

# A rounded rectangle section with a soft crown along the long edges.
# Normals are evaluated across neighbouring sections to keep reflections continuous.
static func rim(row,steps):
	var y=row[0]
	var w=row[1]
	var nose=row[2]
	var tail=row[3]
	var radius=minf(row[4],minf(w,(tail-nose)*0.5))
	var points=[]
	for i in 4:
		var x=1 if i in [0,1] else -1
		var z=1 if i in [1,2] else -1
		var c=Vector3(x*(w-radius),y,tail-radius if z==1 else nose+radius)
		for j in steps+1:
			var a=PI*0.5*(i-1+j/float(steps))
			points.append(c+Vector3(cos(a)*radius,0,sin(a)*radius))
	return points

static func loft(o,rows,mat,steps=6):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings=rows.map(func(row): return rim(row,steps))
	var n=rings[0].size()
	var normals=[]
	for i in rows.size():
		var line=[]
		for j in n:
			var north=rings[mini(rows.size()-1,i+1)][j]-rings[i][j]
			var south=rings[i][j]-rings[maxi(0,i-1)][j]
			var right=rings[i][(j+1)%n]-rings[i][j]
			var left=rings[i][j]-rings[i][j-1]
			line.append((north.normalized()+south.normalized()).cross(right.normalized()+left.normalized()).normalized())
		normals.append(line)
	for i in rows.size()-1:
		for j in n:
			var k=(j+1)%n
			for v in [[i,j],[i,k],[i+1,k],[i,j],[i+1,k],[i+1,j]]:
				st.set_normal(normals[v[0]][v[1]])
				st.add_vertex(rings[v[0]][v[1]])
	for i in [0,rows.size()-1]:
		for j in n:
			var k=(j+1)%n
			for v in [Vector3(0,rows[i][0],(rows[i][2]+rows[i][3])*0.5),rings[i][k if i==0 else j],rings[i][j if i==0 else k]]:
				st.set_normal(Vector3.DOWN if i==0 else Vector3.UP)
				st.add_vertex(v)
	st.index()
	return S.add(o,st.commit(),Vector3.ZERO,mat)

static func line(o,start,end,size,mat,segments=8):
	var obj=S.cyl(o,(start+end)/2,size,start.distance_to(end),mat,-1,segments)
	obj.quaternion=Quaternion(Vector3.UP,(end-start).normalized())
	return obj

static func ring(o,p,inside,outside,mat,rot=Vector3.ZERO):
	var mesh=TorusMesh.new()
	mesh.inner_radius=inside
	mesh.outer_radius=outside
	mesh.rings=48
	mesh.ring_segments=10
	return S.add(o,mesh,p,mat,rot)
