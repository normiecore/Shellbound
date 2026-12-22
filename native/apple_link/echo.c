// Stands in for Apple on Linux, to test binding.c: whatever is asked comes back as something that happened.
#include "link.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char *waiting[64];
static int count;

bool link_ask(const char *what, const char *with) {
	if (strcmp(what, "nonsense") == 0 || count == 64) return false;
	size_t size = strlen(what) + strlen(with) + 32;
	char *text = malloc(size);
	snprintf(text, size, "{\"e\":\"%s\",\"with\":%s}", what, with);
	waiting[count++] = text;
	return true;
}

char *link_take(void) {
	if (count == 0) return NULL;
	char *first = waiting[0];
	memmove(waiting, waiting + 1, sizeof(char *) * --count);
	return first;
}
