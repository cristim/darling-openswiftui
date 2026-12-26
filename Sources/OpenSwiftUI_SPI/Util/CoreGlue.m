//
//  CoreGlue.m
//  OpenSwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#include "CoreGlue.h"
#include <dlfcn.h>

#if OPENSWIFTUI_TARGET_OS_DARWIN
#include <dispatch/dispatch.h>

void abort_report_np(const char*, ...);

void* OpenSwiftUILibrary();
void * getOpenSwiftUIGlueClassSymbolLoc();
void * getOpenSwiftUIGlue2ClassSymbolLoc();

static void *lookupOpenSwiftUIGlueSymbol(const char *symbol) {
    void *ptr = NULL;
    void *library = OpenSwiftUILibrary();
    if (library != NULL) {
        ptr = dlsym(library, symbol);
    }
#if OPENSWIFTUI_DARLING
    if (ptr == NULL) {
        void *fallback = dlopen("/System/Library/Frameworks/SwiftUI.framework/SwiftUI", RTLD_LAZY | RTLD_LOCAL);
        if (fallback != NULL) {
            ptr = dlsym(fallback, symbol);
        }
    }
#endif
    if (ptr == NULL) {
        const char *error = dlerror();
        abort_report_np("%s", error != NULL ? error : symbol);
    }
    (void)dlerror();
    return ptr;
}

id _initializeCoreGlue() {
    void *location = getOpenSwiftUIGlueClassSymbolLoc();
    Class (*classFunc)(void) = (Class (*)(void))location;
    Class glueClass = classFunc();
    return [[glueClass alloc] init];
}

id _initializeCoreGlue2() {
    void *location = getOpenSwiftUIGlue2ClassSymbolLoc();
    Class (*classFunc)(void) = (Class (*)(void))location;
    Class glue2Class = classFunc();
    return [[glue2Class alloc] init];
}

void *getOpenSwiftUIGlueClassSymbolLoc() {
    static dispatch_once_t onceToken;
    static void *ptr;
    dispatch_once(&onceToken, ^{
        ptr = lookupOpenSwiftUIGlueSymbol("OpenSwiftUIGlueClass");
    });
    return ptr;
}

void *getOpenSwiftUIGlue2ClassSymbolLoc() {
    static dispatch_once_t onceToken;
    static void *ptr;
    dispatch_once(&onceToken, ^{
        ptr = lookupOpenSwiftUIGlueSymbol("OpenSwiftUIGlue2Class");
    });
    return ptr;
}


void* OpenSwiftUILibrary() {
    // Since we are staticlly linking OpenSwiftUI and OpenSwiftUICore into the final binary,
    // we can just use dlopen(NULL, RTLD_LAZY) to get the current macho binary handle
    return dlopen(NULL, RTLD_LAZY);
}

#endif
