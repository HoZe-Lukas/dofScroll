// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Lukas Hois-Zelinka
// dofscroll-windows.exe: the one program to start in the portable folder (the Windows starter of the
// package for all systems, scripts/make-portable-all.sh). It only starts windows\bin\dofscroll-ui.exe
// (settings window and tray icon; the interface starts the daemon itself) with the same command line
// arguments and ends. Built with the static C runtime: the Microsoft C++ runtime DLLs of the folder lie
// in windows\bin\, not next to this file.
#ifndef _WIN32
#error "portable-starter.cpp is built on Windows only"
#endif
#include <windows.h>

#include <string>

namespace {

void fail(const std::wstring &text) { ::MessageBoxW(nullptr, text.c_str(), L"dofscroll", MB_OK | MB_ICONERROR); }

// The command line without the program name (the first token, quoted or not).
std::wstring argumentsOf(const wchar_t *cmd) {
    const wchar_t *p = cmd;
    if (*p == L'"') {
        ++p;
        while (*p && *p != L'"') ++p;
        if (*p) ++p;
    } else {
        while (*p && *p != L' ' && *p != L'\t') ++p;
    }
    while (*p == L' ' || *p == L'\t') ++p;
    return p;
}

}  // namespace

int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR, int) {
    ::SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_SYSTEM32);
    std::wstring self(32768, L'\0');
    const DWORD n = ::GetModuleFileNameW(nullptr, &self[0], static_cast<DWORD>(self.size()));
    if (n == 0 || n >= self.size()) {
        fail(L"The folder of dofscroll-windows.exe cannot be determined.");
        return 1;
    }
    self.resize(n);
    const size_t cut = self.find_last_of(L"\\/");
    const std::wstring dir = cut == std::wstring::npos ? std::wstring(L".") : self.substr(0, cut);
    std::wstring binDir = dir + L"\\windows\\bin";
    std::wstring ui = binDir + L"\\dofscroll-ui.exe";
    if (::GetFileAttributesW(ui.c_str()) == INVALID_FILE_ATTRIBUTES) {
        fail(L"windows\\bin\\dofscroll-ui.exe was not found next to dofscroll-windows.exe.\n"
             L"Unpack the whole ZIP file and start the program from the unpacked folder.");
        return 1;
    }
    std::wstring cmd = L"\"" + ui + L"\"";
    const std::wstring args = argumentsOf(::GetCommandLineW());
    if (!args.empty()) cmd += L" " + args;
    STARTUPINFOW si{};
    si.cb = sizeof si;
    PROCESS_INFORMATION pi{};
    if (!::CreateProcessW(ui.c_str(), &cmd[0], nullptr, nullptr, FALSE, 0, nullptr, binDir.c_str(), &si, &pi)) {
        fail(L"dofscroll-ui.exe could not be started (error " + std::to_wstring(::GetLastError()) + L").");
        return 1;
    }
    ::CloseHandle(pi.hThread);
    ::CloseHandle(pi.hProcess);
    return 0;
}
