// Narrow one-shot bridge. Can affect only a window owned by the launching parent.
#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <tlhelp32.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <wchar.h>

static DWORD parent_pid(void) {
    DWORD parent = 0;
    HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snapshot == INVALID_HANDLE_VALUE) return 0;
    PROCESSENTRY32 entry = {0};
    entry.dwSize = sizeof(entry);
    if (Process32First(snapshot, &entry)) do {
        if (entry.th32ProcessID == GetCurrentProcessId()) {
            parent = entry.th32ParentProcessID;
            break;
        }
    } while (Process32Next(snapshot, &entry));
    CloseHandle(snapshot);
    return parent;
}

int wmain(int argc, wchar_t **argv) {
    if (argc != 4) return 2;
    wchar_t *end_handle = NULL, *end_pid = NULL;
    HWND window = (HWND)(uintptr_t)wcstoull(argv[2], &end_handle, 10);
    DWORD expected = (DWORD)wcstoul(argv[3], &end_pid, 10);
    DWORD owner = 0, parent = parent_pid();
    if (!end_handle || *end_handle || !end_pid || *end_pid || !IsWindow(window)) return 3;
    GetWindowThreadProcessId(window, &owner);
    if (!parent || owner != parent || expected != parent) return 4;
    if (!wcscmp(argv[1], L"toolwindow")) {
        LONG_PTR style = GetWindowLongPtr(window, GWL_EXSTYLE);
        BOOL was_visible = IsWindowVisible(window);
        BOOL needs_change = !(style & WS_EX_TOOLWINDOW) || (style & WS_EX_APPWINDOW);
        if (needs_change && was_visible) ShowWindow(window, SW_HIDE);
        SetLastError(0);
        SetWindowLongPtr(window, GWL_EXSTYLE, (style | WS_EX_TOOLWINDOW) & ~WS_EX_APPWINDOW);
        if (GetLastError()) return 5;
        SetWindowPos(window, NULL, 0, 0, 0, 0, SWP_NOMOVE|SWP_NOSIZE|SWP_NOZORDER|SWP_NOACTIVATE|SWP_FRAMECHANGED);
        if (needs_change && was_visible) ShowWindow(window, SW_SHOWNOACTIVATE);
    } else if (!wcscmp(argv[1], L"hide")) {
        ShowWindow(window, SW_HIDE);
    } else if (!wcscmp(argv[1], L"show")) {
        ShowWindow(window, SW_SHOWNOACTIVATE);
    } else if (wcscmp(argv[1], L"info")) return 2;
    typedef UINT (WINAPI *dpi_function)(HWND);
    dpi_function get_dpi = (dpi_function)(void*)GetProcAddress(GetModuleHandle(L"user32.dll"), "GetDpiForWindow");
    UINT dpi = get_dpi ? get_dpi(window) : 96;
    LONG_PTR style = GetWindowLongPtr(window, GWL_EXSTYLE);
    printf("{\"visible\":%s,\"toolwindow\":%s,\"dpi\":%u}\n", IsWindowVisible(window)?"true":"false", (style & WS_EX_TOOLWINDOW)?"true":"false", dpi ? dpi : 96);
    return 0;
}
