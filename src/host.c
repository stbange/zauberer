#include "zauberer.h"
#include <SDL3/SDL.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static eng_runtime_t *active_runtime;
static char screen[32768];
static bool stream_realm_models;

/* Keep translation data in JSON. Escape every byte before passing a literal
 * into the Lua sandbox, including quotes, control bytes and UTF-8 sequences. */
static char *literal(char *out, const char *value) {
    *out++ = '"';
    while (*value) {
        unsigned c = (unsigned char)*value++;
        *out++ = '\\';
        *out++ = (char)('0' + c / 100);
        *out++ = (char)('0' + (c / 10) % 10);
        *out++ = (char)('0' + c % 10);
    }
    *out++ = '"';
    return out;
}

static bool load_language(eng_runtime_t *rt, const char *path, char *error, size_t cap) {
    size_t len = 0;
    char *raw = eng_vfs_read_all(eng_runtime_vfs(rt), path, &len);
    eng_arena_t arena;
    if (!raw || len > 1048576 || !eng_arena_init(&arena, len * 32 + 8192)) {
        free(raw);
        snprintf(error, cap, "Could not read the English text catalog");
        return false;
    }
    eng_json_val_t *root = eng_json_parse(&arena, raw, error, cap);
    bool ok = root && root->type == ENG_JSON_OBJ;
    char *chunk = malloc(len * 8 + 128);
    if (!chunk) ok = false;
    if (ok) {
        char *p = chunk + sprintf(chunk, "Words=Words or {} local values={");
        for (size_t i = 0; i < root->u.obj.len; i++) {
            eng_json_kv_t kv = root->u.obj.pairs[i];
            if (kv.val->type != ENG_JSON_STR) { ok = false; break; }
            *p++ = '['; p = literal(p, kv.key); *p++ = ']'; *p++ = '=';
            p = literal(p, kv.val->u.sval); *p++ = ',';
        }
        strcpy(p, "} for key,value in pairs(values) do Words[key]=value end");
        if (ok) ok = eng_runtime_exec_lua(rt, "English catalog", chunk, error, cap);
    }
    free(chunk);
    free(raw);
    eng_arena_destroy(&arena);
    return ok;
}

static bool load_script(eng_runtime_t *rt, const char *path, char *error, size_t cap) {
    char *source = eng_vfs_read_all(eng_runtime_vfs(rt), path, NULL);
    if (!source) {
        snprintf(error, cap, "Missing game module %.200s", path);
        return false;
    }
    bool ok = eng_runtime_exec_lua(rt, path, source, error, cap);
    free(source);
    return ok;
}

typedef bool (*resource_loader)(eng_runtime_t *, const char *, char *, size_t);

static bool load_sound(eng_runtime_t *rt, const char *row, char *error, size_t cap) {
    size_t count=strspn(row,"abcdefghijklmnopqrstuvwxyz0123456789_");
    if (count==0 || count>60 || row[count]!='|' || !row[count+1]) {
        snprintf(error,cap,"Invalid sound manifest entry");
        return false;
    }
    unsigned clip=eng_audio_load_vfs(eng_runtime_audio(rt),eng_runtime_vfs(rt),row+count+1);
    char command[160];
    snprintf(command,sizeof(command),"Sounds=Sounds or {} Sounds['%.*s']=%u",(int)count,row,clip);
    return eng_runtime_exec_lua(rt,"audio assets",command,error,cap);
}

static bool load_manifest(eng_runtime_t *rt, const char *path, resource_loader load, char *error, size_t cap) {
    eng_vfs_t *vfs = eng_runtime_vfs(rt);
    char *manifest = eng_vfs_read_all(vfs, path, NULL);
    if (!manifest) {
        snprintf(error, cap, "Missing %.200s", path);
        return false;
    }
    bool ok = true;
    char *line = manifest;
    while (ok && *line) {
        size_t length = strcspn(line, "\r\n");
        char *next = line + length;
        while (*next == '\r' || *next == '\n') next++;
        line[length] = '\0';
        if (length && line[0] != '#') ok = load(rt, line, error, cap);
        line = next;
    }
    free(manifest);
    return ok;
}

int za_set_realm_streaming(int enabled) {
    if (active_runtime) return 0;
    stream_realm_models = enabled != 0;
    return 1;
}

int za_realm_models_ready(int delivered) {
    if (!active_runtime) return 0;
    char result[160];
    const char *op = delivered ? "return tostring(RealmArt.complete_stream(true))"
                               : "return tostring(RealmArt.complete_stream(false))";
    return eng_runtime_exec_lua(active_runtime,"finish realm artwork",op,result,sizeof(result))
        && strcmp(result,"true")==0;
}

bool za_boot(eng_runtime_t *rt, char *error, size_t cap) {
    if (za_profile_root && !eng_vfs_mount(eng_runtime_vfs(rt), za_profile_root, 30, true)) {
        snprintf(error, cap, "Could not mount the campaign profile");
        return false;
    }
    if (!load_manifest(rt, "locales/catalogs.list", load_language, error, cap) ||
        !load_manifest(rt, "scripts/modules.list", load_script, error, cap)) return false;
    if (stream_realm_models && !eng_runtime_exec_lua(rt,"defer realm artwork","RealmArt.streaming=true",error,cap))
        return false;
    if (za_launch_world_seed >= 0) {
        char command[96];
        snprintf(command, sizeof(command), "Interface.launch_seed=%d", za_launch_world_seed);
        if (!eng_runtime_exec_lua(rt, "set launch seed", command, error, cap)) return false;
    }
    static const struct { const char *name; SDL_Scancode key; } bindings[] = {
        {"journal", SDL_SCANCODE_J}, {"read_map", SDL_SCANCODE_M}, {"back", SDL_SCANCODE_ESCAPE},
        {"next", SDL_SCANCODE_DOWN}, {"previous", SDL_SCANCODE_UP},
        {"confirm", SDL_SCANCODE_RETURN}, {"look_left", SDL_SCANCODE_Q},
        {"look_right", SDL_SCANCODE_R}, {"look_up", SDL_SCANCODE_PAGEUP},
        {"look_down", SDL_SCANCODE_PAGEDOWN}, {"read_help", SDL_SCANCODE_F2}
    };
    for (size_t i = 0; i < sizeof(bindings)/sizeof(bindings[0]); i++)
        eng_input_bind_key(eng_runtime_input(rt), bindings[i].name, bindings[i].key);
    if (!load_manifest(rt,"assets/audio/clips.list",load_sound,error,cap)) return false;
    if (!eng_runtime_boot_game(rt, error, cap)) return false;
    int window_count = 0;
    SDL_Window **windows = SDL_GetWindows(&window_count);
    if (windows && window_count > 0) {
        SDL_SetWindowTitle(windows[0], "Zauberer");
#ifdef __EMSCRIPTEN__
        /* The browser client fits the backing buffer. SDL must not resize it to the full CSS viewport. */
        SDL_SetWindowResizable(windows[0], false);
#endif
    }
    SDL_free(windows);
    active_runtime = rt;
    za_sight_reset();
    za_sight_sync(rt);
    return true;
}

void za_shutdown(eng_runtime_t *rt) {
    if (active_runtime == rt) { za_checkpoint(); active_runtime = NULL; stream_realm_models = false; }
    eng_runtime_destroy(rt);
}

int za_checkpoint(void) {
    char result[128];
    if (!active_runtime) return 0;
    return eng_runtime_exec_lua(active_runtime,"close checkpoint",
        "return tostring(not Interface.flush or Interface.flush())",result,sizeof(result)) && strcmp(result,"true")==0;
}

bool za_render(eng_runtime_t *rt, char *error, size_t cap) {
    eng_xr_t *xr = eng_runtime_xr(rt);
    if (eng_xr_is_active(xr)) {
        eng_camera_t *camera = eng_runtime_camera(rt);
        eng_vec3_t floor = camera->pos;
        floor.y -= 1.62f;
        eng_vec3_t forward = eng_quat_rotate_v3(camera->rot, eng_v3(0, 0, -1));
        float yaw = atan2f(-forward.x, -forward.z) / ENG_DEG2RAD;
        eng_xr_sync_frame(xr, floor, eng_quat_from_euler_deg(eng_v3(0, yaw, 0)), eng_runtime_input(rt));
        za_sight_sync(rt);
    }
    return eng_runtime_render(rt, error, cap);
}

bool za_step(eng_runtime_t *rt, float dt, char *error, size_t cap) {
    /* Immersive frames own the clock during a WebXR session. */
    if (eng_xr_is_active(eng_runtime_xr(rt))) return true;
    za_sight_sync(rt);
    return eng_runtime_step(rt, dt, error, cap);
}

void za_look(float dx, float dy) {
    if (!active_runtime || !isfinite(dx) || !isfinite(dy)) return;
    char expression[128];
    snprintf(expression, sizeof(expression), "Interface.look(%.4f,%.4f)", dx, dy);
    eng_runtime_exec_lua(active_runtime, "look", expression, NULL, 0);
}

void za_ray(float x, float z, float dx, float dz) {
    if (!active_runtime || !isfinite(x+z+dx+dz)) return;
    char expression[180];
    snprintf(expression, sizeof(expression), "Interface.ray(%.4f,%.4f,%.4f,%.4f)", x,z,dx,dz);
    eng_runtime_exec_lua(active_runtime, "point", expression, NULL, 0);
}

void za_mute(int muted) {
    if (active_runtime) eng_audio_set_bus_gain(eng_runtime_audio(active_runtime), ENG_BUS_MASTER, muted ? 0.0f : 1.0f);
}

int za_flat_size(int width, int height) {
    if (!active_runtime || eng_xr_is_active(eng_runtime_xr(active_runtime))) return 0;
    return eng_platform_set_size(eng_runtime_platform(active_runtime), width, height);
}

void za_xr_size(int width, int height) {
    if (active_runtime && width > 0 && height > 0)
        eng_renderer_resize(eng_runtime_renderer(active_runtime), width, height);
}

void za_xr_step(float dt, float side, float forward) {
    if (!active_runtime || !isfinite(dt) || dt <= 0) return;
    if (!isfinite(side) || !isfinite(forward)) side = forward = 0.0f;
    char movement[112];
    snprintf(movement, sizeof(movement), "Interface.xr_side,Interface.xr_forward=%.5g,%.5g",
             fmaxf(-1.0f, fminf(1.0f, side)), fmaxf(-1.0f, fminf(1.0f, forward)));
    eng_runtime_exec_lua(active_runtime, "headset walking", movement, NULL, 0);
    eng_input_t *input = eng_runtime_input(active_runtime);
    eng_input_begin_frame(input, dt);
    eng_input_poll_sdl(input, eng_runtime_platform(active_runtime));
    char error[256];
    if (!eng_runtime_step(active_runtime, dt, error, sizeof(error))) fprintf(stderr, "%s\n", error);
}

const char *za_snapshot(void) {
    if (!active_runtime) return "";
    za_sight_sync(active_runtime);
    if (!eng_runtime_exec_lua(active_runtime, "read interface",
            "return Interface.snapshot()", screen, sizeof(screen))) return "";
    return screen;
}

int za_choose(int index) {
    if (!active_runtime || index < -8) return 0;
    za_sight_sync(active_runtime);
    char command[96], result[160];
    snprintf(command, sizeof(command), "return tostring(Interface.choose(%d))", index);
    return eng_runtime_exec_lua(active_runtime, "player action", command, result, sizeof(result))
        && strcmp(result, "true") == 0;
}

int za_new_game(int seed) {
    if (!active_runtime || seed < -1 || seed > ZA_MAX_WORLD_SEED) return 0;
    char command[96], result[160];
    if (seed == -1) strcpy(command, "return tostring(Interface.new_game())");
    else snprintf(command, sizeof(command), "return tostring(Interface.new_game(%d))", seed);
    return eng_runtime_exec_lua(active_runtime, "start a new game", command, result, sizeof(result))
        && strcmp(result, "true") == 0;
}
