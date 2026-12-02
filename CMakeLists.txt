cmake_minimum_required(VERSION 3.20)
project(zauberer VERSION 0.1.0 LANGUAGES C)
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
include(CTest)
option(ZA_COVERAGE "Instrument the game-owned C sources for unit coverage" OFF)
add_subdirectory(engine)

# Use the upstream event loop, XR exports and scene doctor. Adapt their boot
# call so every runtime (including a fuzzed one) loads the external game modules.
add_library(za_runner OBJECT engine/src/eng_cli.c engine/src/eng_doctor.c)
target_link_libraries(za_runner PRIVATE engine::core)
target_compile_definitions(za_runner PRIVATE
    eng_runtime_boot_game=za_boot
    eng_runtime_destroy=za_shutdown
    eng_runtime_step=za_step
    eng_runtime_render=za_render
    eng_ui_draw_help=za_help
    eng_ui_begin_frame=za_ui_begin_frame
    eng_ui_render=za_hud_render)

add_library(za_host STATIC src/host.c src/hud.c src/profile.c src/launch.c src/sight.c)
target_include_directories(za_host PUBLIC src)
target_include_directories(za_host PRIVATE engine/third_party/nuklear)
target_link_libraries(za_host PUBLIC engine::core)
if(ZA_COVERAGE AND NOT EMSCRIPTEN)
    target_compile_options(za_host PRIVATE --coverage -O0 -g)
    target_link_options(za_host INTERFACE --coverage)
endif()
add_executable(zauberer src/main.c $<TARGET_OBJECTS:za_runner>)
target_link_libraries(zauberer PRIVATE za_host)
if(MINGW)
    target_link_options(zauberer PRIVATE -static)
    install(FILES notices/winpthreads.txt DESTINATION notices)
endif()
if(ZA_COVERAGE AND NOT EMSCRIPTEN)
    target_compile_options(zauberer PRIVATE --coverage -O0 -g)
endif()

if(EMSCRIPTEN)
    # The renderer uses WebGL 2 core. Request optional extensions at their point of use.
    target_link_options(zauberer PRIVATE -lidbfs.js -lwebsocket.js
        "-sGL_SUPPORT_AUTOMATIC_ENABLE_EXTENSIONS=0"
        "-sFORCE_FILESYSTEM=1" "-sSTACK_SIZE=2097152" "-sINITIAL_MEMORY=67108864"
        "-sEXPORTED_FUNCTIONS=['_main','_malloc','_free','_za_snapshot','_za_choose','_za_new_game','_za_set_realm_streaming','_za_realm_models_ready','_za_checkpoint','_za_look','_za_ray','_za_mute','_za_flat_size','_za_xr_size','_za_xr_step','_eng_web_wants_mouse_lock','_eng_web_set_mouse_lock_state','_eng_web_inject_action','_eng_web_inject_axis','_eng_web_submit_xr_frame','_eng_web_end_xr']"
        "-sEXPORTED_RUNTIME_METHODS=['callMain','FS','IDBFS','ccall','HEAPF32','HEAP32','GL','UTF8ToString']")
else()
    install(TARGETS zauberer RUNTIME DESTINATION .)
    install(DIRECTORY game DESTINATION . PATTERN "tests" EXCLUDE)
    install(DIRECTORY engine/shaders DESTINATION .)
    install(DIRECTORY engine/lua/eng DESTINATION lua)
    install(FILES LICENSE LICENSE-ART.md DESTINATION .)
    install(FILES engine/LICENSE DESTINATION notices RENAME engine-MIT.txt)
    install(FILES engine/THIRD_PARTY_NOTICES.md DESTINATION notices)
    if(BUILD_TESTING)
        add_subdirectory(tests)
    endif()
endif()
