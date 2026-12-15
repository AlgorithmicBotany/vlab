/* ******************************************************************** *
   Copyright (C) 1990-2022 University of Calgary

   This program is free software: you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation, either version 3 of the License, or
   (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program.  If not, see <https://www.gnu.org/licenses/>.
 * ******************************************************************** */

/* The one place the vlab / L-studio version and build number are set.

   Read by:
   - libs/misc/version.cpp (vlab::version_string(), build_number(), ...),
     and through it version.exe, the L-studio splash image and the
     Windows packaging script;
   - Lstudio/version.rc2, the Windows version resource that Explorer
     shows under Properties > Details.

   Keep this file to plain #defines: the Windows resource compiler
   includes it and understands nothing else. */

#ifndef __VLAB_VERSION_NUMBERS_H__
#define __VLAB_VERSION_NUMBERS_H__

#define VLAB_VERSION_MAJOR 5
#define VLAB_VERSION_MINOR 1
#define VLAB_VERSION_MINOR_MINOR 0

/* Changed manually for each release. */
#define VLAB_BUILD_NUMBER 3616
#define VLAB_BUILD_DATE "May 5th, 2026"

#endif
