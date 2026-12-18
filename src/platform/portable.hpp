// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Lukas Hois-Zelinka
// Portable mode, pure rules (no OS calls, unit-tested on every platform in tests/test_portable.cpp).
//
// A folder is portable when the file `dofscroll.portable` lies in it. The program looks for that
// marker next to its executable and up to two levels above it (starter layout <root>/bin/dofscroll-ui;
// the combined package for all systems <root>/windows/bin/dofscroll-ui.exe) and, inside a macOS app
// bundle, next to the .app or one level above it. In portable mode every user file lives in
// <root>/data (or in the folder that a line `data=<absolute path>` in the marker names: the launchers
// of the combined package run Linux and macOS from a copy in the user's cache and point this line at
// the data folder of the USB stick): the configuration, the profiles and the interface settings in <root>/data/dofscroll
// (the same layout as the per-user folder), the status and log files of the Windows daemon in
// <root>/data/run. Nothing is written to %APPDATA%, ~/.config or ~/Library.
#pragma once
#include <functional>
#include <string>

namespace spn {

inline const char *portableMarkerName() { return "dofscroll.portable"; }

// "/a/b/c" -> "/a/b"; "/a" -> "/"; no separator -> "".
inline std::string portableParentDir(const std::string &p) {
    const size_t i = p.find_last_of('/');
    if (i == std::string::npos) return std::string();
    return i == 0 ? std::string("/") : p.substr(0, i);
}

// exeDir: directory of the running executable ('/' separators). fileExists: injected file test.
// Returns the folder that holds the marker, or "" when the program is not portable. Order: the
// executable's own folder, its parent, the folder that holds the enclosing "<name>.app".
inline std::string portableRootFor(const std::string &exeDir, const std::function<bool(const std::string &)> &fileExists) {
    if (exeDir.empty()) return std::string();
    auto has = [&](const std::string &dir) {
        return !dir.empty() && fileExists((dir == "/" ? std::string() : dir) + "/" + portableMarkerName());
    };
    if (has(exeDir)) return exeDir;
    const std::string parent = portableParentDir(exeDir);
    if (has(parent)) return parent;
    const std::string grand = portableParentDir(parent);
    if (has(grand)) return grand;
    // Inside an app bundle: the marker lies next to the .app (the bundle itself stays sealed).
    std::string d = exeDir;
    while (!d.empty() && d != "/") {
        const size_t slash = d.find_last_of('/');
        const std::string name = slash == std::string::npos ? d : d.substr(slash + 1);
        if (name.size() > 4 && name.compare(name.size() - 4, 4, ".app") == 0) {
            const std::string root = portableParentDir(d);
            if (has(root)) return root;
            const std::string up = portableParentDir(root);
            return has(up) ? up : std::string();
        }
        d = portableParentDir(d);
    }
    return std::string();
}

// Data folder of a portable root. markerText: content of the marker file; a line "data=<absolute path>"
// (path with '/' or '\\' separators, absolute) moves the folder, anything else keeps <root>/data.
inline std::string portableDataDirFor(const std::string &root, const std::string &markerText) {
    size_t pos = 0;
    while (pos < markerText.size()) {
        size_t nl = markerText.find('\n', pos);
        if (nl == std::string::npos) nl = markerText.size();
        std::string line = markerText.substr(pos, nl - pos);
        pos = nl + 1;
        while (!line.empty() && (line.back() == '\r' || line.back() == ' ' || line.back() == '\t')) line.pop_back();
        if (line.compare(0, 5, "data=") != 0) continue;
        std::string v = line.substr(5);
        for (char &c : v)
            if (c == '\\') c = '/';
        while (v.size() > 1 && v.back() == '/') v.pop_back();
        const bool abs = !v.empty() && (v[0] == '/' || (v.size() >= 3 && v[1] == ':' && v[2] == '/'));
        if (abs) return v;
    }
    return root + "/data";
}
inline std::string portableRunDirIn(const std::string &dataDir) { return dataDir + "/run"; }

}  // namespace spn
