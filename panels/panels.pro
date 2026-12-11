TEMPLATE = app
CONFIG += qt opengl 
CONFIG += debug
SOURCES = main.cpp \
          panel.cpp \
          glwidget.cpp \
          items.cpp \
          paneledit.cpp \
          itemdialogs.cpp \
          resources.cpp
 HEADERS = panel.h \
           glwidget.h \
           paneledit.h \
           itemdialogs.h \
           items.h resources.h
TARGET = panel
MY_BASE = ..
MY_LIBS = misc
include( $${MY_BASE}/common.pri )

QT += opengl widgets openglwidgets

macx:{
# 
#HEADERS +=		cocoabridge.h 
#OBJECTIVE_SOURCES +=	cocoabridge.mm 

LIBS +=		-framework AppKit -framework Carbon
LOCALDIR = $$DESTDIR/panel.app/Contents/Resources/English.lproj
HELPDIR = $$DESTDIR/panel.app/Contents/Resources/Panel.help/Contents/Resources/English.lproj
           

  QMAKE_INFO_PLIST = Info.plist
  copyhelp.target = copyhelp
  copyhelp.commands = mkdir -p $$HELPDIR && cp -rf ../docs/VLABToolsManual.pdf $$HELPDIR  && cp -rf ../docs/Quick_Help/PanelQuickHelp.html $$HELPDIR   && cp -rf ../docs/files/*.* $$HELPDIR

  QMAKE_EXTRA_TARGETS += copyhelp

  PRE_TARGETDEPS += copyhelp


}

RESOURCES += panels.qrc ../libs/misc/about.qrc
