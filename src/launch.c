#include "zauberer.h"
#include <SDL3/SDL.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int za_launch_world_seed = -1;

int za_launch(int argc, char **argv) {
    const char *base = SDL_GetBasePath();
    char *game_path = NULL, *default_profile = NULL;
    const char *profile = NULL;
    char seed_text[32];
    char **args = SDL_calloc((size_t)argc + 8, sizeof(*args));
    if (!args || !base || SDL_asprintf(&game_path, "%sgame", base) < 0) {
        SDL_free(args);
        return 1;
    }
    int used = 1, world_seed = -1, result = 1;
    bool seeded = false, explicit_game = false, explicit_root = false;
    args[0] = argv[0];
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--profile") == 0 && i + 1 < argc) {
            profile = argv[++i];
        } else if (strcmp(argv[i], "--world-seed") == 0) {
            const char *text = i + 1 < argc ? argv[++i] : "";
            char *end;
            long value = strtol(text, &end, 10);
            if (*text < '0' || *text > '9' || *end || value > ZA_MAX_WORLD_SEED) {
                fprintf(stderr, "--world-seed requires a whole number from 0 to %d.\n", ZA_MAX_WORLD_SEED);
                goto cleanup;
            }
            world_seed = (int)value;
        } else {
            if (strcmp(argv[i], "--seed") == 0) seeded = true;
            if (strcmp(argv[i], "--game") == 0) explicit_game = true;
            if (strcmp(argv[i], "--repo-root") == 0) explicit_root = true;
            args[used++] = argv[i];
        }
    }
    if (!explicit_root) { args[used++] = "--repo-root"; args[used++] = (char *)base; }
    if (!explicit_game) { args[used++] = "--game"; args[used++] = game_path; }
    if (!seeded) {
        SDL_Time now = 0;
        SDL_GetCurrentTime(&now);
        snprintf(seed_text, sizeof(seed_text), "%" PRIu64, (uint64_t)now ^ SDL_GetPerformanceCounter());
        args[used++] = "--seed";
        args[used++] = seed_text;
    }
    if (!profile) {
        default_profile = SDL_GetPrefPath("Zauberer", "Zauberer");
        profile = default_profile;
    }
    if (za_profile_open(profile)) {
        za_launch_world_seed = world_seed;
        result = eng_cli_run(used, args);
        za_launch_world_seed = -1;
        za_profile_close();
    } else {
        fputs("Could not open the campaign profile for exclusive writing.\n", stderr);
    }
cleanup:
    SDL_free(default_profile);
    SDL_free(game_path);
    SDL_free(args);
    return result;
}
