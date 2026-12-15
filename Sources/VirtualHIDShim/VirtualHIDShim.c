// SPDX-License-Identifier: GPL-2.0-or-later
#include "VirtualHIDShim.h"
#include <IOKit/hidsystem/IOHIDUserDevice.h>
#include <mach/mach_time.h>

WWHIDDeviceRef ww_create_virtual_hid(CFDictionaryRef properties)
{
    return (WWHIDDeviceRef)IOHIDUserDeviceCreateWithProperties(
        kCFAllocatorDefault,
        properties,
        0
    );
}

int32_t ww_send_hid_report(WWHIDDeviceRef device, uint8_t *report, size_t length)
{
    return (int32_t)IOHIDUserDeviceHandleReportWithTimeStamp(
        (IOHIDUserDeviceRef)device,
        mach_absolute_time(),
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
