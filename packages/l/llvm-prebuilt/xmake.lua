package("llvm-prebuilt")
    set_homepage("https://github.com/LeviRuntime/llvm-prebuilt")
    set_description("Matching LLVM and Clang development SDK for LeviRuntime")
    set_license("Apache-2.0 WITH LLVM-exception")
    add_urls("https://github.com/LeviRuntime/llvm-prebuilt/releases/download/v$(version)/llvm-windows-x64.tar.gz")

    add_versionfiles("versions.txt")

    add_configs("shared", { description = "Use shared C++ libraries", default = false, type = "boolean", readonly = true })
    add_configs("runtimes", { description = "MSVC runtime", default = "MD", type = "string", readonly = true })

    add_defines("CLANG_BUILD_STATIC", "LLVM_BUILD_STATIC")

    on_load(function(package)
        package:addenv("PATH", "bin")
        package:add("components", "llvm", { default = true })
        package:add("components", "clang", { default = true, deps = "llvm" })
    end)

    on_fetch("fetch")

    on_install("windows|x64", function(package)
        for _, required in ipairs({"include/clang/Frontend/CompilerInstance.h", "lib/clangFrontend.lib", "lib/LLVMCore.lib", "bin/clang.exe"}) do
            assert(os.isfile(required), "The LLVM SDK archive is missing " .. required)
        end
        for _, directory in ipairs({"include", "lib", "bin", "share"}) do
            os.cp(directory, package:installdir())
        end
        os.cp("toolchain.txt", package:installdir())
    end)

    on_test(function(package)
        local profile = io.readfile(package:installdir("toolchain.txt"))
        assert(profile:find("version=" .. package:version_str() .. "\n", 1, true), "SDK version does not match the requested package")
        assert(profile:find("runtime=MD\n", 1, true) and profile:find("linkage=static\n", 1, true), "Expected a static /MD SDK")
        assert(#os.files(package:installdir("**.dll")) == 0, "The static SDK contains shared libraries")
        assert(os.isfile(package:installdir("include/clang/Frontend/CompilerInstance.h")))
        assert(os.isfile(package:installdir("lib/clangFrontend.lib")))
        assert(os.isfile(package:installdir("lib/libclang.lib")))
        local config = package:installdir("bin/llvm-config.exe")
        assert(os.iorunv(config, {"--version"}):trim() == package:version_str())
        assert(os.iorunv(config, {"--shared-mode"}):trim() == "static")
    end)