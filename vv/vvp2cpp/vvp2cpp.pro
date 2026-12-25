TEMPLATE = app
CONFIG += qt yacc_no_name_mangle
SOURCES = main.cpp
TARGET = vvp2cpp

QMAKE_LEX = flex
LEXSOURCES = vvp.l

QMAKE_CXXFLAGS += -Wno-deprecated-register

BISONSOURCES = vvp.y

tokens.input = BISONSOURCES
tokens.output = vvp.tab.h
tokens.commands = bison --defines=${QMAKE_FILE_OUT} -o /dev/null ${QMAKE_FILE_IN}
tokens.variable_out = GENERATED_FILES

parser.input = BISONSOURCES
parser.output = yacc.cpp
parser.commands = bison -o ${QMAKE_FILE_OUT} ${QMAKE_FILE_IN}
parser.variable_out = GENERATED_SOURCES
QMAKE_EXTRA_COMPILERS += tokens parser
lex.depends += vvp.tab.h

XXDSOURCES = ../generation/vvwrappers.hpp
xxd.output = ../generation/vvwrappers.xxd.h
xxd.commands = xxd -i ${QMAKE_FILE_IN} > ${QMAKE_FILE_OUT}
xxd.depends = $$XXDSOURCES
xxd.input = XXDSOURCES
xxd.variable_out = HEADERS
QMAKE_EXTRA_COMPILERS += xxd

MY_BASE  = ../..
MY_LIBS  =
include( $${MY_BASE}/common.pri )
