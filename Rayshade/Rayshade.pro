TEMPLATE = subdirs 
LANGUAGE = C

MY_BASE = ..
SUBDIRS = libray libshade rayshade raypaint
rayshade.depends = libray libshade
raypaint.depends = libray libshade
MY_BASE  = ..
include( $${MY_BASE}/common.pri )
