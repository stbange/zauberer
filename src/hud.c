#include "zauberer.h"
#include <math.h>
#include <stdio.h>
#include <string.h>

#ifndef __EMSCRIPTEN__
#include <SDL3/SDL_mouse.h>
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

static struct nk_vec2 map_point(const eng_json_val_t *point, struct nk_rect box) {
    return nk_vec2(box.x + 12 + (box.w - 24) * (float)eng_json_get_num(point,"x",0),
                   box.y + 12 + (box.h - 24) * (float)eng_json_get_num(point,"y",0));
}

static void survey(struct nk_context *nk, const eng_json_val_t *map) {
    if (!map) return;
    struct nk_rect box;
    nk_layout_row_dynamic(nk,180,1);
    if (nk_widget(&box,nk) == NK_WIDGET_INVALID) return;
    struct nk_command_buffer *canvas=nk_window_get_canvas(nk);
    struct nk_color ink=nk_rgb(37,44,49), paper=nk_rgb(216,217,211);
    nk_fill_rect(canvas,box,0,paper);
    const eng_json_val_t *road=eng_json_get(map,"road"), *marks=eng_json_get(map,"markers");
    if (road && road->type==ENG_JSON_ARR) {
        for (size_t i=1; i<road->u.arr.len; i++) {
            struct nk_vec2 a=map_point(road->u.arr.items[i-1],box);
            struct nk_vec2 b=map_point(road->u.arr.items[i],box);
            nk_stroke_line(canvas,a.x,a.y,b.x,b.y,2,nk_rgb(88,97,104));
        }
    }
    if (marks && marks->type==ENG_JSON_ARR) {
        for (size_t i=0; i<marks->u.arr.len; i++) {
            struct nk_vec2 p=map_point(marks->u.arr.items[i],box);
            char label[16];
            int len=snprintf(label,sizeof(label),"%u",(unsigned)i+1);
            nk_fill_circle(canvas,nk_rect(p.x-8,p.y-8,16,16),ink);
            nk_draw_text(canvas,nk_rect(p.x-4,p.y-8,12,16),label,len,nk->style.font,nk_rgba(0,0,0,0),paper);
        }
    }
    const eng_json_val_t *player=eng_json_get(map,"player");
    struct nk_vec2 p=map_point(player,box);
    float a=(float)eng_json_get_num(player,"yaw",0)*0.017453293f, dx=-sinf(a),dy=-cosf(a);
    nk_fill_triangle(canvas,p.x+8*dx,p.y+8*dy,p.x-5*dx-5*dy,p.y-5*dy+5*dx,
        p.x-5*dx+5*dy,p.y-5*dy-5*dx,nk_rgb(116,62,44));
    const char *north=eng_json_get_str(map,"north","");
    nk_draw_text(canvas,nk_rect(box.x+box.w-24,box.y+2,20,16),north,(int)strlen(north),nk->style.font,paper,ink);
}

static void reveal_choice(struct nk_context *nk, struct nk_rect item) {
    struct nk_rect visible=nk_window_get_content_region(nk);
    float dy=0;
    if (item.y < visible.y) dy=item.y-visible.y;
    else if (item.y+item.h > visible.y+visible.h) dy=item.y+item.h-visible.y-visible.h;
    if (dy!=0) {
        nk_uint x,y;
        nk_window_get_scroll(nk,&x,&y);
        nk_window_set_scroll(nk,x,(nk_uint)fmaxf(0,ceilf((float)y+dy)));
    }
}

static void draw(eng_ui_t *ui, const eng_json_val_t *doc) {
    struct nk_context *nk = eng_ui_nk(ui);
    float w = (float)eng_ui_width(ui), h = (float)eng_ui_height(ui);
    static char previous_mode[128];
    static int previous_focus;
    const char *mode=eng_json_get_str(doc,"mode","");
    bool opened=strcmp(previous_mode,mode)!=0;
    int focus=(int)eng_json_get_num(doc,"focus",1);
    bool panel = eng_json_get_bool(doc, "panel", false);
    float width = fminf(490.0f, w - 24.0f);
    float height = panel ? fminf(h - 32.0f, 640.0f) : fminf(165.0f, h - 24.0f);
    float top = panel ? 16.0f : h - height - 12.0f;
    struct nk_color silver = nk_rgb(237, 239, 239);
    nk->style.window.fixed_background = nk_style_item_color(nk_rgba(34, 37, 41, 247));
    nk->style.window.border_color = nk_rgb(117, 126, 131);
    nk->style.text.color = silver;
    nk->style.button.normal = nk_style_item_color(nk_rgb(41, 46, 50));
    nk->style.button.hover = nk_style_item_color(nk_rgb(62, 69, 73));
    nk->style.button.active = nk->style.button.hover;
    nk->style.button.text_normal = nk->style.button.text_hover = nk->style.button.text_active = silver;
    if (nk_begin(nk, "Zauberer", nk_rect(12.0f, top, width, height), NK_WINDOW_BORDER)) {
        if (opened) nk_window_set_scroll(nk,0,0);
        const eng_json_val_t *toolbar=eng_json_get(doc,"toolbar");
        if (panel && toolbar) {
            bool alive=eng_json_get_bool(doc,"alive",false);
            nk_layout_row_dynamic(nk,26.0f,alive ? 4 : 2);
            if (nk_button_label(nk,eng_json_get_str(toolbar,"back",""))) za_choose(-2);
            if (alive) {
                if (nk_button_label(nk,eng_json_get_str(toolbar,"map",""))) za_choose(-8);
                if (nk_button_label(nk,eng_json_get_str(toolbar,"journal",""))) za_choose(-3);
            }
            if (nk_button_label(nk,eng_json_get_str(toolbar,"help",""))) za_choose(-4);
        }
        paragraph(nk, eng_json_get_str(doc,"place",""), width);
        paragraph(nk, eng_json_get_str(doc,"title",""), width);
        survey(nk,eng_json_get(doc,"map"));
        if (panel) paragraph(nk, eng_json_get_str(doc,"body",""), width);
        const eng_json_val_t *options = eng_json_get(doc, "options");
        if (options && options->type == ENG_JSON_ARR) {
            for (size_t i = 0; i < options->u.arr.len; i++) {
                const char *label = options->u.arr.items[i]->u.sval;
                char text[512];
                snprintf(text, sizeof(text), "%s%s", ((int)i+1 == focus && panel) ? "> " : "", label);
                nk_layout_row_dynamic(nk, 28.0f, 1);
                if (panel && !opened && focus!=previous_focus && (int)i+1==focus)
                    reveal_choice(nk,nk_widget_bounds(nk));
                if (nk_button_label(nk, text)) za_choose((int)i+1);
            }
        }
        paragraph(nk, eng_json_get_str(doc,"notice",""), width);
        paragraph(nk, eng_json_get_str(doc,"status",""), width);
        if (!panel) paragraph(nk, eng_json_get_str(doc,"hint",""), width);
    }
    nk_end(nk);
    if (opened) snprintf(previous_mode,sizeof(previous_mode),"%s",mode);
    previous_focus=focus;
}
#endif

void za_ui_begin_frame(eng_ui_t *ui, int width, int height, float x, float y, bool down, float wheel) {
#ifndef __EMSCRIPTEN__
    /* The engine's fire action includes Return. The game handles Return through menu focus. */
    down = down && (SDL_GetMouseState(NULL, NULL) & SDL_BUTTON_LMASK) != 0;
#endif
    eng_ui_begin_frame(ui, width, height, x, y, down, wheel);
}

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
