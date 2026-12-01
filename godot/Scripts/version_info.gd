extends Node

const VERSION_FILE: String = "res://Resources/version_info.txt"
const PLATFORMS: Array[ String ] = [ "web", "linux", "windows", "macos", "ios" ]

var commit = "local"
var build_type = "local"
var version = "v0.0.0"
var suffix = "local"

func _ready() -> void:
	var version_info = FileAccess.get_file_as_string( VERSION_FILE )
	var vlines = version_info.split("\n")
	
	for l in vlines:
		print( l )
		var p = l.split("=")
		if p.size() != 2:
			print("Skipping %s" % l)
			continue
		match p[ 0 ]:
			"commit": self.commit = p[ 1 ]
			"build_type": self.build_type = p[ 1 ]
			"version": self.version = p[ 1 ]
			"suffix": self.suffix = p[ 1 ]
			_:
				pass
	
func print() -> void:
	print( "Version    : %s" % [ self.version ] )
	print( "Commit     : %s" % [ self.commit ] )
	print( "Build type : %s" % [ self.build_type ] )
	print( "Suffix     : %s" % [ self.suffix ] )

# Returns the build type without its leading platform, e.g. "classic" for "macos-classic".
func build_type_without_platform() -> String:
	var parts = self.build_type.split( "-" )
	if !PLATFORMS.has( parts[ 0 ] ):
		return self.build_type
	parts.remove_at( 0 )
	return "-".join( parts )
