/* MIT. Measure the same update, world rendering and HUD as the native game. */
#include "zauberer.h"
#include <SDL3/SDL.h>
#include <SDL3/SDL_opengl.h>
#include <stdio.h>
#include <stdlib.h>

int za_profile_scene(char **args) {
    const int width = atoi(args[2]), height = atoi(args[3]), frames = atoi(args[4]);
    if (width < 1 || height < 1 || frames < 1) return 1;
    char game_dir[4096], error[512] = {0};
    snprintf(game_dir, sizeof(game_dir), "%s/game", args[0]);
    if (!za_profile_open(args[1])) return 1;
    eng_runtime_cfg_t cfg = eng_runtime_default_cfg();
    cfg.repo_root = args[0];
    cfg.game_dir = game_dir;
    cfg.width = width;
    cfg.height = height;
    cfg.seed = 42;
    cfg.headless = false;
    eng_runtime_t *rt = eng_runtime_create(&cfg);
    eng_ui_t *ui = NULL;
    FILE *out = NULL;
    int result = 1;
    if (!rt || !za_boot(rt, error, sizeof(error))) goto finish;
    ui = eng_ui_create();
    if (!ui) goto finish;
    out = fopen(args[5], "w");
    if (!out) goto finish;
    eng_platform_t *plat = eng_runtime_platform(rt);
    eng_renderer_t *renderer = eng_runtime_renderer(rt);
    eng_input_t *input = eng_runtime_input(rt);
    typedef const GLubyte *(APIENTRY *get_string_fn)(GLenum);
    get_string_fn get_string = (get_string_fn)SDL_GL_GetProcAddress("glGetString");
    if (!get_string || !get_string(GL_RENDERER)) {
        fprintf(stderr, "The benchmark requires an active OpenGL context.\n");
        goto finish;
    }
    SDL_GL_SetSwapInterval(0);
    int swap_interval = -1;
    SDL_GL_GetSwapInterval(&swap_interval);
    fprintf(out, "#renderer=%s\n#swap_interval=%d\n", (const char *)get_string(GL_RENDERER), swap_interval);
    fprintf(out, "frame_us,render_us,submitted,batches,instanced,frustum,pocket,occluded\n");
    const double us = 1e6 / (double)SDL_GetPerformanceFrequency();
    for (int frame = -12; frame < frames; ++frame) {
        Uint64 start = SDL_GetPerformanceCounter();
        float dt = eng_platform_begin_frame(plat);
        eng_input_begin_frame(input, dt);
        eng_input_poll_sdl(input, plat);
        if (!za_step(rt, dt, error, sizeof(error))) goto finish;
        int w, h, pw, ph;
        eng_platform_get_size(plat, &w, &h);
        eng_platform_get_pixel_size(plat, &pw, &ph);
        eng_renderer_resize(renderer, pw, ph);
        Uint64 render_start = SDL_GetPerformanceCounter();
        if (!za_render(rt, error, sizeof(error))) goto finish;
        Uint64 render_end = SDL_GetPerformanceCounter();
        za_ui_begin_frame(ui, w, h, 0, 0, false, 0);
        eng_ui_set_fb_size(ui, pw, ph);
        za_hud_render(ui);
        eng_platform_swap(plat);
        Uint64 finish_time = SDL_GetPerformanceCounter();
        eng_render_stats_t stats = eng_renderer_stats(renderer);
        if (frame >= 0) fprintf(out, "%.2f,%.2f,%u,%u,%u,%u,%u,%u\n",
            (finish_time-start)*us, (render_end-render_start)*us, stats.submitted_items,
            stats.draw_batches, stats.instanced_draws, stats.culled_frustum, stats.culled_pocket, stats.culled_occluded);
    }
    result = 0;
finish:
    if (result && *error) fprintf(stderr, "%s\n", error);
    if (out) fclose(out);
    if (ui) eng_ui_destroy(ui);
    if (rt) za_shutdown(rt);
    za_profile_close();
    return result;
}
