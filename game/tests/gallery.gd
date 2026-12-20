extends SceneTree

const Gallery=preload("res://ui/gallery.gd")
var checks:=0
var failures:=0

func expect(ok: bool,why: String):
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func _initialize():
	verify.call_deferred()

func verify():
	var view=Gallery.new()
	expect(view.loaded.is_empty() and view.jobs.is_empty(),"lazy resource map")
	for key in Gallery.ARENAS+Gallery.FILES.keys():
		expect(ResourceLoader.exists(view.path(key)),"exported file "+key)
	view.prepare_home()
	expect(view.jobs.has("sky") and view.jobs.has("item"),"parallel home textures")
	var before:int=view.jobs.size()
	view.request("sky")
	expect(view.jobs.size()==before,"deduplicate request")
	var city:Texture2D=view.sheet("sky")
	expect(city!=null and city==view.sheet("sky") and not view.jobs.has("sky"),"first draw completes pending load")
	view.prepare_arena(3,[6,7,8,3,4,5])
	expect(not "sea" in view.queue and "sunspire" in view.queue,"upcoming battlefield only")
	# Simulate going straight into battle while the atlases are warming.
	view.sheet("sunspire")
	for tick in range(2500):
		view.pump()
		if view.jobs.is_empty() and view.queue.is_empty():
			break
		await process_frame
	expect(view.jobs.is_empty() and view.queue.is_empty(),"threaded loading finishes")
	for key in ["sky","item","rift","guard","sand","sunspire","elite","vanguard"]:
		expect(view.loaded.has(key) and view.loaded[key]!=null,"warm "+key)
	for key in ["solar","lunar","cog","sea","glacier","caldera"]:
		expect(not view.loaded.has(key),"delay hidden page "+key)
	view.trim(["sky","item"])
	expect(view.loaded.size()==2 and view.loaded.sky==city,"trim inactive atlases")
	expect(view.sheet("guard")!=null,"reload after warning")
	view.prepare_arena(1,[0,1,2,3,4,5])
	view.pump()
	view.finish()
	expect(view.jobs.is_empty() and view.queue.is_empty(),"clean close mid-loading")
	# Release the final texture references before tearing down the SceneTree.
	# A threaded load can finish on this very frame.
	view.trim([])
	city=null
	await process_frame
	await process_frame
	expect(view.loaded.is_empty(),"no retained textures at shutdown")
	print("GALLERY ",checks," checks, ",failures," failures")
	quit(int(failures>0))
