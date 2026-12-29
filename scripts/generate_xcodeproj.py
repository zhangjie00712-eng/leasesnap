#!/usr/bin/env python3
"""Generate a clean, self-contained LeaseSnap.xcodeproj using only Python stdlib."""
import hashlib
import pathlib

ROOT = pathlib.Path("/Users/zhangjie/Desktop/anti/LeaseSnap")
XCODEPROJ = ROOT / "LeaseSnap.xcodeproj"
WORKSPACE = XCODEPROJ / "project.xcworkspace"
SCHEMES = XCODEPROJ / "xcshareddata" / "xcschemes"


def pbx_id(seed: str) -> str:
    return hashlib.sha1(seed.encode("utf-8")).hexdigest()[:24].upper()


def rel(path: pathlib.Path) -> str:
    return path.relative_to(ROOT).as_posix()


def main():
    kit_swift = sorted((ROOT / "Sources" / "LeaseKit").rglob("*.swift"))
    app_swift = sorted((ROOT / "LeaseSnapApp").rglob("*.swift"))
    all_swift = kit_swift + app_swift
    l10n_langs = ["en", "de", "es", "fr"]

    objects = []
    def add_obj(oid: str, body: str):
        objects.append(f"\t\t{oid} = {{\n{body}\n\t\t}};")

    id_project = pbx_id("PBXProject:LeaseSnap")
    id_main_group = pbx_id("PBXGroup:Main")
    id_products_group = pbx_id("PBXGroup:Products")
    id_kit_group = pbx_id("PBXGroup:LeaseKit")
    id_app_group = pbx_id("PBXGroup:LeaseSnapApp")
    id_resources_group = pbx_id("PBXGroup:Resources")
    id_target = pbx_id("PBXNativeTarget:LeaseSnap")
    id_product_ref = pbx_id("PBXFileReference:LeaseSnap.app")
    id_sources_phase = pbx_id("PBXSourcesBuildPhase:LeaseSnap")
    id_frameworks_phase = pbx_id("PBXFrameworksBuildPhase:LeaseSnap")
    id_resources_phase = pbx_id("PBXResourcesBuildPhase:LeaseSnap")
    id_proj_cfg_list = pbx_id("XCConfigurationList:Project")
    id_tgt_cfg_list = pbx_id("XCConfigurationList:Target")
    id_proj_debug = pbx_id("XCBuildConfiguration:Project:Debug")
    id_proj_release = pbx_id("XCBuildConfiguration:Project:Release")
    id_tgt_debug = pbx_id("XCBuildConfiguration:Target:Debug")
    id_tgt_release = pbx_id("XCBuildConfiguration:Target:Release")

    source_build_ids, kit_file_ids, app_file_ids = [], [], []
    for f in all_swift:
        rpath = rel(f)
        fid = pbx_id(f"FileRef:{rpath}")
        bid = pbx_id(f"BuildFile:{rpath}")
        add_obj(fid, f"\t\t\tisa = PBXFileReference;\n\t\t\tlastKnownFileType = sourcecode.swift;\n\t\t\tname = \"{f.name}\";\n\t\t\tpath = \"{rpath}\";\n\t\t\tsourceTree = SOURCE_ROOT;")
        add_obj(bid, f"\t\t\tisa = PBXBuildFile;\n\t\t\tfileRef = {fid};")
        source_build_ids.append((bid, rpath))
        (kit_file_ids if f in kit_swift else app_file_ids).append((fid, rpath))

    def add_res(name, rpath, ftype, include_build=True):
        fid = pbx_id(f"FileRef:{rpath}")
        add_obj(fid, f"\t\t\tisa = PBXFileReference;\n\t\t\tlastKnownFileType = {ftype};\n\t\t\tname = \"{name}\";\n\t\t\tpath = \"{rpath}\";\n\t\t\tsourceTree = SOURCE_ROOT;")
        bid = None
        if include_build:
            bid = pbx_id(f"BuildFile:{rpath}")
            add_obj(bid, f"\t\t\tisa = PBXBuildFile;\n\t\t\tfileRef = {fid};")
        return fid, bid

    id_infoplist, _ = add_res("Info.plist", "LeaseSnapApp/Resources/Info.plist", "text.plist.xml", include_build=False)
    id_assets, id_assets_b = add_res("Assets.xcassets", "LeaseSnapApp/Resources/Assets.xcassets", "folder.assetcatalog")
    id_storekit, id_storekit_b = add_res("LeaseSnap.storekit", "LeaseSnapApp/Resources/LeaseSnap.storekit", "text")
    id_privacy, id_privacy_b = add_res("PrivacyInfo.xcprivacy", "LeaseSnapApp/Resources/PrivacyInfo.xcprivacy", "text.xml")

    def add_variant(name):
        vg = pbx_id(f"PBXVariantGroup:{name}")
        vb = pbx_id(f"BuildFile:{name}")
        children = []
        for lang in l10n_langs:
            rpath = f"LeaseSnapApp/Resources/{lang}.lproj/{name}"
            fid = pbx_id(f"FileRef:{rpath}")
            add_obj(fid, f"\t\t\tisa = PBXFileReference;\n\t\t\tlastKnownFileType = text.plist.strings;\n\t\t\tname = {lang};\n\t\t\tpath = \"{rpath}\";\n\t\t\tsourceTree = SOURCE_ROOT;")
            children.append(fid)
        add_obj(vg, "\t\t\tisa = PBXVariantGroup;\n\t\t\tchildren = (\n" + "\n".join(f"\t\t\t\t{c}," for c in children) + f"\n\t\t\t);\n\t\t\tname = {name};\n\t\t\tsourceTree = \"<group>\";")
        add_obj(vb, f"\t\t\tisa = PBXBuildFile;\n\t\t\tfileRef = {vg};")
        return vg, vb

    id_l10n_g, id_l10n_b = add_variant("Localizable.strings")
    id_ip_g, id_ip_b = add_variant("InfoPlist.strings")

    add_obj(id_product_ref, "\t\t\tisa = PBXFileReference;\n\t\t\texplicitFileType = wrapper.application;\n\t\t\tincludeInIndex = 0;\n\t\t\tpath = LeaseSnap.app;\n\t\t\tsourceTree = BUILT_PRODUCTS_DIR;")
    add_obj(id_kit_group, "\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n" + "\n".join(f"\t\t\t\t{f}, /* {p} */" for f, p in kit_file_ids) + "\n\t\t\t);\n\t\t\tname = LeaseKit;\n\t\t\tsourceTree = \"<group>\";")
    add_obj(id_resources_group, f"\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n\t\t\t\t{id_infoplist},\n\t\t\t\t{id_privacy},\n\t\t\t\t{id_assets},\n\t\t\t\t{id_storekit},\n\t\t\t\t{id_l10n_g},\n\t\t\t\t{id_ip_g},\n\t\t\t);\n\t\t\tname = Resources;\n\t\t\tsourceTree = \"<group>\";")
    add_obj(id_app_group, "\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n" + "\n".join(f"\t\t\t\t{f}, /* {p} */" for f, p in app_file_ids) + f"\n\t\t\t\t{id_resources_group},\n\t\t\t);\n\t\t\tname = LeaseSnapApp;\n\t\t\tsourceTree = \"<group>\";")
    add_obj(id_products_group, f"\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n\t\t\t\t{id_product_ref},\n\t\t\t);\n\t\t\tname = Products;\n\t\t\tsourceTree = \"<group>\";")
    add_obj(id_main_group, f"\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n\t\t\t\t{id_kit_group},\n\t\t\t\t{id_app_group},\n\t\t\t\t{id_products_group},\n\t\t\t);\n\t\t\tsourceTree = \"<group>\";")

    add_obj(id_sources_phase, "\t\t\tisa = PBXSourcesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n" + "\n".join(f"\t\t\t\t{b}, /* {p} */" for b, p in source_build_ids) + "\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add_obj(id_frameworks_phase, "\t\t\tisa = PBXFrameworksBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add_obj(id_resources_phase, f"\t\t\tisa = PBXResourcesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n\t\t\t\t{id_assets_b},\n\t\t\t\t{id_privacy_b},\n\t\t\t\t{id_l10n_b},\n\t\t\t\t{id_ip_b},\n\t\t\t\t{id_storekit_b},\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;")

    add_obj(id_target, f"\t\t\tisa = PBXNativeTarget;\n\t\t\tbuildConfigurationList = {id_tgt_cfg_list};\n\t\t\tbuildPhases = (\n\t\t\t\t{id_sources_phase},\n\t\t\t\t{id_frameworks_phase},\n\t\t\t\t{id_resources_phase},\n\t\t\t);\n\t\t\tbuildRules = (\n\t\t\t);\n\t\t\tdependencies = (\n\t\t\t);\n\t\t\tname = LeaseSnap;\n\t\t\tproductName = LeaseSnap;\n\t\t\tproductReference = {id_product_ref};\n\t\t\tproductType = \"com.apple.product-type.application\";")
    add_obj(id_project, f"\t\t\tisa = PBXProject;\n\t\t\tattributes = {{\n\t\t\t\tBuildIndependentTargetsInParallel = 1;\n\t\t\t\tLastSwiftUpdateCheck = 1500;\n\t\t\t\tLastUpgradeCheck = 1500;\n\t\t\t}};\n\t\t\tbuildConfigurationList = {id_proj_cfg_list};\n\t\t\tcompatibilityVersion = \"Xcode 14.0\";\n\t\t\tdevelopmentRegion = en;\n\t\t\thasScannedForEncodings = 0;\n\t\t\tknownRegions = (\n\t\t\t\ten,\n\t\t\t\tde,\n\t\t\t\tes,\n\t\t\t\tfr,\n\t\t\t\tBase,\n\t\t\t);\n\t\t\tmainGroup = {id_main_group};\n\t\t\tproductRefGroup = {id_products_group};\n\t\t\tprojectDirPath = \"\";\n\t\t\tprojectRoot = \"\";\n\t\t\ttargets = (\n\t\t\t\t{id_target},\n\t\t\t);")

    common_proj = "\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;\n\t\t\t\tCLANG_ENABLE_MODULES = YES;\n\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;\n\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;\n\t\t\t\tSDKROOT = iphoneos;\n\t\t\t\tSWIFT_VERSION = 5.0;"
    add_obj(id_proj_debug, f"\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{common_proj}\n\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;\n\t\t\t\tENABLE_TESTABILITY = YES;\n\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;\n\t\t\t\tONLY_ACTIVE_ARCH = YES;\n\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;\n\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";\n\t\t\t}};\n\t\t\tname = Debug;")
    add_obj(id_proj_release, f"\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{common_proj}\n\t\t\t\tDEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";\n\t\t\t\tENABLE_NS_ASSERTIONS = NO;\n\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;\n\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-O\";\n\t\t\t\tVALIDATE_PRODUCT = YES;\n\t\t\t}};\n\t\t\tname = Release;")

    common_tgt = (
        "\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n"
        "\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;\n"
        "\t\t\t\tCODE_SIGN_STYLE = Automatic;\n"
        "\t\t\t\tCURRENT_PROJECT_VERSION = 1;\n"
        "\t\t\t\tGENERATE_INFOPLIST_FILE = NO;\n"
        "\t\t\t\tINFOPLIST_FILE = LeaseSnapApp/Resources/Info.plist;\n"
        "\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;\n"
        "\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t\t\"@executable_path/Frameworks\",\n\t\t\t\t);\n"
        "\t\t\t\tMARKETING_VERSION = 1.0.0;\n"
        "\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = io.github.zhangjie00712.leasesnap;\n"
        "\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";\n"
        "\t\t\t\tSUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";\n"
        "\t\t\t\tSUPPORTS_MACCATALYST = NO;\n"
        "\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;\n"
        "\t\t\t\tSWIFT_VERSION = 5.0;\n"
        "\t\t\t\tTARGETED_DEVICE_FAMILY = \"1\";"
    )
    add_obj(id_tgt_debug, f"\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{common_tgt}\n\t\t\t}};\n\t\t\tname = Debug;")
    add_obj(id_tgt_release, f"\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{common_tgt}\n\t\t\t}};\n\t\t\tname = Release;")
    add_obj(id_proj_cfg_list, f"\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = (\n\t\t\t\t{id_proj_debug},\n\t\t\t\t{id_proj_release},\n\t\t\t);\n\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\tdefaultConfigurationName = Release;")
    add_obj(id_tgt_cfg_list, f"\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = (\n\t\t\t\t{id_tgt_debug},\n\t\t\t\t{id_tgt_release},\n\t\t\t);\n\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\tdefaultConfigurationName = Release;")

    pbxproj = "// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n\tobjectVersion = 56;\n\tobjects = {\n" + "\n".join(objects) + f"\n\t}};\n\trootObject = {id_project};\n}}\n"
    XCODEPROJ.mkdir(parents=True, exist_ok=True)
    WORKSPACE.mkdir(parents=True, exist_ok=True)
    SCHEMES.mkdir(parents=True, exist_ok=True)
    (XCODEPROJ / "project.pbxproj").write_text(pbxproj, encoding="utf-8")
    (WORKSPACE / "contents.xcworkspacedata").write_text('<?xml version="1.0" encoding="UTF-8"?>\n<Workspace version = "1.0">\n   <FileRef location = "self:">\n   </FileRef>\n</Workspace>\n', encoding="utf-8")
    (SCHEMES / "LeaseSnap.xcscheme").write_text(f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "1500" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{id_target}" BuildableName = "LeaseSnap.app" BlueprintName = "LeaseSnap" ReferencedContainer = "container:LeaseSnap.xcodeproj"></BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{id_target}" BuildableName = "LeaseSnap.app" BlueprintName = "LeaseSnap" ReferencedContainer = "container:LeaseSnap.xcodeproj"></BuildableReference>
      </BuildableProductRunnable>
      <StoreKitConfigurationFileReference identifier = "../../LeaseSnapApp/Resources/LeaseSnap.storekit"></StoreKitConfigurationFileReference>
   </LaunchAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES"></ArchiveAction>
</Scheme>
""", encoding="utf-8")
    print(f"Generated LeaseSnap.xcodeproj ({len(kit_swift)} LeaseKit + {len(app_swift)} app Swift files)")


if __name__ == "__main__":
    main()
