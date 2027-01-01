set(PROJECT nemocontrolsplugin)

set(SRC
    ringindicator.cpp
    filteringmousearea.cpp
    nemopage.cpp
    qrc_internal_resources.cpp
    plugin.cpp
    editfilter.cpp
    nemofocussingleton.cpp
    nemowindow.cpp
    inversemousearea.cpp
    logging.cpp)

set(HEADERS
    editfilter.h
    ringindicator.h
    plugin.h
    filteringmousearea.h
    nemofocussingleton.h
    nemowindow.h
    nemopage.h
    inversemousearea.h
    logging.h)

set(QML
    qml/ActionButton.qml
    qml/ApplicationWindow.qml
    qml/Button.qml
    qml/ButtonRow.qml
    qml/CheckBox.qml
    qml/CheckDelegate.qml
    qml/CheckIndicator.qml
    qml/DatePicker.qml
    qml/EditMenu.qml
    qml/ErrorStackPage.qml
    qml/GlacierRollerItem.qml
    qml/GlacierRoller.qml
    qml/Header.qml
    qml/HeaderToolsIndicator.qml
    qml/HeaderToolsLayout.qml
    qml/IconButton.qml
    qml/Label.qml
    qml/ListViewItemWithActions.qml
    qml/ListView.qml
    qml/NemoIcon.qml
    qml/Page.qml
    qml/ProgressBar.qml
    qml/ScrollDecorator.qml
    qml/Slider.qml
    qml/Spinner.qml
    qml/TextArea.qml
    qml/TextField.qml
    qml/TabBar.qml
    qml/TabButton.qml
    qml/TimePicker.qml
    qml/ToolButton.qml)

add_library(${PROJECT} SHARED ${SRC} ${MLITE})

# Resource paths and qmldir lines without the qml/ folder, like the installed files
foreach(FILE ${QML})
    get_filename_component(NAME ${FILE} NAME)
    set_source_files_properties(${FILE} PROPERTIES QT_RESOURCE_ALIAS ${NAME})
endforeach()
set_source_files_properties(qml/CheckIndicator.qml PROPERTIES QT_QML_INTERNAL_TYPE TRUE)
set_source_files_properties(qml/EditMenu.qml PROPERTIES QT_QML_INTERNAL_TYPE TRUE)

qt6_add_qml_module(${PROJECT}
    URI Nemo.Controls
    VERSION 2.0
    PLUGIN_TARGET ${PROJECT}
    NO_GENERATE_PLUGIN_SOURCE
    CLASS_NAME QQuickNemoControlsExtensionPlugin
    NO_PLUGIN_OPTIONAL
    SOURCES
        ${SOURCES}
        ${HEADERS}
    QML_FILES
        ${QML}
    OUTPUT_DIRECTORY
        ${CMAKE_BINARY_DIR}/Nemo/Controls
)

qt6_add_resources(${PROJECT}
    PREFIX "images"
    FILES
        images/disabled-overlay-inverse.png
        images/disabled-overlay.png
        images/glacierroller-icon-arrow-down.svg
        images/listview-icon-arrow.svg
        images/listview-icon-template-s.svg
        images/no-icon.png
)

target_link_libraries(${PROJECT} PUBLIC
    Qt6::Core
    Qt6::Qml
    Qt6::Quick
    PkgConfig::MLITE)

install(TARGETS ${PROJECT}
    RUNTIME DESTINATION "${QT_INSTALL_QML}/Nemo/Controls"
    BUNDLE DESTINATION "${QT_INSTALL_QML}/Nemo/Controls"
    LIBRARY DESTINATION "${QT_INSTALL_QML}/Nemo/Controls"
)

# The qmldir prefers the QML files compiled into the plugin; the plain files stay for tools and old paths
install(FILES
    ${CMAKE_BINARY_DIR}/Nemo/Controls/qmldir
    ${CMAKE_BINARY_DIR}/Nemo/Controls/${PROJECT}.qmltypes
    ${QML}
    DESTINATION ${QT_INSTALL_QML}/Nemo/Controls)

install(DIRECTORY images
    DESTINATION ${QT_INSTALL_QML}/Nemo/Controls)
