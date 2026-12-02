#ifndef ZAUBERER_H
#define ZAUBERER_H

#include <engine/engine.h>

bool za_boot(eng_runtime_t *rt, char *error, size_t capacity);
void za_shutdown(eng_runtime_t *rt);
void za_sight_sync(eng_runtime_t *rt);
void za_sight_reset(void);
int za_checkpoint(void);
bool za_render(eng_runtime_t *rt, char *error, size_t capacity);
bool za_step(eng_runtime_t *rt, float dt, char *error, size_t capacity);
void za_look(float dx, float dy);
void za_ray(float x, float z, float dx, float dz);
/* Controller ray in reference-space metres. A pulse cancels (0), previews (1) or commits (2). */
void za_mute(int muted);
int za_flat_size(int width, int height);
void za_xr_size(int width, int height);
void za_xr_step(float dt, float side, float forward);
void za_ui_begin_frame(eng_ui_t *ui, int width, int height, float x, float y, bool down, float wheel);
uint32_t za_hud_render(eng_ui_t *ui);
void za_help(eng_ui_t *ui, const eng_runtime_t *rt);
const char *za_snapshot(void);
int za_choose(int index);
int za_new_game(int seed);
int za_set_realm_streaming(int enabled);
int za_realm_models_ready(int delivered);
int za_launch(int argc, char **argv);
bool za_profile_open(const char *directory);
void za_profile_close(void);
extern const char *za_profile_root;
enum { ZA_MAX_WORLD_SEED = 1000000000 };
extern int za_launch_world_seed;
#endif
