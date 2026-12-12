TEMPLATE = app
CONFIG  += qt opengl
SOURCES  = main.cpp ctrl.cpp model.cpp view.cpp viewtask.cpp perspview.cpp glutils.cpp config.cpp resources.cpp mainwindow.cpp
HEADERS  = ctrl.h view.h perspview.h mainwindow.h
TARGET   = bezieredit

macx: {
  LIBS += -framework Carbon
}

RESOURCES = bezieredit.qrc ../libs/misc/about.qrc

MY_BASE  = ..
MY_LIBS  = misc
include( $${MY_BASE}/common.pri )
QT +=  opengl widgets openglwidgets

!isEmpty(MAKE_BUNDLE) {

  LOCALDIR = $$DESTDIR/bezieredit.app/Contents/Resources/English.lproj
  HELPDIR = $$DESTDIR/bezieredit.app/Contents/Resources/BezierEdit.help/Contents/Resources/English.lproj

  QMAKE_INFO_PLIST = Info.plist
  copyhelp.target = copyhelp
  copyhelp.commands = mkdir -p $$HELPDIR && cp -rf ../docs/VLABToolsManual.pdf $$HELPDIR && cp -rf ../docs/Quick_Help/BeziereditQuickHelp.html $$HELPDIR  && cp -rf ../docs/files/*.html $$HELPDIR

  QMAKE_EXTRA_TARGETS += copyhelp

  PRE_TARGETDEPS += copyhelp
}
