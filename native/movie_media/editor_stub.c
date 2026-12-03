// The iPad features are registered by the target framework. Let the host editor
// import its extension manifest while the game is being staged for Xcode.
#include <gdextension_interface.h>
static void change_level(void *data, GDExtensionInitializationLevel level) {}
__attribute__((visibility("default"))) GDExtensionBool capy_movie_media_init(
		GDExtensionInterfaceGetProcAddress get_proc, GDExtensionClassLibraryPtr library,
		GDExtensionInitialization *initialization) {
	initialization->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	initialization->initialize = change_level;
	initialization->deinitialize = change_level;
	initialization->userdata = 0;
	return 1;
}
