extends RefCounted


## Resolves a footer crest by path.
##
## The five items now live in scenes/components/NavBar.tscn, so their unique names
## belong to that scene's owner and no longer resolve from a screen root. The path
## itself is unchanged, and is what the navigation contract pins.
static func nav_button(screen: Node, button_name: String) -> BaseButton:
    var item_name := button_name.replace("Button", "Item")
    return screen.get_node(
        "SafeArea/Content/Navigation/NavigationRow/%s/%s" % [item_name, button_name]
    )


## Drops stream references before a screen is freed.
##
## These screens are instantiated outside the scene tree, so nothing ever runs the
## teardown that would normally release their audio. Godot then reports the stream as
## still in use at exit, which the test runner treats as a failure.
static func release_audio_streams(node: Node) -> void:
    if node is AudioStreamPlayer:
        node.stream = null
    for child in node.get_children():
        release_audio_streams(child)
