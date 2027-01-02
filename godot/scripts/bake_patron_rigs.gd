extends SceneTree
## Build-time tool: identical mesh/skin/pose metadata to the original runtime
## generator, saved as compressed native Godot resources for both exports.
func _initialize():
	call_deferred("bake")
func bake():
	var err:=DirAccess.make_dir_recursive_absolute(PatronRig.BAKED_DIR)
	if err!=OK:
		push_error("Cannot create baked rig directory: "+str(err));quit(1);return
	var count:int=0
	for theme in range(ShiftState.VENUES.size()):
		for variant in range(2):
			if not bake_one(theme,variant,PatronRig.standard_height(variant)):
				quit(1);return
			count+=1
	if not bake_one(7,0,2.17):
		quit(1);return
	print("PASS: ",count+1," production patron/bartender rigs baked.")
	quit()
func bake_one(theme:int,variant:int,height:float)->bool:
	var art:Texture2D=load("res://assets/realistic/patron_%d_%d.webp"%[theme,variant])
	var entry:Dictionary=PatronRig._build_rig(art,height,theme,variant)
	var resource:=Resource.new()
	resource.set_meta("rig",entry)
	var path:String=PatronRig.baked_path(theme,variant,height)
	var err:=ResourceSaver.save(resource,path,ResourceSaver.FLAG_COMPRESS)
	if err!=OK:
		push_error("Cannot save baked rig: "+path+" "+str(err));return false
	return true
