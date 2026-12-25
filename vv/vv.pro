TEMPLATE = subdirs 
SUBDIRS = vvp2cpp vvlib vvinterpreter
vvinterpreter.depends = vvlib

MY_BASE = ..
include( $${MY_BASE}/common.pri )
