cmake_minimum_required(VERSION 3.22)
project(kwin-effect-tritafilter LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(ECM 6.0.0 REQUIRED NO_MODULE)
list(APPEND CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)

# KWin exporterar publika beroenden på DBus/Quick/Widgets — hitta dem explicit.
find_package(Qt6 REQUIRED COMPONENTS Core Gui DBus Quick Widgets)
find_package(KF6 REQUIRED COMPONENTS CoreAddons)
find_package(KWin REQUIRED)

kcoreaddons_add_plugin(tritafilter
    SOURCES main.cpp tritafilter.cpp
    INSTALL_NAMESPACE "kwin/effects/plugins"
)

target_link_libraries(tritafilter PRIVATE
    KWin::kwin
    Qt6::Core
    Qt6::Gui
    KF6::CoreAddons
)
