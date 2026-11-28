/* SPDX-License-Identifier: MIT */
/* Compact silhouettes for the opaque bedchamber furniture, in metres. */
bool light_hits_box(vec3 origin, vec3 inverse_ray, vec3 centre, vec3 half_size) {
    vec3 a = (centre - half_size - origin) * inverse_ray;
    vec3 b = (centre + half_size - origin) * inverse_ray;
    vec3 near_side = min(a, b);
    vec3 far_side = max(a, b);
    float entry = max(near_side.x, max(near_side.y, near_side.z));
    float exit = min(far_side.x, min(far_side.y, far_side.z));
    return entry > 0.004 && entry < 0.99 && entry < exit;
}

float tower_light_visibility(vec3 position, vec3 normal, vec3 light, vec3 marker) {
    // For marked point lights only. Their direction slot is unused by the engine.
    if (marker.x != 0.0 || marker.y != 0.0 || marker.z < 1.0 || marker.z > 3.0
        || any(greaterThan(abs(position), vec3(4.15, 3.9, 4.2)))) return 1.0;

    vec3 eye = position + normal * 0.024;
    vec3 ray = light - eye;
    vec3 direction = mix(vec3(-1.0), vec3(1.0), greaterThanEqual(ray, vec3(0.0)));
    vec3 inverse_ray = direction / max(abs(ray), vec3(0.00001));

    // The keepsake table's apron and legs cast onto the floor.
    bool blocked = light_hits_box(eye, inverse_ray, vec3(0.0, .63, 1.0), vec3(.32, .067, .20))
        || light_hits_box(eye, inverse_ray, vec3(0.0, .68, 1.0), vec3(.385, .047, .24));
    for (int i = 0; i < 4; ++i) {
        float x = i < 2 ? -.29 : .29;
        float z = i % 2 == 0 ? .835 : 1.165;
        blocked = blocked || light_hits_box(eye, inverse_ray, vec3(x, .33, z), vec3(.05, .33, .05));
    }

    if (marker.z == 1.0) {
        // Hearth jambs, grate opening and hanging iron pot.
        blocked = blocked || light_hits_box(eye, inverse_ray, vec3(-3.52, .86, -1.52), vec3(.39, .62, .142))
            || light_hits_box(eye, inverse_ray, vec3(-3.52, .86, .12), vec3(.39, .62, .142))
            || light_hits_box(eye, inverse_ray, vec3(-3.52, 1.53, -.70), vec3(.49, .071, 1.045))
            || light_hits_box(eye, inverse_ray, vec3(-3.48, .72, -.73), vec3(.18, .126, .18));
    } else if (marker.z == 2.0) {
        // The bench and the copper still interrupt the candle's light.
        blocked = blocked || light_hits_box(eye, inverse_ray, vec3(3.18, .89, -1.31), vec3(.57, .098, 1.34))
            || light_hits_box(eye, inverse_ray, vec3(3.08, 1.18, -2.12), vec3(.18, .16, .18))
            || light_hits_box(eye, inverse_ray, vec3(2.46, .54, 2.35), vec3(.69, .17, 1.14));
    }
    return blocked ? 0.06 : 1.0;
}
