#include "zauberer.h"
#include <SDL3/SDL.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define NK_INCLUDE_FIXED_TYPES
#define NK_INCLUDE_STANDARD_IO
#define NK_INCLUDE_STANDARD_VARARGS
#define NK_INCLUDE_DEFAULT_ALLOCATOR
#define NK_INCLUDE_VERTEX_BUFFER_OUTPUT
#define NK_INCLUDE_FONT_BAKING
#define NK_INCLUDE_DEFAULT_FONT
#include "nuklear.h"
#ifndef _WIN32
#include <fcntl.h>
#include <sys/file.h>
#include <unistd.h>
#endif

#define CHECK(x) do { if (!(x)) { fprintf(stderr, "%s:%d: %s\n", __FILE__, __LINE__, #x); return 1; } } while (0)

static bool write_file(const char *root, const char *name, const char *data) {
    char path[4096];
    snprintf(path, sizeof(path), "%s/%s", root, name);
    return SDL_SaveFile(path, data, strlen(data));
}

static int test_profile(const char *root) {
    char long_name[4200], lock_name[4096], occupied[4096];
    memset(long_name, 'z', sizeof(long_name) - 1);
    long_name[sizeof(long_name)-1] = 0;
    CHECK(!za_profile_open(NULL) && !za_profile_open("") && !za_profile_open(long_name));
    CHECK(za_profile_open(root) && !za_profile_open(root));
    za_profile_close();
    za_profile_close();
    snprintf(occupied, sizeof(occupied), "%s/ordinary-file", root);
    CHECK(write_file(root,"ordinary-file","occupied") && !za_profile_open(occupied));
    snprintf(lock_name, sizeof(lock_name), "%s/.zauberer.lock", root);
#ifndef _WIN32
    int other = open(lock_name, O_RDWR);
    CHECK(other >= 0 && flock(other, LOCK_EX | LOCK_NB) == 0);
    CHECK(!za_profile_open(root));
    CHECK(close(other) == 0);
    CHECK(SDL_RemovePath(lock_name) && SDL_CreateDirectory(lock_name));
    CHECK(!za_profile_open(root));
    CHECK(SDL_RemovePath(lock_name));
#endif
    return 0;
}

static int test_runtime(const char *root, const char *repo) {
    eng_runtime_cfg_t cfg = eng_runtime_default_cfg();
    char dir[4096], engine_root[4096], error[512], reply[256];
    snprintf(engine_root,sizeof(engine_root),"%s/engine",repo);
    cfg.repo_root=engine_root; cfg.game_dir=root; cfg.headless=true;
    cfg.width=640; cfg.height=360;
    eng_runtime_t *rt=eng_runtime_create(&cfg);
    CHECK(rt != NULL);
    CHECK(!za_realm_models_ready(1) && za_set_realm_streaming(1));
    CHECK(!za_choose(1) && !za_new_game(0) && !*za_snapshot() && !za_checkpoint() && !za_flat_size(320, 180));
    za_mute(1); za_ray(0,0,0,1); za_look(0,0); za_xr_size(0,-4); za_xr_step(0,0,0);
    CHECK(!za_boot(rt,error,sizeof(error)));
    snprintf(dir,sizeof(dir),"%s/locales",root); CHECK(SDL_CreateDirectory(dir));
    snprintf(dir,sizeof(dir),"%s/scripts",root); CHECK(SDL_CreateDirectory(dir));
    CHECK(write_file(root,"locales/catalogs.list","locales/en.json\nlocales/en-lore.json\n"));
    CHECK(!za_boot(rt,error,sizeof(error)));
    CHECK(write_file(root,"locales/en.json","[1]") && !za_boot(rt,error,sizeof(error)));
    CHECK(write_file(root,"locales/en.json","{\"bad\":1}") && !za_boot(rt,error,sizeof(error)));
    CHECK(write_file(root,"locales/en.json","{\"hello\":\"Tower\\n\\\"shelf\\\"\"}"));
    CHECK(write_file(root,"locales/en-lore.json","{}") && !za_boot(rt,error,sizeof(error)));
    CHECK(strstr(error,"modules.list"));
    CHECK(write_file(root,"scripts/modules.list","# art\r\n\nscripts/unit.lua\r\n"));
    CHECK(!za_boot(rt,error,sizeof(error)) && strstr(error,"unit.lua"));
    CHECK(write_file(root,"scripts/unit.lua","function broken(") && !za_boot(rt,error,sizeof(error)));
    CHECK(write_file(root,"scripts/unit.lua","Interface={look=function(x,y) seen=x+y end, ray=function(x,z,dx,dz) pointed=x+z+dx+dz end,"
        "choose=function(i) return i==1 or i==61 end,snapshot=function() return screen end,"
        "new_game=function(i) return i==nil or i==0 or i==1000000000 end}; screen='{}';"
        "RealmArt={complete_stream=function(ok) return RealmArt.streaming and ok end}"));
    snprintf(dir,sizeof(dir),"%s/assets/audio",root); CHECK(SDL_CreateDirectory(dir));
    CHECK(write_file(root,"assets/audio/clips.list","broken line") && !za_boot(rt,error,sizeof(error)));
    CHECK(write_file(root,"assets/audio/clips.list","wind|assets/wind.wav"));
    CHECK(write_file(root,"scripts/main.lua","function init() error('fixture init') end") && !za_boot(rt,error,sizeof(error)));
    CHECK(write_file(root,"scripts/main.lua","function init() end function update(dt) ticks=(ticks or 0)+1 end function draw() end"));
    CHECK(za_profile_open(root));
    CHECK(za_boot(rt,error,sizeof(error)));
    CHECK(!za_set_realm_streaming(0) && za_realm_models_ready(1) && !za_realm_models_ready(0));
    CHECK(eng_runtime_exec_lua(rt,"escaped","return Words.hello",reply,sizeof(reply)) && !strcmp(reply,"Tower\n\"shelf\""));
    CHECK(za_choose(1) && !za_choose(2) && !za_choose(-9) && !za_choose(49) && za_choose(61) && !za_choose(62) && za_checkpoint());
    CHECK(za_new_game(-1) && za_new_game(0) && za_new_game(ZA_MAX_WORLD_SEED)
          && !za_new_game(11) && !za_new_game(-2) && !za_new_game(ZA_MAX_WORLD_SEED + 1));
    za_look(NAN,0); za_look(4,8); za_ray(0,0,NAN,1); za_ray(2,3,4,5);
    CHECK(eng_runtime_exec_lua(rt,"look and ray","return tostring(seen+pointed)",reply,sizeof(reply)) && !strcmp(reply,"26"));
    CHECK(!za_flat_size(0, 180) && za_flat_size(320, 180));
    int width, height;
    eng_platform_get_size(eng_runtime_platform(rt), &width, &height);
    CHECK(width == 320 && height == 180);
    za_mute(0); za_mute(1); za_xr_step(.02f,.25f,-.5f); za_xr_step(NAN,0,0); za_xr_size(640,360);
    CHECK(eng_runtime_exec_lua(rt,"headset axes",
          "return tostring(Interface.xr_side+Interface.xr_forward)",reply,sizeof(reply)) &&
          !strcmp(reply,"-0.25"));
    CHECK(za_step(rt,.02f,error,sizeof(error)) && za_render(rt,error,sizeof(error)));
    eng_xr_pose_t head = {0};
    head.tracked=true; head.rot.w=1; head.pos.y=1.62f;
    eng_xr_eye_t eyes[2] = {0}; eng_xr_hand_t hands[2] = {0};
    eng_xr_submit_frame_state(eng_runtime_xr(rt),1,&head,eyes,hands);
    CHECK(!za_flat_size(640, 400));
    CHECK(za_step(rt,.02f,error,sizeof(error)) && za_render(rt,error,sizeof(error)));
    za_sight_sync(rt);
    CHECK(eng_runtime_exec_lua(rt,"eyes without a view","return tostring(SpellView.untracked)",reply,sizeof(reply)) && !strcmp(reply,"true"));
    eng_xr_set_mode(eng_runtime_xr(rt),ENG_XR_FIRST_PERSON);
    for (int i=0;i<2;++i) {
        eyes[i].view=eng_mat4_identity();
        eyes[i].view.m[12]=i==0 ? .032f : -.032f;
        eyes[i].view.m[13]=-1.25f;
        eyes[i].proj=eng_mat4_perspective(80*ENG_DEG2RAD,1,.05f,140);
    }
    eng_xr_submit_frame_state(eng_runtime_xr(rt),1,&head,eyes,hands);
    eng_xr_sync_frame(eng_runtime_xr(rt),eng_v3(2,0,-4),eng_quat_identity(),NULL);
    za_sight_sync(rt);
    CHECK(eng_runtime_exec_lua(rt,"seated eye midpoint",
        "return tostring(#SpellView.eyes[1]==24 and #SpellView.eyes[2]==24 and math.abs(SpellView.x-2)<.0001 and math.abs(SpellView.y-1.25)<.0001 and math.abs(SpellView.z+4)<.0001)",
        reply,sizeof(reply)) && !strcmp(reply,"true"));
    za_sight_sync(rt);
    hands[0].pose.tracked=true;hands[0].pose.pos=eng_v3(-.25f,1.25f,-.50f);
    eng_xr_submit_frame_state(eng_runtime_xr(rt),1,&head,eyes,hands);
    za_sight_sync(rt);
    CHECK(eng_runtime_exec_lua(rt,"left grip beneath the lantern handle",
        "return tostring(SpellView.left_grip.x==-0.25 and SpellView.left_grip.y==1.25 and SpellView.left_grip.z==-0.5)",
        reply,sizeof(reply)) && !strcmp(reply,"true"));
    hands[0].pose.pos.z=-1.25f;
    eng_xr_submit_frame_state(eng_runtime_xr(rt),1,&head,eyes,hands);za_sight_sync(rt);
    CHECK(eng_runtime_exec_lua(rt,"hand motion with stationary eyes","return tostring(SpellView.left_grip.z==-1.25)",reply,sizeof(reply)) && !strcmp(reply,"true"));
    hands[0].pose.pos.x=NAN;
    eng_xr_submit_frame_state(eng_runtime_xr(rt),1,&head,eyes,hands);za_sight_sync(rt);
    CHECK(eng_runtime_exec_lua(rt,"lost grip","return tostring(SpellView.left_grip==nil)",reply,sizeof(reply)) && !strcmp(reply,"true"));
    eng_xr_end_session(eng_runtime_xr(rt));
    CHECK(za_flat_size(390,844));
    za_sight_sync(rt);
    CHECK(eng_runtime_exec_lua(rt,"portrait sight","return tostring(SpellView.eyes==nil and SpellView.vertical>1 and SpellView.horizontal<.6)",
        reply,sizeof(reply)) && !strcmp(reply,"true"));
    eng_ui_t *hud=eng_ui_create();
    CHECK(hud);
    za_help(hud,rt);
    const char *documents[] = {"{}", "not-json",
        "{\"panel\":true,\"place\":\"Tower\",\"title\":\"Still\",\"body\":\"Mass\\n0.5 kg\","
        "\"options\":[\"Boil\",\"Mix\"],\"focus\":2,\"notice\":\"Measured\"}",
        "{\"panel\":true,\"alive\":true,\"toolbar\":{\"back\":\"Back\",\"map\":\"Map\",\"help\":\"Help\",\"journal\":\"Journal\"},"
        "\"map\":{\"road\":[{\"x\":0,\"y\":0},{\"x\":1,\"y\":1}],"
        "\"markers\":[{\"x\":0.5,\"y\":0.5}],\"player\":{\"yaw\":45},\"north\":\"N\"}}",
        "{\"panel\":false,\"title\":\"Case\",\"options\":[\"Open\"]}"};
    for (size_t i=0;i<sizeof(documents)/sizeof(documents[0]);i++) {
        char set[1024]; snprintf(set,sizeof(set),"screen=[[%s]]",documents[i]);
        CHECK(eng_runtime_exec_lua(rt,"screen fixture",set,error,sizeof(error)));
        CHECK(!strcmp(za_snapshot(),documents[i]));
        za_ui_begin_frame(hud,1024,768,20,30,i==0,0);
        za_hud_render(hud);
    }
    const char *long_menu =
        "function lexicon(f) screen='{\"mode\":\"parts\",\"panel\":true,\"focus\":'..f..',\"options\":['"
        "..string.rep('\"Word\",',59)..'\"Last\"]}' end lexicon(1)";
    CHECK(eng_runtime_exec_lua(rt,"long lexicon",long_menu,error,sizeof(error)));
    za_ui_begin_frame(hud,640,400,0,0,false,0); za_hud_render(hud);
    struct nk_window *folio=nk_window_find(eng_ui_nk(hud),"Zauberer");
    CHECK(folio && folio->scrollbar.y==0);
    CHECK(eng_runtime_exec_lua(rt,"last word","lexicon(60)",error,sizeof(error)));
    za_ui_begin_frame(hud,640,400,0,0,false,0); za_hud_render(hud);
    CHECK(folio->scrollbar.y>1000);
    CHECK(eng_runtime_exec_lua(rt,"first word","lexicon(1)",error,sizeof(error)));
    za_ui_begin_frame(hud,640,400,0,0,false,0); za_hud_render(hud);
    CHECK(folio->scrollbar.y<32);
    eng_ui_destroy(hud);
    CHECK(eng_runtime_exec_lua(rt,"failing tick","update=function() error('bad tick') end",error,sizeof(error)));
    za_xr_step(.01f,0,0);
    while (eng_vfs_mount(eng_runtime_vfs(rt),root,0,false)) { }
    CHECK(!za_boot(rt,error,sizeof(error)) && strstr(error,"mount"));
    za_shutdown(rt);
    CHECK(!*za_snapshot());
    za_profile_close();
    return 0;
}

int za_mix_package_audio(const char *game_dir, const char *destination, const char *const *paths, int count);

int za_profile_scene(char **args);

int main(int argc, char **argv) {
    if (argc==8 && strcmp(argv[1],"--measure-frames")==0) return za_profile_scene(argv+2);
    if (argc==4 && strcmp(argv[1],"--mix-package-wind")==0) {
        const char *wind = "assets/audio/winter_wind.wav";
        return za_mix_package_audio(argv[2],argv[3],&wind,1);
    }
    if (argc>=5 && strcmp(argv[1],"--mix-package-audio")==0)
        return za_mix_package_audio(argv[2],argv[3],(const char *const *)(argv+4),argc-4);
    CHECK(argc==3);
    SDL_Time now;
    CHECK(SDL_GetCurrentTime(&now));
    char root[4096];
    snprintf(root,sizeof(root),"%s/%llu",argv[2],(unsigned long long)now);
    CHECK(!test_profile(root) && !test_runtime(root,argv[1]));
    char *explicit_args[]={"Zauberer","--profile",root,"--game",argv[1],"--repo-root",argv[1],"--seed","3","--version"};
    CHECK(za_launch(10,explicit_args)==0);
    CHECK(za_profile_open(root) && za_launch(10,explicit_args)!=0);
    za_profile_close();
    char *bad_seed[]={"Zauberer","--world-seed","12.5"};
    CHECK(za_launch(2,bad_seed)!=0 && za_launch(3,bad_seed)!=0);
    char engine_root[4096];
    snprintf(engine_root,sizeof(engine_root),"%s/engine",argv[1]);
    CHECK(write_file(root,"seed_start.lua","function playtest_verify() assert(Interface.launch_seed==0) end"));
    char *seeded_args[]={"Zauberer","--profile",root,"--game",root,"--repo-root",engine_root,
        "--world-seed","0","--headless","--test","seed_start.lua","--frames","1"};
    CHECK(za_launch((int)(sizeof(seeded_args)/sizeof(*seeded_args)),seeded_args)==0);
    puts("Host, native controls, translated modules, profile locking and XR frames passed.");
    return 0;
}
