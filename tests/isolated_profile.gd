extends RefCounted
## Only the child process may create synthetic v1/v2 files under their real names.


static func ready(tree: SceneTree) -> bool:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--isolated-v2":
		if args[1].get_file().begins_with("garden-save-v2") and OS.get_user_data_dir().begins_with(args[1] + "/"):
			return true
		push_error("FAIL: user:// is outside the disposable test directory")
		tree.quit(1)
		return false
	var sandbox := DirAccess.create_temp("garden-save-v2")
	if sandbox == null:
		push_error("FAIL: could not create an isolated user directory")
		tree.quit(1)
		return false
	var directory := sandbox.get_current_dir()
	for variable in ["APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"]:
		OS.set_environment(variable, directory)
	var output := []
	var code := OS.execute(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://").trim_suffix("/"),
		"--script", tree.get_script().resource_path, "--", "--isolated-v2", directory,
	], output, true)
	for line in output:
		print(line)
	tree.quit(int(code != 0))
	return false
