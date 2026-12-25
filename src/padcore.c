#include "padcore.h"
#include <ctype.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

static int contains_ci(const char *hay, const char *needle) {
    if (!hay || !needle || !*needle) return 0;
    size_t nl = strlen(needle);
    for (const char *p = hay; *p; p++) {
        size_t i = 0;
        while (i < nl && p[i] &&
               tolower((unsigned char)p[i]) == tolower((unsigned char)needle[i]))
            i++;
        if (i == nl) return 1;
    }
    return 0;
}

int pad_is_xbox(const char *vendor, const char *product) {
    return contains_ci(vendor, "xbox") || contains_ci(product, "xbox") ||
           contains_ci(vendor, "microsoft");
}

static int is_unknown_string(const char *s) {
    return !s || !*s || contains_ci(s, "unknown");
}

PadIdentityKind pad_classify_identity(const PadIdentity *id,
                                      const char **reason) {
    const char *r = "identity not reported";
    PadIdentityKind kind = PAD_ID_UNKNOWN;
    if (!id) { if (reason) *reason = r; return kind; }
    if (pad_is_xbox(id->vendor, id->product_category) ||
        pad_is_xbox(id->hid_manufacturer, id->hid_product)) {
        kind = PAD_ID_XBOX; r = "name strings";
    } else if (id->hid_vendor_id == 0x045E) {
        /* Microsoft HID vendor ID on a gamepad/joystick device. */
        kind = PAD_ID_XBOX; r = "Microsoft HID vendor ID 045E";
    } else if (id->hid_vendor_id == 0x054C ||
               id->hid_vendor_id == 0x057E) {
        kind = PAD_ID_NON_XBOX; r = "non-Microsoft HID vendor ID";
    } else if (contains_ci(id->vendor, "sony") ||
               contains_ci(id->vendor, "nintendo") ||
               contains_ci(id->product_category, "dualshock") ||
               contains_ci(id->product_category, "dualsense") ||
               contains_ci(id->product_category, "joy-con")) {
        kind = PAD_ID_NON_XBOX; r = "name strings";
    } else if (!is_unknown_string(id->vendor)) {
        /* A real vendor name that is not Microsoft/Xbox is evidence. */
        kind = PAD_ID_NON_XBOX; r = "vendor name is not Microsoft/Xbox";
    }
    /* has_extended_gamepad is deliberately not identity evidence:
       DualShock/DualSense/Pro pads share the extended profile. */
    if (reason) *reason = r;
    return kind;
}

int pad_format_identity(const PadIdentity *id, char *buf, int cap) {
    if (!buf || cap < 8) return -1;
    if (!id) return snprintf(buf, (size_t)cap, "identity=(none)");
    char hid[24];
    if (id->hid_vendor_id >= 0 && id->hid_product_id >= 0)
        snprintf(hid, sizeof hid, "%04X:%04X",
                 id->hid_vendor_id, id->hid_product_id);
    else if (id->hid_vendor_id >= 0)
        snprintf(hid, sizeof hid, "%04X:????", id->hid_vendor_id);
    else
        snprintf(hid, sizeof hid, "(none)");
    return snprintf(buf, (size_t)cap,
        "vendor=\"%s\" category=\"%s\" profile=%s hid=%s "
        "product=\"%s\" manufacturer=\"%s\"",
        id->vendor ? id->vendor : "(nil)",
        id->product_category ? id->product_category : "(nil)",
        id->has_extended_gamepad ? "extended" : "none", hid,
        id->hid_product ? id->hid_product : "(nil)",
        id->hid_manufacturer ? id->hid_manufacturer : "(nil)");
}

float pad_clamp01(float v) {
    if (v != v) return 0.0f; /* NaN */
    if (v < 0.0f) return 0.0f;
    if (v > 1.0f) return 1.0f;
    return v;
}

void pad_deadzone(float *x, float *y, float deadzone) {
    float mag = sqrtf((*x) * (*x) + (*y) * (*y));
    if (mag < deadzone || mag == 0.0f) { *x = 0.0f; *y = 0.0f; return; }
    float scale = (mag - deadzone) / (1.0f - deadzone) / mag;
    if (scale > 1.0f / mag) scale = 1.0f / mag;
    *x *= scale; *y *= scale;
    if (*x < -1.0f) *x = -1.0f;
    if (*x > 1.0f) *x = 1.0f;
    if (*y < -1.0f) *y = -1.0f;
    if (*y > 1.0f) *y = 1.0f;
}

static const struct { unsigned bit; const char *name; } kButtons[] = {
    {PAD_BTN_A, "A"}, {PAD_BTN_B, "B"}, {PAD_BTN_X, "X"}, {PAD_BTN_Y, "Y"},
    {PAD_BTN_LB, "LB"}, {PAD_BTN_RB, "RB"}, {PAD_BTN_LS, "LS"},
    {PAD_BTN_RS, "RS"}, {PAD_BTN_MENU, "Menu"}, {PAD_BTN_VIEW, "View"},
    {PAD_BTN_DPAD_UP, "D-Up"}, {PAD_BTN_DPAD_DOWN, "D-Down"},
    {PAD_BTN_DPAD_LEFT, "D-Left"}, {PAD_BTN_DPAD_RIGHT, "D-Right"},
    {PAD_BTN_SHARE, "Share"}, {PAD_BTN_GUIDE, "Guide"},
};

int pad_format_summary(const PadState *s, char *buf, int cap) {
    if (!s || !buf || cap < 8) return -1;
    if (!s->connected) return snprintf(buf, (size_t)cap, "not connected");
    int n = 0;
    for (size_t i = 0; i < sizeof(kButtons) / sizeof(kButtons[0]); i++) {
        if (s->buttons & kButtons[i].bit)
            n += snprintf(buf + n, (size_t)(cap - n), "%s%s",
                          n ? " " : "", kButtons[i].name);
        if (n >= cap - 1) return n;
    }
    n += snprintf(buf + n, (size_t)(cap - n),
                  "%sLT=%.2f RT=%.2f L=(%.2f,%.2f) R=(%.2f,%.2f)",
                  n ? " " : "", pad_clamp01(s->lt), pad_clamp01(s->rt),
                  s->lx, s->ly, s->rx, s->ry);
    return n;
}

int pad_format_battery(const PadState *s, int charging, char *buf, int cap) {
    if (!s || !buf || cap < 8) return -1;
    if (s->battery < 0.0f)
        return snprintf(buf, (size_t)cap, "battery n/a");
    return snprintf(buf, (size_t)cap, "%d%%%s",
                    (int)(pad_clamp01(s->battery) * 100.0f + 0.5f),
                    charging ? " charging" : "");
}

/* --- Xbox Bluetooth HID (observed format; see padcore.h) --- */
static unsigned rd16le(const unsigned char *p) {
    return (unsigned)p[0] | ((unsigned)p[1] << 8);
}
static float axis16(unsigned v) { return ((float)v - 32768.0f) / 32768.0f; }

int pad_parse_bt_report(const unsigned char *data, int len,
                        PadState *s, int *charging) {
    if (!data || !s || len < 2) return 0;
    if (data[0] == 0x02) { /* guide button packet */
        if (data[1] & 0x01) s->buttons |= PAD_BTN_GUIDE;
        else s->buttons &= ~PAD_BTN_GUIDE;
        s->connected = 1;
        return 1;
    }
    if (data[0] == 0x04) { /* battery packet */
        static const float pct[4] = {0.10f, 0.40f, 0.70f, 1.00f};
        unsigned flags = data[1];
        s->battery = pct[flags & 0x03];
        if (charging) *charging = (((flags & 0x0C) >> 2) == 0);
        s->connected = 1;
        return 1;
    }
    if (data[0] != 0x01 || len < 16) return 0;
    float lx = axis16(rd16le(data + 1));
    float ly = -axis16(rd16le(data + 3));
    float rx = axis16(rd16le(data + 5));
    float ry = -axis16(rd16le(data + 7));
    pad_deadzone(&lx, &ly, 0.12f);
    pad_deadzone(&rx, &ry, 0.12f);
    s->lx = lx; s->ly = ly; s->rx = rx; s->ry = ry;
    s->lt = pad_clamp01((float)rd16le(data + 9) / 1023.0f);
    s->rt = pad_clamp01((float)rd16le(data + 11) / 1023.0f);
    unsigned b = s->buttons & PAD_BTN_GUIDE; /* guide may be separate */
    switch (data[13]) { /* hat: 1=up .. 8=up-left, 0=center */
        case 1: b |= PAD_BTN_DPAD_UP; break;
        case 2: b |= PAD_BTN_DPAD_UP | PAD_BTN_DPAD_RIGHT; break;
        case 3: b |= PAD_BTN_DPAD_RIGHT; break;
        case 4: b |= PAD_BTN_DPAD_DOWN | PAD_BTN_DPAD_RIGHT; break;
        case 5: b |= PAD_BTN_DPAD_DOWN; break;
        case 6: b |= PAD_BTN_DPAD_DOWN | PAD_BTN_DPAD_LEFT; break;
        case 7: b |= PAD_BTN_DPAD_LEFT; break;
        case 8: b |= PAD_BTN_DPAD_UP | PAD_BTN_DPAD_LEFT; break;
        default: break;
    }
    if (len == 16) { /* older firmware layout */
        if (data[14] & 0x01) b |= PAD_BTN_A;
        if (data[14] & 0x02) b |= PAD_BTN_B;
        if (data[14] & 0x04) b |= PAD_BTN_X;
        if (data[14] & 0x08) b |= PAD_BTN_Y;
        if (data[14] & 0x10) b |= PAD_BTN_LB;
        if (data[14] & 0x20) b |= PAD_BTN_RB;
        if (data[14] & 0x40) b |= PAD_BTN_VIEW;
        if (data[14] & 0x80) b |= PAD_BTN_MENU;
        if (data[15] & 0x01) b |= PAD_BTN_LS;
        if (data[15] & 0x02) b |= PAD_BTN_RS;
    } else { /* 17+ bytes: Series layout, Share in byte 16 */
        if (data[14] & 0x01) b |= PAD_BTN_A;
        if (data[14] & 0x02) b |= PAD_BTN_B;
        if (data[14] & 0x08) b |= PAD_BTN_X;
        if (data[14] & 0x10) b |= PAD_BTN_Y;
        if (data[14] & 0x40) b |= PAD_BTN_LB;
        if (data[14] & 0x80) b |= PAD_BTN_RB;
        if (data[15] & 0x04) b |= PAD_BTN_VIEW;
        if (data[15] & 0x08) b |= PAD_BTN_MENU;
        if (data[15] & 0x10) b |= PAD_BTN_GUIDE;
        if (data[15] & 0x20) b |= PAD_BTN_LS;
        if (data[15] & 0x40) b |= PAD_BTN_RS;
        if (data[16] & 0x01) b |= PAD_BTN_SHARE;
    }
    s->buttons = b;
    s->connected = 1;
    return 1;
}

static int mag100(int v) { return v < 0 ? 0 : v > 100 ? 100 : v; }

int pad_build_rumble_bt(unsigned char *out, int cap,
                        int lt, int rt, int strong, int weak) {
    if (!out || cap < 9) return -1;
    out[0] = 0x03; out[1] = 0x0F; /* all four motors enabled */
    out[2] = (unsigned char)mag100(lt);
    out[3] = (unsigned char)mag100(rt);
    out[4] = (unsigned char)mag100(strong);
    out[5] = (unsigned char)mag100(weak);
    out[6] = 0xFF; out[7] = 0x00; out[8] = 0xEB;
    return 9;
}

int pad_build_rumble_usb(unsigned char *out, int cap,
                         int lt, int rt, int strong, int weak) {
    if (!out || cap < 13) return -1;
    out[0] = 0x09; out[1] = 0x00; out[2] = 0x00; out[3] = 0x09;
    out[4] = 0x00; out[5] = 0x0F;
    out[6] = (unsigned char)mag100(lt);
    out[7] = (unsigned char)mag100(rt);
    out[8] = (unsigned char)mag100(strong);
    out[9] = (unsigned char)mag100(weak);
    out[10] = 0xFF; out[11] = 0x00; out[12] = 0xEB;
    return 13;
}

int pad_format_raw(const unsigned char *data, int len, char *buf, int cap) {
    if (!buf || cap < 8) return -1;
    if (!data || len <= 0) return snprintf(buf, (size_t)cap, "raw: (none)");
    int n = snprintf(buf, (size_t)cap, "raw[%d]:", len);
    for (int i = 0; i < len && n < cap - 4; i++)
        n += snprintf(buf + n, (size_t)(cap - n), " %02X", data[i]);
    return n;
}
