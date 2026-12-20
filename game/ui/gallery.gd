extends RefCounted

# Keep cold-start dependencies to the user's actual home screen. Sprite pages
# and arenas are retained after first use, until a memory warning.
const ARENAS=["pass","glacier","caldera","sunspire"]
const FILES={
	"oath":"oaths","vanguard":"vanguard","sand":"sandpack","solar":"dawnstars",
	"lunar":"moonstars","cog":"gearstars","isle":"isles","guard":"guard",
	"rift":"rift","item":"relics","portrait":"portraits","elite":"ascended",
	"sea":"voyage","sky":"citadel","dawn":"dawn","rampart":"rampart"
}
var loaded:={}
var jobs:={}
var queue:=[]

func path(key: String) -> String:
	return "res://art/%s.png"%FILES.get(key,key)

func request(key: String):
	if key in loaded or key in jobs:
		return
	var file:=path(key)
	if ResourceLoader.load_threaded_request(file,"Texture2D")==OK:
		jobs[key]=file

func sheet(key: String) -> Texture2D:
	if key not in loaded:
		# A tap before the background job completes must still paint the full UI.
		if key in jobs:
			loaded[key]=ResourceLoader.load_threaded_get(jobs[key])
			jobs.erase(key)
		if loaded.get(key)==null:
			loaded[key]=load(path(key))
	return loaded[key]

func prepare_home():
	request("sky")
	request("item")
	request("portrait")

func prepare_arena(region: int, team: Array):
	queue=[ARENAS[region],"rampart","rift"]
	if region==3:
		queue.append("sand")
	for k in team:
		var key:="guard" if k<6 else "vanguard"
		if not key in queue:
			queue.append(key)
	queue.append("elite")

func pump():
	for key in jobs.keys():
		if ResourceLoader.load_threaded_get_status(jobs[key])!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			sheet(key)
	# Queue only one next-screen atlas at a time to leave room for UI draws.
	while jobs.is_empty() and not queue.is_empty():
		request(queue.pop_front())

func trim(keep: Array):
	queue.clear()
	for key in loaded.keys():
		if not key in keep:
			loaded.erase(key)

func finish():
	queue.clear()
	for key in jobs.keys():
		sheet(key)
