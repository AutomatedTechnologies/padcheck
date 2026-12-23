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
