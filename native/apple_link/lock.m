#import <Security/Security.h>
#import "lock.h"

static SecKeyAlgorithm const HOW = kSecKeyAlgorithmECIESEncryptionCofactorVariableIVX963SHA256AESGCM;

static NSString *written(SecKeyRef key) {
	NSData *data = key ? CFBridgingRelease(SecKeyCopyExternalRepresentation(key, NULL)) : nil;
	return [data base64EncodedStringWithOptions:0];
}

static SecKeyRef half(id text, BOOL open) CF_RETURNS_RETAINED {
	NSData *data = [text isKindOfClass:NSString.class] ? [[NSData alloc] initWithBase64EncodedString:text options:0] : nil;
	if (!data) return NULL;
	NSDictionary *about = @{(id)kSecAttrKeyType: (id)kSecAttrKeyTypeECSECPrimeRandom, (id)kSecAttrKeySizeInBits: @256,
		(id)kSecAttrKeyClass: (id)(open ? kSecAttrKeyClassPrivate : kSecAttrKeyClassPublic)};
	return SecKeyCreateWithData((__bridge CFDataRef)data, (__bridge CFDictionaryRef)about, NULL);
}

NSDictionary *lock_ask(NSString *what, NSDictionary *with) {
	if ([what isEqualToString:@"new_lock"]) {
		NSDictionary *about = @{(id)kSecAttrKeyType: (id)kSecAttrKeyTypeECSECPrimeRandom, (id)kSecAttrKeySizeInBits: @256};
		SecKeyRef open = SecKeyCreateRandomKey((__bridge CFDictionaryRef)about, NULL);
		SecKeyRef shut = open ? SecKeyCopyPublicKey(open) : NULL;
		NSString *one = written(open), *other = written(shut);
		if (open) CFRelease(open);
		if (shut) CFRelease(shut);
		return one && other ? @{@"open": one, @"shut": other} : nil;
	}
	if (![with[@"text"] isKindOfClass:NSString.class]) return nil;
	if ([what isEqualToString:@"lock"]) {
		SecKeyRef shut = half(with[@"shut"], NO);
		if (!shut) return nil;
		NSData *text = [with[@"text"] dataUsingEncoding:NSUTF8StringEncoding];
		NSData *out = CFBridgingRelease(SecKeyCreateEncryptedData(shut, HOW, (__bridge CFDataRef)text, NULL));
		CFRelease(shut);
		return out ? @{@"text": [out base64EncodedStringWithOptions:0]} : nil;
	}
	if ([what isEqualToString:@"unlock"]) {
		NSData *text = [[NSData alloc] initWithBase64EncodedString:with[@"text"] options:0];
		SecKeyRef open = text ? half(with[@"open"], YES) : NULL;
		if (!open) return nil;
		NSData *out = CFBridgingRelease(SecKeyCreateDecryptedData(open, HOW, (__bridge CFDataRef)text, NULL));
		CFRelease(open);
		NSString *said = out ? [[NSString alloc] initWithData:out encoding:NSUTF8StringEncoding] : nil;
		return said ? @{@"text": said} : nil;
	}
	return nil;
}
