set(TESTNAME qmlscrolldecorator)

set(SRC
    ut_${TESTNAME}.cpp
    ut_${TESTNAME}.h
    ${COMMON_SRC}
)

add_executable(ut_${TESTNAME}
    ${SRC}
    test.qml
    offset.qml)

target_link_libraries(ut_${TESTNAME}
    Qt6::Core
    Qt6::Test
    Qt6::Qml
    Qt6::Quick
    Qt6::Gui)

add_test(NAME ut_${TESTNAME} COMMAND "xvfb-run" ${xvfbParam} ${CMAKE_BINARY_DIR}/tests/ut_qmlScrollDecorator/ut_${TESTNAME})
# A dconf profile that does not exist: the theme that the test loads is not saved for the user
set_tests_properties(ut_${TESTNAME} PROPERTIES ENVIRONMENT "DCONF_PROFILE=${CMAKE_CURRENT_BINARY_DIR}/no-dconf-profile")
