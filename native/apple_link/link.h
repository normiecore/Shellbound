// What the Godot side (binding.c) needs from whichever backend is built in: apple.m on iPhone, echo.c in tests on Linux.
#pragma once
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif
// Asks for something to be done. `with` is a JSON object. False means the name is not known here.
bool link_ask(const char *what, const char *with);
// The next thing that has happened, as a JSON object the caller frees, or NULL.
char *link_take(void);
#ifdef __cplusplus
}
#endif
