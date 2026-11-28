/* SPDX-License-Identifier: MIT
 * Mix a distributed sound using the same VFS, decoder and 48 kHz mixer as the game. */
#include <engine/engine.h>
#include <stdio.h>

int za_mix_package_audio(const char *game_dir, const char *destination, const char *const *paths, int count) {
    eng_vfs_t *vfs = eng_vfs_create();
    eng_audio_t *mixer = eng_audio_create(true);
    FILE *file = fopen(destination, "wb");
    int result = 1;
    if (!vfs || !mixer || !file || !eng_vfs_mount(vfs, game_dir, 0, false)) goto cleanup;
    for (int i = 0; i < count; i++) {
        uint32_t clip = eng_audio_load_vfs(mixer, vfs, paths[i]);
        if (!clip) goto cleanup;
        eng_voice_desc_t voice = eng_voice_default_desc(clip);
        if (!eng_audio_play(mixer, &voice)) goto cleanup;
    }
    for (int block = 0; block < 48; block++) {
        float frames[1000 * 2];
        eng_audio_mix_frames(mixer, NULL, NULL, frames, 1000);
        if (fwrite(frames, sizeof(float), 2000, file) != 2000) goto cleanup;
    }
    result = 0;
cleanup:
    if (file && fclose(file) != 0) result = 1;
    if (mixer) eng_audio_destroy(mixer);
    if (vfs) eng_vfs_destroy(vfs);
    return result;
}
