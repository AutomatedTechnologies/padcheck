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
    PAD_BTN_DPAD_LEFT = 1u << 12, PAD_BTN_DPAD_RIGHT = 1u << 13,
    PAD_BTN_SHARE = 1u << 14, PAD_BTN_GUIDE = 1u << 15
};

/* 1 when the vendor/product strings identify an Xbox-family pad. */
int pad_is_xbox(const char *vendor, const char *product);

/* Identity classification. On macOS 10.15 an Xbox pad can report
   vendorName "Unknown" and no useful productCategory through
   GameController, so name strings alone are not sufficient evidence.
   The HID vendor ID is: Microsoft gamepads report VID 0x045E.
   UNKNOWN is a first-class result: identity not reported, never
   dressed up as non-Xbox. */
typedef enum {
    PAD_ID_UNKNOWN = 0, PAD_ID_XBOX = 1, PAD_ID_NON_XBOX = 2
} PadIdentityKind;

typedef struct {
    const char *vendor;           /* GCController.vendorName, may be NULL */
    const char *product_category; /* GCController.productCategory, may be NULL */
    const char *hid_manufacturer; /* HID Manufacturer string, may be NULL */
    const char *hid_product;      /* HID Product string, may be NULL */
    int hid_vendor_id;            /* HID VendorID, -1 when unknown */
    int hid_product_id;           /* HID ProductID, -1 when unknown */
    int has_extended_gamepad;     /* profile evidence only, never identity */
} PadIdentity;

/* Classify; *reason (when non-NULL) receives a static string naming
   the signal that decided it. */
PadIdentityKind pad_classify_identity(const PadIdentity *id,
                                      const char **reason);
/* Raw identity fields for display, e.g.
   vendor="Unknown" category=(nil) profile=extended hid=045E:02FD
   product="Xbox Wireless Controller" manufacturer="Microsoft".
   Returns length. */
int pad_format_identity(const PadIdentity *id, char *buf, int cap);
/* Clamp to -1..1 and apply a radial deadzone to one axis pair. */
void pad_deadzone(float *x, float *y, float deadzone);
float pad_clamp01(float v);
/* Human summary, e.g. "A B LT=0.50 L=(0.10,-0.20)". Returns length. */
int pad_format_summary(const PadState *s, char *buf, int cap);
/* Battery label: "82%", "charging", or "battery n/a". */
int pad_format_battery(const PadState *s, int charging, char *buf, int cap);

/* --- Xbox Bluetooth HID reports (OBSERVED format, not official:
   Microsoft does not publish the wire format; layout cross-checked
   against SDL's HIDAPI Xbox driver and xpadneo behaviour).
   Input report 0x01, 16 bytes (older firmware) or 17+ (Series,
   Share in byte 16). Guide report 0x02. Battery report 0x04.
   Returns 1 when parsed into *s (battery/guide update in place). */
int pad_parse_bt_report(const unsigned char *data, int len,
                        PadState *s, int *charging);
/* Rumble output reports (observed). Magnitudes 0..100 per motor:
   left/right impulse triggers, strong (left grip), weak (right grip).
   Bluetooth: 9 bytes, report 0x03. USB GIP: 13 bytes, report 0x09.
   Returns report length, or -1 on bad args. */
int pad_build_rumble_bt(unsigned char *out, int cap,
                        int lt, int rt, int strong, int weak);
int pad_build_rumble_usb(unsigned char *out, int cap,
                         int lt, int rt, int strong, int weak);
/* Raw report hex for display. Returns length. */
int pad_format_raw(const unsigned char *data, int len, char *buf, int cap);

#endif
