TEMPLATE = lib
LANGUAGE = C
CONFIG  += staticlib
CONFIG -= qt
TARGET   = lshade
SOURCES  = setup.c viewing.c shade.c picture.c  builtin.c symtab.c misc.c lightdef.c objdef.c options.c \
		stats.c surfdef.c
HEADERS = ../config.h  funcdefs.h \
		../patchlevel.h rayshade.h 

INCLUDEPATH += ./ ../ ../libray/ ../../cpfg/ ../../misc/libs/
QMAKE_LINK = $$QMAKE_LINK_C

# Each rule owns one output so serial, parallel and partial rebuilds agree.
BISONSOURCES = yacc.y
tokens.input = BISONSOURCES
tokens.output = .obj/y.tab.h
tokens.commands = bison -y --defines=${QMAKE_FILE_OUT} -o /dev/null ${QMAKE_FILE_IN}
tokens.variable_out = GENERATED_FILES

parser.input = BISONSOURCES
parser.output = .obj/yacc.c
parser.commands = bison -y -o ${QMAKE_FILE_OUT} ${QMAKE_FILE_IN}
parser.variable_out = GENERATED_SOURCES

FLEXSOURCES = lex.l
scanner.input = FLEXSOURCES
scanner.output = .obj/lex.c
scanner.depends = .obj/y.tab.h
scanner.commands = flex -l -o${QMAKE_FILE_OUT} ${QMAKE_FILE_IN}
scanner.variable_out = GENERATED_SOURCES
QMAKE_EXTRA_COMPILERS += tokens parser scanner

MY_LIBS =  rayimage raycommon raysurf raytext rayobj raylight misc
#QT = core
macx {
  DEFINES += MACX_OPENGL_HEADERS
  LIBS += -framework Carbon
}

MY_BASE  = ../..
include( $${MY_BASE}/common.pri )
QMAKE_CFLAGS -= Wall

