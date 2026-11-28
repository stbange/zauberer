#include "zauberer.h"
#include <math.h>
#include <stdio.h>
#include <string.h>

#ifndef __EMSCRIPTEN__
#define NK_INCLUDE_FIXED_TYPES
#define NK_INCLUDE_STANDARD_IO
#define NK_INCLUDE_STANDARD_VARARGS
#define NK_INCLUDE_DEFAULT_ALLOCATOR
#define NK_INCLUDE_VERTEX_BUFFER_OUTPUT
#define NK_INCLUDE_FONT_BAKING
#define NK_INCLUDE_DEFAULT_FONT
#include "nuklear.h"

static void paragraph(struct nk_context *nk, const char *text, float width) {
    if (!*text) return;
    float chars = width / 8.0f;
    size_t rows = 1;
    for (const char *p = text; *p; p++) if (*p == '\n') rows++;
    rows += (size_t)((float)strlen(text) / chars);
    nk_layout_row_dynamic(nk, (float)rows * 19.0f + 8.0f, 1);
    nk_label_wrap(nk, text);
}

static void draw(eng_ui_t *ui, const eng_json_val_t *doc) {
    struct nk_context *nk = eng_ui_nk(ui);
    float w = (float)eng_ui_width(ui), h = (float)eng_ui_height(ui);
    bool panel = eng_json_get_bool(doc, "panel", false);
    float width = fminf(490.0f, w - 24.0f);
    float height = panel ? fminf(h - 32.0f, 640.0f) : fminf(165.0f, h - 24.0f);
    float top = panel ? 16.0f : h - height - 12.0f;
    nk->style.window.fixed_background = nk_style_item_color(nk_rgba(19, 25, 29, 238));
    nk->style.text.color = nk_rgb(231, 226, 207);
    if (nk_begin(nk, "Zauberer", nk_rect(12.0f, top, width, height), NK_WINDOW_BORDER)) {
        paragraph(nk, eng_json_get_str(doc,"place",""), width);
        paragraph(nk, eng_json_get_str(doc,"title",""), width);
        if (panel) paragraph(nk, eng_json_get_str(doc,"body",""), width);
        const eng_json_val_t *options = eng_json_get(doc, "options");
        if (options && options->type == ENG_JSON_ARR) {
            int focus = (int)eng_json_get_num(doc, "focus", 1);
            for (size_t i = 0; i < options->u.arr.len; i++) {
                const char *label = options->u.arr.items[i]->u.sval;
                char text[512];
                snprintf(text, sizeof(text), "%s%s", ((int)i+1 == focus && panel) ? "> " : "", label);
                nk_layout_row_dynamic(nk, 28.0f, 1);
                if (nk_button_label(nk, text)) za_choose((int)i+1);
            }
        }
        paragraph(nk, eng_json_get_str(doc,"notice",""), width);
        paragraph(nk, eng_json_get_str(doc,"status",""), width);
        if (!panel) paragraph(nk, eng_json_get_str(doc,"hint",""), width);
    }
    nk_end(nk);
}
#endif

void za_help(eng_ui_t *ui, const eng_runtime_t *rt) {
    (void)ui;
    if (eng_input_pressed(eng_runtime_input((eng_runtime_t *)rt), "_toggle_help")) za_choose(-4);
}

uint32_t za_hud_render(eng_ui_t *ui) {
#ifndef __EMSCRIPTEN__
    eng_arena_t arena;
    const char *json = za_snapshot();
    if (*json && eng_arena_init(&arena, 131072)) {
        char error[80];
        eng_json_val_t *doc = eng_json_parse(&arena, json, error, sizeof(error));
        if (doc) draw(ui, doc);
        eng_arena_destroy(&arena);
    }
#endif
    return eng_ui_render(ui);
}
