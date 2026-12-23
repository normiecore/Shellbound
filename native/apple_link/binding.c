// Gives Godot one class, AppleLink, with two methods: ask(what, json) -> bool and take() -> json or "".
// Written against Godot's C interface (gdextension_interface.h from Godot 4.8), so it needs no other library.
#include "gdextension_interface.h"
#include "link.h"
#include <stdlib.h>
#include <stdio.h>

typedef struct { void *p; } Text;  // A Godot String or StringName, which is one pointer.

static GDExtensionClassLibraryPtr library;
static GDExtensionInterfaceStringNewWithUtf8Chars string_new;
static GDExtensionInterfaceStringNameNewWithUtf8Chars name_new;
static GDExtensionInterfaceStringToUtf8Chars string_out;
static GDExtensionInterfaceClassdbRegisterExtensionClass6 register_class;
static GDExtensionInterfaceClassdbUnregisterExtensionClass unregister_class;
static GDExtensionInterfaceClassdbRegisterExtensionClassMethod register_method;
static GDExtensionInterfaceClassdbConstructObject3 construct;
static GDExtensionInterfaceObjectSetInstance set_instance;
static GDExtensionPtrDestructor string_free, name_free;
static GDExtensionVariantFromTypeConstructorFunc from_string, from_bool;
static GDExtensionTypeFromVariantConstructorFunc to_string;

static char *c_text(GDExtensionConstStringPtr s) {
	GDExtensionInt n = string_out(s, NULL, 0);
	char *out = malloc(n + 1);
	string_out(s, out, n);
	out[n] = 0;
	return out;
}

static GDExtensionBool ask(GDExtensionConstStringPtr what, GDExtensionConstStringPtr with) {
	char *a = c_text(what), *b = c_text(with);
	GDExtensionBool known = link_ask(a, b);
	free(a);
	free(b);
	return known;
}

static Text take(void) {
	Text out;
	char *next = link_take();
	string_new(&out, next ? next : "");
	free(next);
	return out;
}

static void ask_ptr(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstTypePtr *args, GDExtensionTypePtr ret) {
	*(GDExtensionBool *)ret = ask(args[0], args[1]);
}

static void take_ptr(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstTypePtr *args, GDExtensionTypePtr ret) {
	Text next = take();
	string_free(ret);  // The place for the answer already holds an empty String.
	*(Text *)ret = next;
}

static void ask_call(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstVariantPtr *args, GDExtensionInt n, GDExtensionVariantPtr ret, GDExtensionCallError *error) {
	if (n != 2) {
		error->error = n < 2 ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
		error->expected = 2;
		return;
	}
	Text what, with;
	to_string(&what, (GDExtensionVariantPtr)args[0]);
	to_string(&with, (GDExtensionVariantPtr)args[1]);
	GDExtensionBool known = ask(&what, &with);
	string_free(&what);
	string_free(&with);
	from_bool(ret, &known);
	error->error = GDEXTENSION_CALL_OK;
}

static void take_call(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstVariantPtr *args, GDExtensionInt n, GDExtensionVariantPtr ret, GDExtensionCallError *error) {
	Text next = take();
	from_string(ret, &next);
	string_free(&next);
	error->error = GDEXTENSION_CALL_OK;
}

static GDExtensionObjectPtr create(void *u, GDExtensionBool notify) {
	fprintf(stderr, "TRACE create\n");
	static int instance;  // There is nothing to keep per object. Godot only needs it not to be NULL.
	Text parent, own;
	name_new(&parent, "Object");
	name_new(&own, "AppleLink");
	GDExtensionObjectPtr object = construct(&parent);
	set_instance(object, &own, &instance);
	name_free(&parent);
	name_free(&own);
	return object;
}

static void discard(void *u, GDExtensionClassInstancePtr i) {}

static void add_method(Text *class_name, const char *title, GDExtensionClassMethodCall call, GDExtensionClassMethodPtrCall ptr, GDExtensionVariantType gives, int arguments) {
	Text name, blank_name, blank, first, second;
	name_new(&name, title);
	name_new(&blank_name, "");
	string_new(&blank, "");
	name_new(&first, "what");
	name_new(&second, "with");
	GDExtensionPropertyInfo back = {gives, &blank_name, &blank_name, 0, &blank, 6};
	GDExtensionPropertyInfo in[2] = {{GDEXTENSION_VARIANT_TYPE_STRING, &first, &blank_name, 0, &blank, 6},
		{GDEXTENSION_VARIANT_TYPE_STRING, &second, &blank_name, 0, &blank, 6}};
	GDExtensionClassMethodArgumentMetadata plain[2] = {0};
	GDExtensionClassMethodInfo info = {0};
	info.name = &name;
	info.call_func = call;
	info.ptrcall_func = ptr;
	info.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT;
	info.has_return_value = 1;
	info.return_value_info = &back;
	info.argument_count = arguments;
	info.arguments_info = in;
	info.arguments_metadata = plain;
	register_method(library, class_name, &info);
	name_free(&name);
	name_free(&blank_name);
	string_free(&blank);
	name_free(&first);
	name_free(&second);
}

static void begin(void *u, GDExtensionInitializationLevel level) {
	fprintf(stderr, "TRACE begin %d\n", level);
	if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
	Text own, parent;
	name_new(&own, "AppleLink");
	name_new(&parent, "Object");
	GDExtensionClassCreationInfo6 info = {0};
	info.is_exposed = 1;
	info.create_instance_func = create;
	info.free_instance_func = discard;
	register_class(library, &own, &parent, &info);
	add_method(&own, "ask", ask_call, ask_ptr, GDEXTENSION_VARIANT_TYPE_BOOL, 2);
	add_method(&own, "take", take_call, take_ptr, GDEXTENSION_VARIANT_TYPE_STRING, 0);
	name_free(&own);
	name_free(&parent);
}

static void end(void *u, GDExtensionInitializationLevel level) {
	if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
	Text own;
	name_new(&own, "AppleLink");
	unregister_class(library, &own);
	name_free(&own);
}

__attribute__((visibility("default"))) GDExtensionBool apple_link_start(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *out) {
	fprintf(stderr, "TRACE start\n");
	library = lib;
	string_new = (GDExtensionInterfaceStringNewWithUtf8Chars)get("string_new_with_utf8_chars");
	name_new = (GDExtensionInterfaceStringNameNewWithUtf8Chars)get("string_name_new_with_utf8_chars");
	string_out = (GDExtensionInterfaceStringToUtf8Chars)get("string_to_utf8_chars");
	register_class = (GDExtensionInterfaceClassdbRegisterExtensionClass6)get("classdb_register_extension_class6");
	unregister_class = (GDExtensionInterfaceClassdbUnregisterExtensionClass)get("classdb_unregister_extension_class");
	register_method = (GDExtensionInterfaceClassdbRegisterExtensionClassMethod)get("classdb_register_extension_class_method");
	construct = (GDExtensionInterfaceClassdbConstructObject3)get("classdb_construct_object3");
	set_instance = (GDExtensionInterfaceObjectSetInstance)get("object_set_instance");
	GDExtensionInterfaceVariantGetPtrDestructor destructor = (GDExtensionInterfaceVariantGetPtrDestructor)get("variant_get_ptr_destructor");
	string_free = destructor(GDEXTENSION_VARIANT_TYPE_STRING);
	name_free = destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
	GDExtensionInterfaceGetVariantFromTypeConstructor from = (GDExtensionInterfaceGetVariantFromTypeConstructor)get("get_variant_from_type_constructor");
	GDExtensionInterfaceGetVariantToTypeConstructor to = (GDExtensionInterfaceGetVariantToTypeConstructor)get("get_variant_to_type_constructor");
	from_string = from(GDEXTENSION_VARIANT_TYPE_STRING);
	from_bool = from(GDEXTENSION_VARIANT_TYPE_BOOL);
	to_string = to(GDEXTENSION_VARIANT_TYPE_STRING);
	out->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	out->initialize = begin;
	out->deinitialize = end;
	return 1;
}
