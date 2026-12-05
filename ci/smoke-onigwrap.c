#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "onigwrap.h"

int main(void)
{
    /* onigwrap_create always uses ONIG_ENCODING_UTF16_LE, so the pattern and
     * the text are UTF-16LE code units (the byte lengths are sizeof()). */
    static const uint16_t pattern[] = {'a', '(', 'b', '+', ')', 'c'};
    static const uint16_t text[] = {'x', 'x', 'a', 'b', 'b', 'b', 'c', 'y', 'y'};

    regex_t *reg = onigwrap_create(
        (const char *)pattern, (int)sizeof(pattern), 0, 0);
    if (reg == NULL) {
        fprintf(stderr, "onigwrap_create failed\n");
        return 1;
    }

    OnigRegion *region = onigwrap_region_new();
    if (region == NULL) {
        fprintf(stderr, "onigwrap_region_new failed\n");
        onigwrap_free(reg);
        return 1;
    }

    int rc = onigwrap_search(
        reg, (const char *)text, 0, (int)sizeof(text), region);
    if (rc >= 0) {
        printf("match at %d len %d\n",
               onigwrap_pos(region, 0), onigwrap_len(region, 0));
    } else {
        fprintf(stderr, "onigwrap_search failed: %d\n", rc);
    }

    onigwrap_region_free(region);
    onigwrap_free(reg);
    return rc >= 0 ? 0 : 2;
}
