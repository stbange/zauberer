#include "zauberer.h"
#include <SDL3/SDL_filesystem.h>
#include <stdio.h>
#ifndef __EMSCRIPTEN__
#ifdef _WIN32
#include <windows.h>
static HANDLE profile_lock = INVALID_HANDLE_VALUE;
#else
#include <fcntl.h>
#include <sys/file.h>
#include <unistd.h>
static int profile_lock = -1;
#endif
#endif

const char *za_profile_root;

bool za_profile_open(const char *directory) {
    char path[4096];
    if (!directory || !*directory || za_profile_root ||
        snprintf(path, sizeof(path), "%s/.zauberer.lock", directory) >= (int)sizeof(path) ||
        !SDL_CreateDirectory(directory)) return false;
#ifndef __EMSCRIPTEN__
#ifdef _WIN32
    wchar_t wide[4096];
    if (!MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, path, -1, wide, 4096)) return false;
    profile_lock = CreateFileW(wide, GENERIC_READ | GENERIC_WRITE, 0, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (profile_lock == INVALID_HANDLE_VALUE) return false;
#else
    profile_lock = open(path, O_RDWR | O_CREAT, 0600);
    if (profile_lock < 0) return false;
    if (flock(profile_lock, LOCK_EX | LOCK_NB) != 0) {
        close(profile_lock);
        profile_lock = -1;
        return false;
    }
#endif
#endif
    za_profile_root = directory;
    return true;
}

void za_profile_close(void) {
    if (!za_profile_root) return;
#ifndef __EMSCRIPTEN__
#ifdef _WIN32
    CloseHandle(profile_lock);
    profile_lock = INVALID_HANDLE_VALUE;
#else
    close(profile_lock);
    profile_lock = -1;
#endif
#endif
    za_profile_root = NULL;
}
