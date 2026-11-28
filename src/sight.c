// SPDX-License-Identifier: MIT
#include "zauberer.h"
#include <math.h>
#include <stdio.h>
#include <string.h>

static int flat_width, flat_height;
static float flat_fov, flat_near;
static bool tracked_eyes;
static eng_mat4_t previous_clip[2];
static eng_vec3_t previous_center, previous_grip;
static bool previous_grip_tracked;

void za_sight_reset(void) {
    flat_width = flat_height = 0;
    tracked_eyes = false;
}

static void flat_lens(eng_runtime_t *rt) {
    int width, height;
    const eng_platform_t *platform = eng_runtime_platform(rt);
    // A hidden SDL window can retain its previous pixel size until the display processes a resize.
    if (eng_platform_is_headless(platform)) eng_platform_get_size(platform, &width, &height);
    else eng_renderer_get_size(eng_runtime_renderer(rt), &width, &height);
    const eng_camera_t *camera = eng_runtime_camera(rt);
    if (width <= 0 || height <= 0) return;
    if (!tracked_eyes && width == flat_width && height == flat_height &&
        camera->fov_y_deg == flat_fov && camera->z_near == flat_near) return;
    // The pinned renderer widens the vertical field in portrait and caps it at 105 degrees.
    float aspect = (float)width / (float)height;
    float vertical = tanf(camera->fov_y_deg * ENG_DEG2RAD * 0.5f);
    if (aspect < 1.0f) vertical = fminf(vertical / fmaxf(aspect, 0.55f), tanf(52.5f * ENG_DEG2RAD));
    char code[160];
    snprintf(code, sizeof(code), "SpellView={horizontal=%.9g,vertical=%.9g,near=%.9g}", aspect*vertical, vertical, camera->z_near);
    eng_runtime_exec_lua(rt, "flat field of view", code, NULL, 0);
    flat_width = width;
    flat_height = height;
    flat_fov = camera->fov_y_deg;
    flat_near = camera->z_near;
    tracked_eyes = false;
}

// Each eye has its own projection. A target crossing either eye's edge can still be seen.
static char *write_eye(char *out, const eng_mat4_t *clip) {
    eng_frustum_t frustum = eng_frustum_from_mat4(clip);
    *out++ = '{';
    for (int i = 0; i < 6; ++i) {
        const eng_plane_t p = frustum.planes[i];
        out += sprintf(out, "%.9g,%.9g,%.9g,%.9g,", p.normal.x, p.normal.y, p.normal.z, p.d);
    }
    *out++ = '}';
    return out;
}

void za_sight_sync(eng_runtime_t *rt) {
    eng_xr_t *xr = eng_runtime_xr(rt);
    if (!eng_xr_is_active(xr)) {
        flat_lens(rt);
        return;
    }
    eng_mat4_t clip[2];
    eng_vec3_t center = eng_v3(0, 0, 0);
    for (int i = 0; i < 2; ++i) {
        const eng_xr_eye_t *eye = eng_xr_get_eye(xr, i);
        eng_mat4_t inverse, inverse_projection;
        if (!eng_mat4_is_finite(&eye->view) || !eng_mat4_is_finite(&eye->proj) ||
            !eng_mat4_invert(&eye->view, &inverse) || !eng_mat4_invert(&eye->proj, &inverse_projection)) {
            eng_runtime_exec_lua(rt, "untracked sight", "SpellView={untracked=true}", NULL, 0);
            za_sight_reset();
            return;
        }
        clip[i] = eng_mat4_mul(&eye->proj, &eye->view);
        center = eng_v3_add(center, eng_v3(inverse.m[12], inverse.m[13], inverse.m[14]));
    }
    center = eng_v3_scale(center, 0.5f);
    // The hand is in the same floor-relative reference space as the raw WebXR poses.
    const eng_xr_hand_t *hand = eng_xr_get_hand(xr, 0);
    bool has_grip = hand && hand->pose.tracked && eng_v3_is_finite(hand->pose.pos);
    eng_vec3_t grip = has_grip ? hand->pose.pos : eng_v3(0, 0, 0);
    if (tracked_eyes && memcmp(clip, previous_clip, sizeof(clip)) == 0 &&
        center.x == previous_center.x && center.y == previous_center.y && center.z == previous_center.z &&
        has_grip == previous_grip_tracked && grip.x == previous_grip.x &&
        grip.y == previous_grip.y && grip.z == previous_grip.z) return;

    // The eye planes, midpoint and optional controller position fit in 1 KiB.
    char code[1024];
    char *out = code + sprintf(code, "SpellView={x=%.9g,y=%.9g,z=%.9g,eyes={", center.x, center.y, center.z);
    out = write_eye(out, &clip[0]);
    *out++ = ',';
    out = write_eye(out, &clip[1]);
    *out++ = '}';
    if (has_grip) out += sprintf(out, ",left_grip={x=%.9g,y=%.9g,z=%.9g}", grip.x, grip.y, grip.z);
    strcpy(out, "}");
    eng_runtime_exec_lua(rt, "tracked fields of view", code, NULL, 0);
    memcpy(previous_clip, clip, sizeof(clip));
    previous_center = center;
    previous_grip = grip;
    previous_grip_tracked = has_grip;
    tracked_eyes = true;
}
