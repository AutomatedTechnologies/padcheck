#include "../src/padcore.h"
#include <math.h>
#include <stdio.h>
#include <string.h>

static int pass, fail;
#define CHECK(name, cond) do { \
    if (cond) { pass++; printf("PASS %s\n", name); } \
    else { fail++; printf("FAIL %s\n", name); } } while (0)

int main(void) {
    CHECK("xbox-vendor", pad_is_xbox("Xbox Wireless Controller", NULL));
    CHECK("xbox-product", pad_is_xbox(NULL, "Xbox Series X Controller"));
    CHECK("microsoft-vendor", pad_is_xbox("Microsoft", "Controller"));
    CHECK("not-xbox", !pad_is_xbox("Sony", "DualSense Wireless Controller"));
    CHECK("null-safe", !pad_is_xbox(NULL, NULL));

    /* Identity classification fixtures, Catalina-shaped. */
    const char *reason = NULL;
    char idbuf[256];
    PadIdentity id = {0};
    id.hid_vendor_id = -1; id.hid_product_id = -1;
    id.vendor = "Unknown"; id.product_category = NULL;
    id.has_extended_gamepad = 1;
    CHECK("catalina-unknown-no-hid-is-unknown",
          pad_classify_identity(&id, &reason) == PAD_ID_UNKNOWN);
    id.hid_vendor_id = 0x045E; id.hid_product_id = 0x02FD;
    id.hid_manufacturer = "Microsoft";
    id.hid_product = "Xbox Wireless Controller";
    CHECK("catalina-unknown-microsoft-hid-is-xbox",
          pad_classify_identity(&id, &reason) == PAD_ID_XBOX);
    id.hid_manufacturer = NULL; id.hid_product = NULL;
    CHECK("microsoft-vid-alone-is-xbox",
          pad_classify_identity(&id, &reason) == PAD_ID_XBOX &&
          strstr(reason, "045E") != NULL);
    id.vendor = "Microsoft"; id.hid_vendor_id = -1; id.hid_product_id = -1;
    CHECK("microsoft-vendor-is-xbox",
          pad_classify_identity(&id, NULL) == PAD_ID_XBOX);
    id.vendor = NULL; id.product_category = "Xbox One";
    CHECK("xbox-category-is-xbox",
          pad_classify_identity(&id, NULL) == PAD_ID_XBOX);
    id.vendor = "Sony Interactive Entertainment";
    id.product_category = "DualShock 4";
    id.hid_vendor_id = 0x054C; id.hid_product_id = 0x09CC;
    CHECK("dualshock-extended-stays-non-xbox",
          pad_classify_identity(&id, NULL) == PAD_ID_NON_XBOX);
    id.vendor = "Unknown"; id.product_category = NULL;
    id.hid_vendor_id = 0x057E; id.hid_product_id = 0x2009;
    CHECK("nintendo-vid-is-non-xbox",
          pad_classify_identity(&id, NULL) == PAD_ID_NON_XBOX);
    id.vendor = "8BitDo"; id.hid_vendor_id = -1; id.hid_product_id = -1;
    CHECK("named-other-vendor-is-non-xbox",
          pad_classify_identity(&id, NULL) == PAD_ID_NON_XBOX);
    id.vendor = NULL; id.has_extended_gamepad = 1;
    CHECK("extended-profile-alone-is-unknown",
          pad_classify_identity(&id, NULL) == PAD_ID_UNKNOWN);
    CHECK("null-identity-is-unknown",
          pad_classify_identity(NULL, NULL) == PAD_ID_UNKNOWN);
    id.vendor = "Unknown"; id.hid_vendor_id = 0x045E;
    id.hid_product_id = 0x0B12; id.hid_product = "Xbox Wireless Controller";
    id.hid_manufacturer = "Microsoft";
    pad_format_identity(&id, idbuf, sizeof idbuf);
    CHECK("identity-line-raw-fields",
          strstr(idbuf, "vendor=\"Unknown\"") != NULL &&
          strstr(idbuf, "hid=045E:0B12") != NULL &&
          strstr(idbuf, "profile=extended") != NULL);
    id.hid_vendor_id = -1; id.hid_product_id = -1;
    id.hid_product = NULL; id.hid_manufacturer = NULL;
    pad_format_identity(&id, idbuf, sizeof idbuf);
    CHECK("identity-line-no-hid",
          strstr(idbuf, "hid=(none)") != NULL &&
          strstr(idbuf, "category=\"(nil)\"") != NULL);

    float x = 0.05f, y = -0.05f;
    pad_deadzone(&x, &y, 0.12f);
    CHECK("deadzone-zeroes-drift", x == 0.0f && y == 0.0f);
    x = 1.0f; y = 0.0f;
    pad_deadzone(&x, &y, 0.12f);
    CHECK("deadzone-full-deflection", fabsf(x - 1.0f) < 0.001f && y == 0.0f);
    x = 0.5f; y = 0.0f;
    pad_deadzone(&x, &y, 0.12f);
    CHECK("deadzone-rescales", x > 0.4f && x < 0.46f);

    CHECK("clamp-nan", pad_clamp01(NAN) == 0.0f);
    CHECK("clamp-high", pad_clamp01(2.0f) == 1.0f);
    CHECK("clamp-low", pad_clamp01(-1.0f) == 0.0f);

    PadState s = {0};
    char buf[256];
    pad_format_summary(&s, buf, sizeof buf);
    CHECK("summary-disconnected", strcmp(buf, "not connected") == 0);
    s.connected = 1; s.buttons = PAD_BTN_A | PAD_BTN_RB;
    s.lt = 0.5f; s.lx = 0.1f; s.ly = -0.2f;
    pad_format_summary(&s, buf, sizeof buf);
    CHECK("summary-buttons", strstr(buf, "A RB") == buf);
    CHECK("summary-triggers", strstr(buf, "LT=0.50") != NULL);
    CHECK("summary-sticks", strstr(buf, "L=(0.10,-0.20)") != NULL);

    s.battery = -1.0f;
    pad_format_battery(&s, 0, buf, sizeof buf);
    CHECK("battery-na", strcmp(buf, "battery n/a") == 0);
    s.battery = 0.82f;
    pad_format_battery(&s, 1, buf, sizeof buf);
    CHECK("battery-charging", strcmp(buf, "82% charging") == 0);


    /* Xbox Bluetooth HID fixtures (observed format, byte-level).
       Series 17-byte report: sticks centered, LT half, hat up-right,
       A+LB pressed, View+LS, Share pressed. */
    {
        unsigned char rep[17] = {0x01,
            0x00,0x80, 0x00,0x80, 0x00,0x80, 0x00,0x80,
            0x00,0x02, 0x00,0x00, 2, 0x41, 0x24, 0x01};
        PadState hs = {0}; hs.battery = -1.0f; int chg = 0;
        CHECK("bt-series-parse", pad_parse_bt_report(rep, 17, &hs, &chg) == 1);
        CHECK("bt-series-centered", hs.lx == 0.0f && hs.ly == 0.0f);
        CHECK("bt-series-lt-half", hs.lt > 0.49f && hs.lt < 0.51f && hs.rt == 0.0f);
        CHECK("bt-series-hat", (hs.buttons & PAD_BTN_DPAD_UP) &&
              (hs.buttons & PAD_BTN_DPAD_RIGHT));
        CHECK("bt-series-buttons", (hs.buttons & PAD_BTN_A) &&
              (hs.buttons & PAD_BTN_LB) && (hs.buttons & PAD_BTN_VIEW) &&
              (hs.buttons & PAD_BTN_LS) && (hs.buttons & PAD_BTN_SHARE));
        /* full deflection + trigger */
        rep[1]=0xFF; rep[2]=0xFF; rep[3]=0x00; rep[4]=0x00;
        rep[9]=0xFF; rep[10]=0x03; rep[13]=0; rep[14]=0x9A; rep[15]=0x58; rep[16]=0;
        pad_parse_bt_report(rep, 17, &hs, &chg);
        CHECK("bt-series-full-stick", hs.lx > 0.70f && hs.ly > 0.70f);
        CHECK("bt-series-full-trigger", hs.lt > 0.99f);
        CHECK("bt-series-bxy-menu-guide",
              (hs.buttons & PAD_BTN_B) && (hs.buttons & PAD_BTN_X) &&
              (hs.buttons & PAD_BTN_Y) && (hs.buttons & PAD_BTN_RB) &&
              (hs.buttons & PAD_BTN_MENU) && (hs.buttons & PAD_BTN_GUIDE) &&
              (hs.buttons & PAD_BTN_RS));
        /* guide + battery packets */
        unsigned char guide[2] = {0x02, 0x01};
        hs.buttons = 0;
        pad_parse_bt_report(guide, 2, &hs, &chg);
        CHECK("bt-guide-packet", (hs.buttons & PAD_BTN_GUIDE) != 0);
        unsigned char batt[2] = {0x04, 0x0E}; /* level 2, on battery */
        pad_parse_bt_report(batt, 2, &hs, &chg);
        CHECK("bt-battery-70", hs.battery > 0.69f && hs.battery < 0.71f && chg == 0);
        batt[1] = 0x03; /* full, USB/charging */
        pad_parse_bt_report(batt, 2, &hs, &chg);
        CHECK("bt-battery-full-charging", hs.battery == 1.0f && chg == 1);
        /* 16-byte older layout */
        unsigned char old[16] = {0x01, 0,0x80,0,0x80,0,0x80,0,0x80,
                                 0,0,0,0, 5, 0xC5, 0x03};
        pad_parse_bt_report(old, 16, &hs, &chg);
        CHECK("bt-16byte-layout", (hs.buttons & PAD_BTN_A) &&
              (hs.buttons & PAD_BTN_X) && (hs.buttons & PAD_BTN_VIEW) &&
              (hs.buttons & PAD_BTN_MENU) && (hs.buttons & PAD_BTN_LS) &&
              (hs.buttons & PAD_BTN_DPAD_DOWN));
        CHECK("bt-reject-short", pad_parse_bt_report(rep, 8, &hs, &chg) == 0);
        CHECK("bt-reject-unknown-id",
              pad_parse_bt_report((unsigned char[]){0x09,0,0}, 3, &hs, &chg) == 0);
        /* rumble construction */
        unsigned char out[16];
        int n = pad_build_rumble_bt(out, sizeof out, 10, 20, 30, 40);
        CHECK("rumble-bt", n == 9 && out[0] == 0x03 && out[1] == 0x0F &&
              out[2] == 10 && out[3] == 20 && out[4] == 30 && out[5] == 40);
        n = pad_build_rumble_bt(out, sizeof out, 0, 0, 0, 0);
        CHECK("rumble-bt-stop", n == 9 && out[2] == 0 && out[5] == 0);
        n = pad_build_rumble_usb(out, sizeof out, 200, -5, 55, 66);
        CHECK("rumble-usb-clamp", n == 13 && out[0] == 0x09 &&
              out[6] == 100 && out[7] == 0 && out[8] == 55 && out[9] == 66);
        CHECK("rumble-reject-small-cap",
              pad_build_rumble_bt(out, 4, 1, 1, 1, 1) == -1);
        pad_format_raw(rep, 4, buf, sizeof buf);
        CHECK("raw-format", strstr(buf, "raw[4]: 01") == buf);
    }
    printf("padcore: %d passed, %d failed\n", pass, fail);
    return fail ? 1 : 0;
}
