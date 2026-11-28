/* SPDX-License-Identifier: MIT */
/* Project the bedchamber's broad opaque faces from the local lights. */
bool behind_panel(vec3 position, vec3 light, float plane, vec4 edges) {
    float receiver = position.y - light.y;
    float blocker = plane - light.y;
    if (receiver * blocker <= 0.0 || abs(receiver) <= abs(blocker)) return false;
    vec2 projected = (position.xz - light.xz) * abs(blocker);
    vec4 limits = (edges - light.xzxz) * abs(receiver);
    return all(greaterThan(projected, limits.xy)) && all(lessThan(projected, limits.zw));
}

float tower_light_visibility(vec3 position, vec3 normal, vec3 light, vec3 marker) {
    // For marked point lights only. Their direction slot is unused by the engine.
    if (marker.x != 0.0 || marker.y != 0.0 || marker.z < 1.0 || marker.z > 3.0
        || any(greaterThan(abs(position), vec3(4.15, 3.9, 4.2)))) return 1.0;

    vec3 receiver = position + normal * 0.024;
    bool blocked;
    if (marker.z == 1.0) {
        // The hearth's stone jamb on the receiver's side and the mantel above the flame.
        float jamb = receiver.z < light.z ? -1.52 : .12;
        blocked = behind_panel(receiver.xzy, light.xzy, jamb, vec4(-3.91, .24, -3.13, 1.48))
            || behind_panel(receiver, light, 1.53, vec4(-4.01, -1.745, -3.03, .345));
    } else if (marker.z == 2.0) {
        blocked = behind_panel(receiver, light, .91, vec4(2.61, -2.65, 3.75, .03));
    } else {
        blocked = behind_panel(receiver, light, .68, vec4(-.385, .76, .385, 1.24));
    }
    return blocked ? 0.0 : 1.0;
}
