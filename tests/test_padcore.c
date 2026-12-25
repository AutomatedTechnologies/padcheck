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

    printf("padcore: %d passed, %d failed\n", pass, fail);
    return fail ? 1 : 0;
}
