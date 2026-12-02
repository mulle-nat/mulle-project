# shellcheck shell=bash
#
#   Copyright (c) 2017 Nat! - Mulle kybernetiK
#   All rights reserved.
#
#   Redistribution and use in source and binary forms, with or without
#   modification, are permitted provided that the following conditions are met:
#
#   Redistributions of source code must retain the above copyright notice, this
#   list of conditions and the following disclaimer.
#
#   Redistributions in binary form must reproduce the above copyright notice,
#   this list of conditions and the following disclaimer in the documentation
#   and/or other materials provided with the distribution.
#
#   Neither the name of Mulle kybernetiK nor the names of its contributors
#   may be used to endorse or promote products derived from this software
#   without specific prior written permission.
#
#   THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
#   AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
#   IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
#   ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
#   LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
#   CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
#   SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
#   INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
#   CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
#   ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
#   POSSIBILITY OF SUCH DAMAGE.
#

#
# convert VfLBochum -> VfL Bochum
# HugoFiege -> Hugo Fiege
#
project::version::split_camelcase_string()
{
   # unsightly hacks to a couple of hard to split cases
   sed -e 's/ObjC/Objc/'        | \
   sed -e 's/ObjcOS/ObjcOs /'   | \
   sed -e 's/ObjcKVC/ObjcKvc /' | \
      sed -e 's/\(.\)\([A-Z]\)\([a-z_0-9]\)/\1 \2\3/g' | \
   sed 's/  / /g'
}


# convert all to uppercase, spaces and minus to '_'
# does not work well for camel case
project::version::make_cpp_string()
{
   tr '[:lower:]' '[:upper:]' | tr ' ' '_' | tr '-' '_'
}


project::version::make_directory_string()
{
   tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr '_' '-'
}


project::version::make_file_string_no_hyphen()
{
   tr '[:upper:]' '[:lower:]' | tr ' ' '_' | tr '-' '_'
}


project::version::make_file_string()
{
   tr '[:upper:]' '[:lower:]' | tr ' ' '_'
}


project::version::get_project_version()
{
   log_entry "project::version::get_project_version" "$@"

   local filename="$1"
   local versionname="$2"
   local versioncustom="${3:-NO}"
   local printtype="${4:-NO}"

   local version
   local value_part

   if [ ! -f "${filename}" ]
   then
      log_verbose "\"${filename}\" does not exist"
      return 1
   fi

   match="`grep -F -s -w "${versionname}" "${filename}" | head -1`"

   if [ -z "${match}" ]
   then
      match="`grep -E -v '^#' "${filename}" | head -1`"
   fi

   log_debug "match=${match}"

   value_part="${match}"
   if [ ! -z "${versionname}" ]
   then
      value_part="${match#*"${versionname}"}"
   fi

   case "${match}" in
      *"<<"*)
         if [ "${printtype}" = 'YES' ]
         then
            echo "<<"
            return 0
         fi

         printf "%s\n" "${match}" | \
         sed -e 's|( *\([0-9UL]* *\) *<< *[0-9]* *)|\1|g' | \
         sed -e 's|^.*(\(.*\))|\1|' | \
         sed -e 's/ *| */./g' |
         sed -e 's/ *$//' |
         tr -d 'LU'
      ;;

      "")
         log_verbose "No \"${versionname}\" found in \"${filename}\""
         return 1
      ;;

      *)
         # this is the default, that we always print
         if [ "${printtype}" = 'YES' ]
         then
            if [ "${versioncustom}" = 'YES' ]
            then
               echo "1.2.3.4"
            else
               echo "1.2.3"
            fi
            return 0
         fi

         # may stumble if there is any other number than version in the line
         version=""
         if [ "${versioncustom}" = 'YES' ]
         then
            version="`sed -n 's/^[^0-9]*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*$/\1/p' <<< "${value_part}"`"
         fi

         if [ -z "${version}" ]
         then
            version="`sed -n 's/^[^0-9]*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*$/\1/p' <<< "${value_part}"`"
            if [ -z "${version}" ]
            then
               if [ "${printtype}" = 'YES' ]
               then
                  return 1
               fi

               version="`sed -n 's/^[^0-9]*\([0-9][0-9]*\.[0-9][0-9]*\).*$/\1/p' <<< "${value_part}"`"
               if [ -z "${version}" ]
               then
                  version="`sed -n 's/^[^0-9]*\([0-9][0-9]*\).*$/\1/p' <<< "${value_part}"`"
               fi
            fi
         fi

         printf "%s\n" "$version"
      ;;
   esac

   log_debug "version=${version}"
}


# legacy name
project::version::get_header_version()
{
   log_entry "project::version::get_header_version" "$@"

   project::version::get_project_version "$@"
}


project::version::get_language_from_directoryname()
{
   log_entry "project::version::get_language_from_directoryname" "$@"

   local directory="$1"

   case "${directory}" in
      [a-z-_0-9]*)
         echo "c"
      ;;

      *)
         echo "objc"
      ;;
   esac
}


#
# Resolve the project source directory. Usually "src", but customizable via
# PROJECT_SOURCE_DIR in the mulle-sde environment. Sets RVAL to the resolved
# directory, falling back to "src" when unset or when not running inside a
# mulle-sde environment. Never emits "src" as a hardcoded literal elsewhere -
# always route source-dir lookups through here.
#
project::version::r_project_source_dir()
{
   local src

   # prefer an already exported environment variable, otherwise query mulle-env
   src="${PROJECT_SOURCE_DIR}"
   if [ -z "${src}" ]
   then
      src="`mulle-env environment get PROJECT_SOURCE_DIR 2> /dev/null`"
   fi

   if [ ! -z "${src}" ]
   then
      log_verbose "PROJECT_SOURCE_DIR resolved as \"${src}\""
   fi

   RVAL="${src:-src}"
}


project::version::get_header_from_project()
{
   log_entry "project::version::get_header_from_project" "$@"

   local project="$1"
   local language="$2"

   local filename
   local srcdir

   project::version::r_project_source_dir
   srcdir="${RVAL}"

   case "${language}" in
      c)
         project="`printf "%s\n" "${project}" | project::version::split_camelcase_string`"

         filename="${project}-version"
         if [ -f "${filename}.h" ]
         then
            printf "%s\n" "${filename}.h"
            return
         fi

         filename="${srcdir}/${project}-version"
         if [ -f "${filename}.h" ]
         then
            printf "%s\n" "${filename}.h"
            return
         fi

         filename="`project::version::make_file_string_no_hyphen <<< "${srcdir}/${project}"`"
         if [ -f "${filename}.h" ]
         then
            printf "%s\n" "${filename}.h"
            return
         fi

         filename="`project::version::make_file_string <<< "${project}.h" `"
         if [ -f "${filename}" ]
         then
            printf "%s\n" "${filename}"
            return
         fi

         # also look in the source directory itself for a "<name>.h" header,
         # which is the layout used by amalgamated projects (e.g. a source dir
         # "mulle-core" holding "mulle-core.h")
         filename="${srcdir}/${project}-version"
         if [ -f "${filename}.h" ]
         then
            printf "%s\n" "${filename}.h"
            return
         fi

         filename="`project::version::make_file_string_no_hyphen <<< "${srcdir}/${project}"`"
         if [ -f "${filename}.h" ]
         then
            printf "%s\n" "${filename}.h"
            return
         fi

         filename="`project::version::make_file_string <<< "${srcdir}/${project}.h" `"
         if [ -f "${filename}" ]
         then
            printf "%s\n" "${filename}"
            return
         fi

         echo "${srcdir}/${project}.h"
      ;;

      *|"")
         echo "${srcdir}/${project}.h"
      ;;
   esac

   set +x
}


project::version::get_formula_name_from_project()
{
   log_entry "project::version::get_formula_name_from_project" "$@"

   local project="$1"
   local language="$2"

   language="`tr '[:upper:]' '[:lower:]' <<< "${language}"`"
   case "${language}" in
      c|sh|bash)
         printf "%s\n" "${project}" \
         | project::version::split_camelcase_string \
         | project::version::make_directory_string
      ;;

      *|"")
         printf "%s\n" "${project}" # lowercase ?
      ;;
   esac
}


project::version::add()
{
   log_entry "project::version::add" "$@"

   local version="$1"
   local add_major="$2"
   local add_minor="$3"
   local add_patch="$4"
   local add_custom="$5"
   local first_minor="${6:-0}"
   local first_patch="${7:-0}"
   local first_custom="${8:-0}"

   local major
   local minor
   local patch

   major="`cut -d'.' -f 1 <<< "${version}"`"
   major="${major:-0}"
   minor="`cut -d'.' -f 2 <<< "${version}"`"
   minor="${minor:-0}"
   patch="`cut -d'.' -f 3 <<< "${version}"`"
   patch="${patch:-0}"
   custom="`cut -d'.' -f 4 <<< "${version}"`"
   custom="${custom:-0}"

   if [ "${add_major}" -ne 0 ]
   then
      major="$(expr $major + $add_major)" ||
         fail "wrong increment parameter \"${add_major}\" for major \"${major}\""
      minor="${first_minor}"
      patch="${first_patch}"
      custom="${first_custom}"
   else
      if [ "${add_minor}" -ne 0  ]
      then
         minor="$(expr $minor + $add_minor)" ||
            fail "wrong increment parameter \"${add_minor}\""
         patch="${first_patch}"
         custom="${first_custom}"
      else
         if [ "${add_patch}" -ne 0  ]
         then
            patch="$(expr $patch + $add_patch)" ||
               fail "wrong increment parameter \"${add_patch}\""
            custom="${first_custom}"
         else
            if [ "${add_custom}" -ne 0  ]
            then
               custom="$(expr $custom + $add_custom)" ||
                  fail "wrong increment parameter \"${add_custom}\""
            else
               fail "Version would not change"
            fi
         fi
      fi
   fi

   if [ "${major}" -ge 4096 ]
   then
      fail "major field is exhausted. Start a new project."
   fi

   if [ "${minor}" -ge 4096 ]
   then
      fail "minor field is exhausted. Update the major."
   fi

   if [ "${patch}" -ge 256 ]
   then
      fail "patch field is exhausted. Update the minor"
   fi


   if [ "${custom}" -ge 4096 ]
   then
      fail "custom field is exhausted. Update the major."
   fi

   case "${version}" in
      *\.*\.*\.*)
         printf "%s\n" "${major}.${minor}.${patch}.${custom}"
      ;;

      *)
         printf "%s\n" "${major}.${minor}.${patch}"
      ;;
   esac
}


#   local major
#   local minor
#   local patch
#   local custom , optional
#
#   get_major_minor_patch "${version}"
#
project::version::get_major_minor_patch_custom()
{
   log_entry "project::version::get_major_minor_patch_custom" "$@"

   local version="$1"

   major="`cut -d'.' -f 1 <<< "${version}"`"
   minor="`cut -d'.' -f 2 <<< "${version}"`"
   patch="`cut -d'.' -f 3 <<< "${version}"`"
   custom="`cut -d'.' -f 4 <<< "${version}"`"

   [ -z "${major}" -o -z "${minor}" -o -z "${patch}" ] &&
      fail "version is like \"${version}\", but must be like 1.5.0 (major.minor.patch)"
}


#   r_compat_tag "${version}"
#
#   Derive the consumer-facing compatibility channel tag (the "epoch") from a
#   version. This mirrors the MAX boundary rule of mulle-project-versioncheck,
#   so that the tag a consumer pins and the tag a producer moves agree:
#
#      0.x.y  -> latest-0.x     (for 0.x, the minor is part of the epoch)
#      a.b.c  -> latest-a       (for a != 0, the major alone)
#
#   Returns the tag in RVAL. Returns 1 (leaving RVAL empty) if the version is
#   not of the form major.minor[.patch].
#
project::version::r_compat_tag()
{
   log_entry "project::version::r_compat_tag" "$@"

   local version="$1"
   local major
   local minor

   major="${version%%.*}"
   minor="${version#*.}"
   minor="${minor%%.*}"

   case "${major}" in
      ""|*[!0-9]*)
         RVAL=""
         return 1
      ;;
   esac

   if [ "${major}" -eq 0 ]
   then
      RVAL="latest-${major}.${minor}"
   else
      RVAL="latest-${major}"
   fi
   return 0
}


project::version::set()
{
   log_entry "project::version::set" "$@"

   local version="$1"
   local versionfile="$2"
   local versionname="$3"
   local versioncustom="${4:-NO}"

   if [ -z "${versionname}" ]
   then
      #
      # An empty versionname means "the whole file is just the version"
      # (e.g. a bare VERSION file). Overwriting the file is only safe if it
      # really is trivial. Refuse to clobber a structured file - that path
      # has truncated real files (package.json, plists) in the past.
      #
      if [ -f "${versionfile}" ]
      then
         local _existing

         _existing="`cat "${versionfile}" 2>/dev/null`"
         # trivial == empty, or a single line that is only a version/number
         case "${_existing}" in
            "")
            ;;

            *$'\n'*)
               fail "Refusing to overwrite \"${versionfile}\" with just the \
version: it has multiple lines and no version key was given. Specify a key \
(e.g. \"${versionfile}:version\")."
            ;;

            *[!0-9.]*)
               fail "Refusing to overwrite \"${versionfile}\" with just the \
version: its content is not a bare version and no version key was given. \
Specify a key (e.g. \"${versionfile}:version\")."
            ;;
         esac
      fi

      redirect_exekutor "${versionfile}" printf "%s\n" "$version"
      return
   fi

   local major
   local minor
   local patch
   local custom

   project::version::get_major_minor_patch_custom "${version}"

   local value
   local scheme

   scheme="`project::version::get_project_version "${versionfile}" "${versionname}" "${versioncustom}" 'YES'`"

   local escaped_versionname_pattern
   local escaped_versionname_value
   local escaped_value

   r_escaped_sed_pattern "${versionname}"
   escaped_versionname_pattern="${RVAL}"

   r_escaped_sed_replacement "${versionname}"
   escaped_versionname_value="${RVAL}"

   local sed_script

   log_debug "Using ${scheme} scheme"

   case "${scheme}" in
      "<<")
         value="((${major}UL << 20) | ($minor << 8) | $patch)"

         r_escaped_sed_replacement "${value}"
         escaped_value="${RVAL}"

         RVAL='s/^\(.*\)'
         r_append "${RVAL}" "${escaped_versionname_pattern}"
         r_append "${RVAL}" '\([^0-9()]*\)( *( *[0-9][0-9UL]* *<< *20 *) *| *( *[0-9][0-9UL]* *<< *8 *) *| *[0-9][0-9UL]* *)\(.*\)$/'
         r_append "${RVAL}" '\1'
         r_append "${RVAL}" "${escaped_versionname_value}"
         r_append "${RVAL}" '\2'
         r_append "${RVAL}" "${escaped_value}"
         r_append "${RVAL}" '\3/'
         sed_script="${RVAL}"

         inplace_sed -e "${sed_script}" "${versionfile}" || fail "could not set version number"
      ;;

      "1.2.3"|"1.2.3.4")
         if [ "${scheme}" = "1.2.3.4" ]
         then
            value="$major.$minor.$patch.$custom"
         else
            value="$major.$minor.$patch"
         fi

         r_escaped_sed_replacement "${value}"
         escaped_value="${RVAL}"

         if [ ! -z "${versionname}" ]
         then
            RVAL='s/^\(.*\)'
            r_append "${RVAL}" "${escaped_versionname_pattern}"
            if [ "${scheme}" = "1.2.3.4" ]
            then
               r_append "${RVAL}" '\([^0-9]*\)[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\(.*\)$/'
            else
               r_append "${RVAL}" '\([^0-9]*\)[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\(.*\)$/'
            fi
            r_append "${RVAL}" '\1'
            r_append "${RVAL}" "${escaped_versionname_value}"
            r_append "${RVAL}" '\2'
            r_append "${RVAL}" "${escaped_value}"
            r_append "${RVAL}" '\3/'
         else
            RVAL='s/^\([^0-9]*\)[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*/'
            r_append "${RVAL}" "${escaped_value}"
            r_append "${RVAL}" '/'
         fi
         sed_script="${RVAL}"
      ;;

      *)
         fail "Incompatible versioning scheme in \"${versionfile}\".
${C_INFO}Use either 1.2.3[.4] or ((1 << 20) | (2 << 8) | 3)"
      ;;
   esac

   # Check for separate version component variables
   # Determine case style from versionname
   local major_suffix minor_suffix patch_suffix
   
   if [ ! -z "${versionname}" ]
   then
      local first_char="${versionname:0:1}"
      local second_char="${versionname:1:1}"
      
      # Check case of first two characters
      if [ "${first_char}" = "${first_char,,}" ] && [ "${second_char}" = "${second_char,,}" ]
      then
         # Both lowercase: use _minor
         major_suffix="_major"
         minor_suffix="_minor"
         patch_suffix="_patch"
      elif [ "${first_char}" = "${first_char^^}" ] && [ "${second_char}" = "${second_char^^}" ]
      then
         # Both uppercase: use _MINOR
         major_suffix="_MAJOR"
         minor_suffix="_MINOR"
         patch_suffix="_PATCH"
      elif [ "${first_char}" = "${first_char^^}" ] && [ "${second_char}" = "${second_char,,}" ]
      then
         # Upper then lower: use Minor (no underscore)
         major_suffix="Major"
         minor_suffix="Minor"
         patch_suffix="Patch"
      else
         # Default to uppercase
         major_suffix="_MAJOR"
         minor_suffix="_MINOR"
         patch_suffix="_PATCH"
      fi
   else
      major_suffix="_MAJOR"
      minor_suffix="_MINOR"
      patch_suffix="_PATCH"
   fi
   
   local major_name="${versionname}${major_suffix}"
   local minor_name="${versionname}${minor_suffix}"
   local patch_name="${versionname}${patch_suffix}"
   
   inplace_sed -e "${sed_script}" \
               -e "s/\(${major_name}[^0-9]*\)[0-9][0-9]*/\1${major}/" \
   -e "s/\(${minor_name}[^0-9]*\)[0-9][0-9]*/\1${minor}/" \
   -e "s/\(${patch_name}[^0-9]*\)[0-9][0-9]*/\1${patch}/" \
   "${versionfile}"
}
