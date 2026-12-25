set(QML
    qml/CustomDialog.qml
    qml/Dialog.qml
    qml/QueryDialog.qml
    qml/SelectionDialog.qml)

# Resource paths and qmldir lines without the qml/ folder, like the installed files
foreach(FILE ${QML})
    get_filename_component(NAME ${FILE} NAME)
    set_source_files_properties(${FILE} PROPERTIES QT_RESOURCE_ALIAS ${NAME})
endforeach()

qt6_add_qml_module(nemodialogsplugin
    URI Nemo.Dialogs
    VERSION 1.0
    PLUGIN_TARGET nemodialogsplugin
    SOURCES
        ${SOURCES}
        ${HEADERS}
    QML_FILES
        ${QML}
    OUTPUT_DIRECTORY
        ${CMAKE_BINARY_DIR}/Nemo/Dialogs
)

install(TARGETS nemodialogsplugin
    RUNTIME DESTINATION "${QT_INSTALL_QML}/Nemo/Dialogs"
    BUNDLE DESTINATION "${QT_INSTALL_QML}/Nemo/Dialogs"
    LIBRARY DESTINATION "${QT_INSTALL_QML}/Nemo/Dialogs"
)

# The qmldir prefers the QML files compiled into the plugin; the plain files stay for tools and old paths
install(FILES
    ${CMAKE_BINARY_DIR}/Nemo/Dialogs/qmldir
    ${CMAKE_BINARY_DIR}/Nemo/Dialogs/nemodialogsplugin.qmltypes
    ${QML}
    DESTINATION ${QT_INSTALL_QML}/Nemo/Dialogs)
