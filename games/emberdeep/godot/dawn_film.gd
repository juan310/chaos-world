extends RefCounted
static func shots(full:bool)->Array:
	var out:=[]
	var list:=["elyndra","mercy","instinct","sacred","wings","awaken","dream","mirror","twins"]
	if full: list=["elyndra"]
	for id in list:
		out.append(["Wick's End",1.6,.5,Vector2.ZERO,id,{"story":id,"dawnfilm":new(),"full":full,"wait":900}])
	return out

func run(m,f,folder:String)->bool:
	m._film_t+=1
	var t:int=m._film_t
	var s=m.cut
	if t<4: return false
	var j:=t-4
	if j==0: print("DAWN ",s.film_info())
	if t==19: print("DAWN music ",f.story," ",m.music.mood," ",m.music._voices[m.music._front].playing)
	if f.full:
		if j>=roundi(s._len*12): return finish(m)
		s.seek(float(j)/12.)
		capture(m.get_viewport(),folder,f.story,j)
	else:
		if j>=s._shots.size()*6: return finish(m)
		var shot:int=j/6
		s.seek(34.0 if f.story=="elyndra" and shot==7 else s.shot_time(shot))
		if j%6==4: capture(m.get_viewport(),folder,f.story,shot)
	return false

func finish(m)->bool:
	if m._film_i==m._film_list.size()-1:
		m.music.film_on=false
		for v in m.music._voices:
			v.stop()
			v.stream=null
	return true

func capture(vp:Viewport,folder:String,id:String,j:int):
	await RenderingServer.frame_post_draw
	var im:=vp.get_texture().get_image()
	im.resize(1152,648,Image.INTERPOLATE_LANCZOS)
	im.save_jpg("%s/%s_%03d.jpg"%[folder,id,j],.93)
