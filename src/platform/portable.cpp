// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Lukas Hois-Zelinka
#include "portable.hpp"

#include "fs.hpp"

namespace spn::fs {

namespace {
struct Portable {
    std::string root, data;
};

// Looked up once per process: the executable does not move while it runs.
const Portable &portable() {
    static const Portable p = [] {
        Portable r;
        const auto exists = [](const std::string &path) {
            FileInfo i;
            return statPath(path, &i) && i.isFile;
        };
        const std::string exe = executablePath();
        if (exe.empty()) return r;
        r.root = portableRootFor(portableParentDir(exe), exists);
        if (r.root.empty()) return r;
        std::string text;
        ReadOptions opt;
        readFileBounded(r.root + "/" + portableMarkerName(), 4096, opt, &text);  // empty or unreadable: <root>/data
        r.data = portableDataDirFor(r.root, text);
        return r;
    }();
    return p;
}
}  // namespace

std::string portableRoot() { return portable().root; }
std::string portableDataDir() { return portable().data; }

}  // namespace spn::fs
