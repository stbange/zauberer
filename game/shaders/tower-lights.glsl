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

float crossing(vec2 a, vec2 b) {
    return a.x * b.y - a.y * b.x;
}

bool in_room_shadow(vec3 p, vec3 light, vec3 marker) {
    // Room planes and the moving leaf follow TowerRooms' plan dimensions.
    float code = marker.z - 10.0;
    float plan = floor(code * .5);
    float fraction = code - plan * 2.0;
    float half_angle = radians(plan == 0.0 ? 26.0 : plan == 1.0 ? 23.0 : 25.0);
    float width = plan == 0.0 ? 1.55 : plan == 1.0 ? 1.38 : 1.36;
    float front = 2.88 * cos(half_angle);
    float base = light.y - 1.84;
    vec2 inward = marker.xy;
    vec2 tangent = vec2(-inward.y, inward.x);
    vec2 a = vec2(dot(light.xz, inward), dot(light.xz, tangent));
    vec2 b = vec2(dot(p.xz, inward), dot(p.xz, tangent));
    vec2 ray = b - a;
    if (b.x < front) {
        float through = (front - a.x) / ray.x;
        float opening = a.y + ray.y * through;
        float level = mix(light.y, p.y, through) - base;
        if (abs(opening) >= width * .5 || level < 0.0 || level > 2.29) return true;
    } else if (abs(b.y) > b.x * tan(half_angle) || dot(b, b) > 6.7 * 6.7) {
        return true;
    }
    float angle = fraction * 1.57079633;
    vec2 leaf = vec2(sin(angle), cos(angle)) * width;
    float determinant = crossing(ray, leaf);
    if (abs(determinant) < .0001) return false;
    vec2 hinge = vec2(front, -width * .5) - a;
    float through = crossing(hinge, leaf) / determinant;
    float across = crossing(hinge, ray) / determinant;
    float h = mix(light.y, p.y, through) - base;
    return through > 0.0 && through < 1.0 && across > 0.0 && across < 1.0 && h > 0.0 && h < 2.29;
}

float tower_light_visibility(vec3 position, vec3 normal, vec3 light, vec3 marker) {
    // For marked point lights only. Their direction slot is unused by the engine.
    if (marker.z >= 10.0 && marker.z <= 15.0)
        return in_room_shadow(position + normal * .024, light, marker) ? 0.0 : 1.0;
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
