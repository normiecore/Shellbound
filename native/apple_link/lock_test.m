// Runs on the Mac that builds the link: what one phone locks, the right phone opens and another can't.
#import "lock.h"

static int failed = 0;
static void check(BOOL good, NSString *what) {
	printf("%s  %s\n", good ? "ok    " : "FAILED", what.UTF8String);
	if (!good) failed = 1;
}

int main(void) {
	@autoreleasepool {
		NSString *key = @"K7QF2MWTXK7QF2MWTXK7QF2M";
		NSDictionary *ann = lock_ask(@"new_lock", @{}), *ben = lock_ask(@"new_lock", @{});
		check(ann && ben && ![ann[@"shut"] isEqual:ben[@"shut"]], @"two pairs");
		check([ann[@"shut"] length] == 88, @"the half that is given out is 88 letters, as core/visits.gd expects");
		NSString *locked = lock_ask(@"lock", @{@"shut": ben[@"shut"] ?: @"", @"text": key})[@"text"];
		check(locked.length > 80 && locked.length < 400, [NSString stringWithFormat:@"%lu letters when locked", (unsigned long)locked.length]);
		check([lock_ask(@"unlock", @{@"open": ben[@"open"] ?: @"", @"text": locked ?: @""})[@"text"] isEqual:key], @"Ben opens it");
		check(!lock_ask(@"unlock", @{@"open": ann[@"open"] ?: @"", @"text": locked ?: @""}), @"Ann can't");
		check(!lock_ask(@"unlock", @{@"open": ben[@"shut"] ?: @"", @"text": locked ?: @""}), @"nor can anybody with the half that is given out");
		for (id bad in @[@"", @"x", @"????", @5, @[], NSNull.null]) {
			check(!lock_ask(@"lock", @{@"shut": bad, @"text": key}) && !lock_ask(@"unlock", @{@"open": ben[@"open"] ?: @"", @"text": bad})
				&& !lock_ask(@"unlock", @{@"open": bad, @"text": locked ?: @""}), [NSString stringWithFormat:@"nothing comes of %@", bad]);
		}
	}
	return failed;
}
