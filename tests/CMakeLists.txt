add_executable(za_host_tests test_host.c package_audio.c profile_scene.c $<TARGET_OBJECTS:za_runner>)
target_link_libraries(za_host_tests PRIVATE za_host)
target_include_directories(za_host_tests PRIVATE ${PROJECT_SOURCE_DIR}/engine/third_party/nuklear)
add_test(NAME host_units COMMAND za_host_tests "${PROJECT_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/profiles")
add_test(NAME launcher_defaults COMMAND zauberer --version)
set_tests_properties(host_units launcher_defaults PROPERTIES LABELS unit
    ENVIRONMENT "SDL_AUDIODRIVER=dummy;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/preferences")
