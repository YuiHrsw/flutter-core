#ifndef FLUTTER_CORE_ABI_H
#define FLUTTER_CORE_ABI_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define FC_ATLAS_SIZE 4096

enum FcEventType {
  FC_EVENT_POINTER_DOWN = 1,
  FC_EVENT_POINTER_UP = 2,
  FC_EVENT_POINTER_MOVE = 3,
  FC_EVENT_POINTER_LEAVE = 4,
  FC_EVENT_SCROLL = 5,
  FC_EVENT_KEY_DOWN = 6,
  FC_EVENT_KEY_UP = 7,
  FC_EVENT_RESIZE = 8,
  FC_EVENT_DPR = 9,
  FC_EVENT_CLOSE = 10,
  FC_EVENT_FRAME = 11,
  FC_EVENT_NATIVE_CHANGE = 12,
  FC_EVENT_MENU_SELECT = 13,
  FC_EVENT_CONTEXT_MENU = 14,
  FC_EVENT_TEXT_INPUT = 15,
  FC_EVENT_PLATFORM_VIEW_EVENT = 16,
  FC_EVENT_PLATFORM_VIEW_FOCUS = 17,
  FC_EVENT_APP_MENU_SELECT = 18
};

enum FcTextInputOp {
  FC_TEXT_OP_INSERT = 1,
  FC_TEXT_OP_SET_MARKED = 2,
  FC_TEXT_OP_UNMARK = 3,
  FC_TEXT_OP_COMMAND = 4
};

enum FcModifier {
  FC_MODIFIER_SHIFT = 1 << 0,
  FC_MODIFIER_CONTROL = 1 << 1,
  FC_MODIFIER_ALT = 1 << 2,
  FC_MODIFIER_META = 1 << 3
};

enum FcCursor {
  FC_CURSOR_ARROW = 0,
  FC_CURSOR_POINTING_HAND = 1,
  FC_CURSOR_TEXT = 2,
  FC_CURSOR_RESIZE_LEFT_RIGHT = 3
};

typedef struct FcEvent {
  uint64_t window;
  int32_t type;
  int32_t flags;
  double x;
  double y;
  double delta_x;
  double delta_y;
  uint32_t modifiers;
  uint32_t key_code;
  uint32_t character;
  uint32_t is_repeat;
  int32_t range_start;
  int32_t range_length;
  int32_t sel_start;
  int32_t sel_length;
  char *text;
} FcEvent;

typedef void (*FcEventCallback)(const FcEvent *event);

typedef struct FcShapedGlyph {
  uint32_t font_id;
  uint32_t glyph_id;
  float x;
  float baseline_y;
} FcShapedGlyph;

typedef struct FcTextLayout {
  uint32_t glyph_count;
  uint32_t reserved;
  FcShapedGlyph *glyphs;
  float width;
  float height;
} FcTextLayout;

typedef struct FcGlyphBitmap {
  int32_t width;
  int32_t height;
  float left;
  float top;
  uint8_t *pixels;
} FcGlyphBitmap;

int32_t fc_host_run(const char *runtime_path, const char *snapshot_path);
void fc_set_event_callback(FcEventCallback callback);
uint64_t fc_run_app(const char *title, double width, double height,
                    double minimum_width, double minimum_height);
double fc_window_width(uint64_t window);
double fc_window_height(uint64_t window);
double fc_window_scale(uint64_t window);
void fc_request_frame(uint64_t window);
int32_t fc_submit_frame(uint64_t window, const float *instances,
                        uint32_t instance_count);
void fc_atlas_upload(const uint8_t *pixels, uint32_t width, uint32_t height);
void fc_set_cursor(uint64_t window, int32_t cursor);
int32_t fc_shape_text(const uint16_t *text, int32_t length, float font_size,
                      float weight, float letter_spacing, float max_width,
                      int32_t soft_wrap, FcTextLayout *out);
void fc_free_text_layout(FcTextLayout *layout);
int32_t fc_rasterize_glyph(uint32_t font_id, uint32_t glyph_id, float scale,
                           float subpixel_x, float subpixel_y,
                           FcGlyphBitmap *out);
void fc_free_pixels(void *pixels);
int32_t fc_shape_material_icon(uint32_t codepoint, float point_size,
                               uint32_t *font_id, uint32_t *glyph_id);
void fc_set_window_appearance(uint64_t window, int32_t dark);
void fc_window_minimize(uint64_t window);
void fc_window_zoom(uint64_t window);
void fc_window_toggle_fullscreen(uint64_t window);
void fc_window_center(uint64_t window);
void fc_window_set_title(uint64_t window, const char *title);
void fc_window_set_content_size(uint64_t window, double width, double height);
uint64_t fc_create_window(const char *title, double width, double height,
                          double minimum_width, double minimum_height);
void fc_window_close(uint64_t window);
void fc_window_raise(uint64_t window);
void fc_window_set_style(uint64_t window, int32_t style);
void fc_window_set_always_on_top(uint64_t window, int32_t enabled);
void fc_show_context_menu(uint64_t window, double x, double y,
                          uint32_t request_id, const char *items_spec);
int32_t fc_open_url(const char *url);
void fc_set_clipboard_text(const char *text);
char *fc_get_clipboard_text(void);
void fc_text_input_set_active(uint64_t window, int32_t active);
void fc_text_input_set_state(uint64_t window, const char *text,
                             int32_t sel_start, int32_t sel_length,
                             int32_t marked_start, int32_t marked_length);
void fc_text_input_set_caret_rect(uint64_t window, double x, double y,
                                  double width, double height);
uint64_t fc_platform_view_create(uint64_t window, const char *view_type,
                                 const char *props_json);
void fc_platform_view_update(uint64_t view_id, const char *props_json);
void fc_platform_view_invoke(uint64_t view_id, const char *method,
                             const char *payload);
void fc_platform_view_destroy(uint64_t view_id);
void fc_platform_view_blur(uint64_t window);
void fc_set_accent_color(uint32_t argb);
void fc_set_app_menu(const char *menu_json);

#ifdef __cplusplus
}
#endif

#endif
