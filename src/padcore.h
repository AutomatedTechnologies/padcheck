/* PadCheck core logic — pure C11, no platform dependencies.
   Detroit Automation Academy. Xbox is a trademark of Microsoft;
   compatibility is stated nominatively only. */
#ifndef PADCORE_H
#define PADCORE_H

typedef struct {
    float lx, ly, rx, ry;      /* thumbsticks, -1..1 */
    float lt, rt;              /* triggers, 0..1 */
    unsigned buttons;          /* PAD_BTN_* mask */
    float battery;             /* 0..1, or -1 when unavailable */
    int connected;
} PadState;

enum {
    PAD_BTN_A = 1u << 0, PAD_BTN_B = 1u << 1,
    PAD_BTN_X = 1u << 2, PAD_BTN_Y = 1u << 3,
    PAD_BTN_LB = 1u << 4, PAD_BTN_RB = 1u << 5,
    PAD_BTN_LS = 1u << 6, PAD_BTN_RS = 1u << 7,
    PAD_BTN_MENU = 1u << 8, PAD_BTN_VIEW = 1u << 9,
    PAD_BTN_DPAD_UP = 1u << 10, PAD_BTN_DPAD_DOWN = 1u << 11,
    PAD_BTN_DPAD_LEFT = 1u << 12, PAD_BTN_DPAD_RIGHT = 1u << 13
};

/* 1 when the vendor/product strings identify an Xbox-family pad. */
int pad_is_xbox(const char *vendor, const char *product);
/* Clamp to -1..1 and apply a radial deadzone to one axis pair. */
void pad_deadzone(float *x, float *y, float deadzone);
float pad_clamp01(float v);
/* Human summary, e.g. "A B LT=0.50 L=(0.10,-0.20)". Returns length. */
int pad_format_summary(const PadState *s, char *buf, int cap);
/* Battery label: "82%", "charging", or "battery n/a". */
int pad_format_battery(const PadState *s, int charging, char *buf, int cap);

#endif
