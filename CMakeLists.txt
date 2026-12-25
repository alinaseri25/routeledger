cmake_minimum_required(VERSION 3.16)

file(READ "${CMAKE_SOURCE_DIR}/version.txt" VERSION_STRING)
string(STRIP "${VERSION_STRING}" VERSION_STRING)

string(REPLACE "." ";" VERSION_LIST ${VERSION_STRING})
list(GET VERSION_LIST 0 VERSION_MAJOR)
list(GET VERSION_LIST 1 VERSION_MINOR)
list(GET VERSION_LIST 2 VERSION_PATCH)

math(EXPR VERSION_CODE "${VERSION_MAJOR} * 10000 + ${VERSION_MINOR} * 100 + ${VERSION_PATCH}")

project(RouteLedger VERSION ${VERSION_STRING} LANGUAGES CXX)

configure_file(version.h.in version.h @ONLY)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Sql Positioning)

qt_standard_project_setup(REQUIRES 6.10)

# Content of downloaded design from Figma to Qt or similar
if(EXISTS "${CMAKE_CURRENT_LIST_DIR}/importedcontent/CMakeLists.txt")
    add_subdirectory(${CMAKE_CURRENT_LIST_DIR}/importedcontent)
endif()

qt_add_executable(RouteLedger
    main.cpp
    ledgerstore.cpp ledgerstore.h
    trips.cpp tripcalendar.cpp
    jsontransfer.cpp
)

target_include_directories(RouteLedger PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")

qt_add_qml_module(RouteLedger
    URI RouteLedger
    QML_FILES
        Main.qml
        theme/LedgerTheme.qml
        components/AppHeader.qml
        components/TripCard.qml
        components/SearchChoice.qml
        components/TripCalendar.qml
        components/TripEditor.qml
        components/JsonTransfer.qml
        components/Toast.qml
        pages/HomePage.qml
        pages/PlacesPage.qml
        pages/ActivitiesPage.qml
        components/ActivityEditor.qml
        components/PlaceEditor.qml
        components/PlaceCard.qml
    SOURCES
        uibackend.h uibackend.cpp
)

qt6_add_resources(RouteLedger "qmlchartsgallery"
    PREFIX "/"
    FILES
        version.txt
        migrations/001_initial.sql
        migrations/002_travel_activities.sql
        migrations/003_trips.sql
        assets/icon-256.png
)

if(WIN32)
    set_target_properties(RouteLedger PROPERTIES
        OUTPUT_NAME "Route Ledger"
    )
elseif(ANDROID)
    set_target_properties(RouteLedger PROPERTIES
        OUTPUT_NAME "RouteLedger"
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
    )
    set_target_properties(RouteLedger PROPERTIES
        QT_ANDROID_PACKAGE_SOURCE_DIR
        ${CMAKE_CURRENT_SOURCE_DIR}/android
        QT_ANDROID_VERSION_NAME "${VERSION_STRING}"
        QT_ANDROID_VERSION_CODE "${VERSION_CODE}"
    )
elseif(UNIX AND NOT ANDROID)
    set_target_properties(RouteLedger PROPERTIES
        OUTPUT_NAME "Route Ledger"
    )
endif()



# Qt for iOS sets MACOSX_BUNDLE_GUI_IDENTIFIER automatically since Qt 6.1.
# If you are developing for iOS or macOS you should consider setting an
# explicit, fixed bundle identifier manually though.
set_target_properties(RouteLedger PROPERTIES
    #    MACOSX_BUNDLE_GUI_IDENTIFIER com.example.RouteLedger
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(RouteLedger
    PRIVATE
        Qt6::Quick
        Qt6::QuickControls2
        Qt6::Sql
        Qt6::Positioning
)

install(TARGETS RouteLedger
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
