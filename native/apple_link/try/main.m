// A bare app that asks apple.m to sign in to Game Center and prints what comes of it. See scripts/try-sign-in.sh.
@import UIKit;
#include "../link.h"

@interface Scene : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow *window;
@end
@implementation Scene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
	self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
	self.window.rootViewController = [UIViewController new];
	[self.window makeKeyAndVisible];
	printf("asking\n");
	printf("asked: %d\n", link_ask("start", "{}"));
	NSDate *from = NSDate.date;
	[NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
		char *next;
		while ((next = link_take())) {
			printf("after %.1f s: %s\n", -from.timeIntervalSinceNow, next);
			free(next);
		}
	}];
}
@end

@interface Try : UIResponder <UIApplicationDelegate>
@end
@implementation Try
- (UISceneConfiguration *)application:(UIApplication *)app configurationForConnectingSceneSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
	UISceneConfiguration *with = [[UISceneConfiguration alloc] initWithName:nil sessionRole:session.role];
	with.delegateClass = Scene.class;
	return with;
}
@end

int main(int count, char **words) {
	setvbuf(stdout, NULL, _IONBF, 0);
	printf("started\n");
	@autoreleasepool {
		return UIApplicationMain(count, words, nil, NSStringFromClass(Try.class));
	}
}
