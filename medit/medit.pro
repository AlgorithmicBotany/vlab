TEMPLATE = app
CONFIG  += qt opengl
SOURCES  = main.cpp mw.cpp mweditor.cpp mwviewer.cpp mwdialogs.cpp \
	   colourpick.cpp colour.cpp resources.cpp
HEADERS  = mweditor.h mwviewer.h mw.h mwdialogs.h colourpick.h
TARGET   = medit

macx: {
  LIBS += -framework Carbon
  SOURCES += mainwindow.cpp
  HEADERS += mainwindow.h
  }

  RESOURCES = medit.qrc  ../libs/misc/about.qrc



MY_BASE  = ..
MY_LIBS  = misc
include( $${MY_BASE}/common.pri )
#CONFIG += debug

QT +=  opengl widgets openglwidgets
macx:{
# 
HEADERS +=		cocoabridge.h 
OBJECTIVE_SOURCES +=	cocoabridge.mm

 LIBS +=		-framework AppKit
}

!isEmpty(MAKE_BUNDLE) {

  LOCALDIR = $$DESTDIR/medit.app/Contents/Resources/English.lproj
  HELPDIR = $$DESTDIR/medit.app/Contents/Resources/Medit.help/Contents/Resources/English.lproj


  QMAKE_INFO_PLIST = Info.plist
  copyhelp.target = copyhelp
  copyhelp.commands = mkdir -p $$HELPDIR && cp -rf ../docs/VLABToolsManual.pdf $$HELPDIR  && cp -rf ../docs/Quick_Help/MeditQuickHelp.html $$HELPDIR   && cp -rf ../docs/files/*.* $$HELPDIR

  QMAKE_EXTRA_TARGETS += copyhelp

  PRE_TARGETDEPS += copyhelp

}

