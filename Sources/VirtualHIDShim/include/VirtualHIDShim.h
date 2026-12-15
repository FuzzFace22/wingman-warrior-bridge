#include <CoreFoundation/CoreFoundation.h>
#include <stddef.h>
#include <stdint.h>

typedef void *WWHIDDeviceRef;

WWHIDDeviceRef ww_create_virtual_hid(CFDictionaryRef properties);
int32_t ww_send_hid_report(WWHIDDeviceRef device, uint8_t *report, size_t length);
void ww_destroy_virtual_hid(WWHIDDeviceRef device);
