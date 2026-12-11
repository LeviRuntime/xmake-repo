function main(package, opt)
    if opt.system then return end
    local prefix = package:installdir()
    if not os.isfile(path.join(prefix, "toolchain.txt")) then return end
    local llvm = {}
    local clang = {}
    for _, file in ipairs(os.files(path.join(prefix, "lib", "LLVM*.lib"))) do
        local name = path.basename(file)
        if name ~= "LLVM-C" then table.insert(llvm, name) end
    end
    for _, file in ipairs(os.files(path.join(prefix, "lib", "clang*.lib"))) do
        table.insert(clang, path.basename(file))
    end
    assert(#llvm > 0 and #clang > 0, "The installed LLVM C++ SDK is incomplete")
    local system = os.iorunv(path.join(prefix, "bin", "llvm-config.exe"), {"--link-static", "--system-libs"})
    local syslinks = {}
    for _, name in ipairs(os.argv(system)) do
        name = name:gsub("^%-l", ""):gsub("%.lib$", "")
        assert(not path.is_absolute(name), "The LLVM SDK contains a non-relocatable system library: " .. name)
        table.insert(syslinks, name)
    end
    local base = {
        includedirs = path.join(prefix, "include"),
        linkdirs = path.join(prefix, "lib"),
        defines = {"CLANG_BUILD_STATIC", "LLVM_BUILD_STATIC"},
        syslinks = syslinks
    }
    local result = table.clone(base)
    result.version = package:version_str()
    result.links = table.join(clang, llvm)
    result.syslinks = table.join(syslinks, {"version"})
    result.components = {
        __base = base,
        llvm = {links = llvm},
        clang = {links = clang, syslinks = {"version"}}
    }
    return result
end
