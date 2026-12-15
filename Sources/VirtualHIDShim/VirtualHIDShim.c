// SPDX-License-Identifier: GPL-2.0-or-later
#include "VirtualHIDShim.h"
#include <IOKit/hidsystem/IOHIDUserDevice.h>

WWHIDDeviceRef ww_create_virtual_hid(CFDictionaryRef properties)
{
    return (WWHIDDeviceRef)IOHIDUserDeviceCreate(kCFAllocatorDefault, properties);
}

int32_t ww_send_hid_report(WWHIDDeviceRef device, uint8_t *report, size_t length)
{
    return (int32_t)IOHIDUserDeviceHandleReport(
        (IOHIDUserDeviceRef)device,
        report,
        (CFIndex)length
    );
}

void ww_destroy_virtual_hid(WWHIDDeviceRef device)
{
    if (device != NULL) {
        CFRelease((CFTypeRef)device);
    }
}
