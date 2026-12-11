TEMPLATE = app
CONFIG  += qt opengl
SOURCES  = main.cpp glcolourmap.cpp palette.cpp colourpick.cpp colour.cpp resources.cpp
HEADERS  = glcolourmap.h palette.h  colourpick.h
TARGET   = palette

macx: {
  LIBS += -framework Carbon
  SOURCES += mainwindow.cpp
  HEADERS += mainwindow.h
}

MY_BASE  = ..
MY_LIBS  = misc
include( $${MY_BASE}/common.pri )

RESOURCES = palette.qrc  ../libs/misc/about.qrc

QT +=  opengl widgets openglwidgets

!isEmpty(MAKE_BUNDLE) {

  LOCALDIR = $$DESTDIR/palette.app/Contents/Resources/English.lproj
  HELPDIR = $$DESTDIR/palette.app/Contents/Resources/Palette.help/Contents/Resources/English.lproj

  QMAKE_INFO_PLIST = Info.plist
  copyhelp.target = copyhelp
  copyhelp.commands = mkdir -p $$HELPDIR && cp -Rf '../docs/Quick_Help/PaletteQuickHelp.html' $$HELPDIR && cp -rf ../docs/VLABToolsManual.pdf $$HELPDIR && cp -rf ../docs/files/*.* $$HELPDIR
  doc_info_list.target = doc_info_list
  doc_info_list.depends = copyhelp
  doc_info_list.commands = cp doc_Info.plist $$HELPDIR/../../Info.plist 

  QMAKE_EXTRA_TARGETS += copyhelp doc_info_list

  PRE_TARGETDEPS += copyhelp doc_info_list

}
