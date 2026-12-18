// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Lukas Hois-Zelinka
// Portable mode rules (src/platform/portable.hpp) and the effect on the configuration base.
#undef NDEBUG
#include <cassert>
#include <cstdio>
#include <set>
#include <string>

#include "platform/portable.hpp"

using namespace spn;

int main() {
    auto with = [](std::set<std::string> files) {
        return [files](const std::string &p) { return files.count(p) > 0; };
    };
    const std::string m = "/dofscroll.portable";
    // marker next to the executable
    assert(portableRootFor("/p/dofscroll", with({"/p/dofscroll" + m})) == "/p/dofscroll");
    // starter layout: executable in bin/, marker one level up
    assert(portableRootFor("/p/dofscroll/bin", with({"/p/dofscroll" + m})) == "/p/dofscroll");
    // the executable's own folder wins over the parent
    assert(portableRootFor("/p/bin", with({"/p/bin" + m, "/p" + m})) == "/p/bin");
    // Windows drive root and POSIX root
    assert(portableRootFor("C:/x", with({"C:/x" + m})) == "C:/x");
    assert(portableRootFor("/bin", with({"/dofscroll.portable"})) == "/");
    // app bundle: marker next to the .app, from the executable and from the daemon in Resources
    assert(portableRootFor("/Users/u/dofscroll.app/Contents/MacOS", with({"/Users/u" + m})) == "/Users/u");
    assert(portableRootFor("/Users/u/dofscroll.app/Contents/Resources/daemon", with({"/Users/u" + m})) == "/Users/u");
    // a marker deeper inside the bundle than the allowed places does not count, nor does none at all
    assert(portableRootFor("/Users/u/dofscroll.app/Contents/MacOS", with({})).empty());
    assert(portableRootFor("/usr/bin", with({})).empty());
    assert(portableRootFor("", with({"/dofscroll.portable"})).empty());
    // combined package for all systems: marker two levels above the executable
    assert(portableRootFor("/usb/windows/bin", with({"/usb" + m})) == "/usb");
    assert(portableRootFor("/usb/linux/bin", with({"/usb" + m})) == "/usb");
    assert(portableRootFor("/usb/macos/dofscroll.app/Contents/MacOS", with({"/usb" + m})) == "/usb");
    assert(portableRootFor("/a/b/c/d", with({"/a" + m})).empty());  // three levels up is too far
    // data folder: <root>/data, or the absolute folder that the marker names
    assert(portableDataDirFor("/p", "") == "/p/data");
    assert(portableDataDirFor("/p", "text\n") == "/p/data");
    assert(portableDataDirFor("/c", "x\ndata=/media/usb/data\n") == "/media/usb/data");
    assert(portableDataDirFor("/c", "data=/media/usb/data/\r\n") == "/media/usb/data");
    assert(portableDataDirFor("C:/c", "data=E:\\data\n") == "E:/data");
    assert(portableDataDirFor("/c", "data=relative/data\n") == "/c/data");  // relative: ignored
    assert(portableDataDirFor("/c", "data=\n") == "/c/data");
    assert(portableRunDirIn("/p/data") == "/p/data/run");
    std::puts("test_portable ok");
    return 0;
}
