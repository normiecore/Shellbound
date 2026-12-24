#pragma once
#import <Foundation/Foundation.h>
// Locks a short text so that one person can read it, with nothing but what is built into Apple's systems.
//   new_lock {}         -> {open, shut}  Two halves of a pair. `open` stays on the phone, anybody may have `shut`.
//   lock {shut, text}   -> {text}        Only whoever has the `open` that goes with it can read what comes out.
//   unlock {open, text} -> {text}
// All are text, the locked ones and the halves in base64. NULL if it can't be done.
NSDictionary *lock_ask(NSString *what, NSDictionary *with);
