#!/bin/bash
#
# Copyright (c) 2024 Numurus <https://www.numurus.com>.
#
# This file is part of nepi engine ws (nepi_engine_ws) repo
# (see https://github.com/nepi-engine/nepi_engine_ws)
#
# License: NEPI Engine WS Tools and NEPI software deployed and/or compiled with these tools
# are licensed under the "Numurus Software License",
# which can be found at: <https://numurus.com/wp-content/uploads/Numurus-Software-License-Terms.pdf>
#
# Redistributions in source code must retain this top-level comment block.
# Plagiarizing this software to sidestep the license obligations is illegal.
#
# Contact Information:
# ====================
# - mailto:nepi@numurus.com
#

# NEPI Engine Build/Install Script
# This script is a convenience to build/install all nepi-engine components at once.
# Users can optionally skip specific components

# Note, this script assumes that basic NEPI engine filesystem setup and dependency installation
# has already been completed. See
# https://github.com/nepi-engine/nepi_rootfs_tools
# for details.

# It also assumes that preliminary NEPI RUI and NEPI BOT build environment setup is complete. See
# https://github.com/nepi-engine/nepi_rui
# https://github.com/nepi-engine/nepi-bot
# for details

# Note, this script deploys the RUI to on host system and builds the components sequentially. It may be more efficient for you to
# run these steps in parallel in different terminals. Similarly, once everything has been built
# once for a system, it will be more efficient to build individual components that are modified.
sudo -v

CONFIG_USER=nepi
bfile=/home/${CONFIG_USER}/.bashrc
ufile=/home/${CONFIG_USER}/.nepi_bash_utils

if [[ -f "$ufile" ]]; then
    echo "Sourcing NEPI Utils bash file at: ${ufile}"
    source $ufile
else
    echo "NEPI Utils bash file not found at: ${ufile}"
    return 
fi

# Set NEPI folder variables if not configured by nepi aliases bash script
if [[ ! -v NEPI_USER ]]; then
    NEPI_USER=nepi
fi
if [[ ! -v NEPI_HOME ]]; then
    NEPI_HOME=/home/${NEPI_USER}
fi
if [[ ! -v NEPI_DOCKER ]]; then
    NEPI_DOCKER=/mnt/nepi_docker
fi
if [[ ! -v NEPI_STORAGE ]]; then
   NEPI_STORAGE=/mnt/nepi_storage
fi
if [[ ! -v NEPI_CONFIG ]]; then
    NEPI_CONFIG=/mnt/nepi_config
fi
if [[ ! -v NEPI_BASE ]]; then
    NEPI_BASE=/opt/nepi
fi
if [[ ! -v NEPI_RUI ]]; then
    NEPI_RUI=${NEPI_BASE}/nepi_rui
fi
if [[ ! -v NEPI_ENGINE ]]; then
    NEPI_ENGINE=${NEPI_BASE}/nepi_engine
fi
if [[ ! -v NEPI_ETC ]]; then
    NEPI_ETC=${NEPI_BASE}/etc
fi

# RUI build

echo $run_folder

NEPI_ENGINE_SRC_ROOTDIR=`pwd`
HIGHLIGHT='\033[1;34m' # LIGHT BLUE
ERROR='\033[0;31m' # RED
CLEAR='\033[0m'

# Wall-clock marker so the summary at the end can separate the rsync/setup
# preamble from the npm build itself.
_rui_script_start=$(date +%s)








# ###############################################
# # App RUI Overide Deploy
OVERIDE_NAME=rui

SCRIPT_FOLDER=$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)

SOURCE_NAME=nepi_apps
SOURCE_PATH=${SCRIPT_FOLDER}/${SOURCE_NAME}

DEST_NAME=nepi_${OVERIDE_NAME}
DEST_PATH=${SCRIPT_FOLDER}/${DEST_NAME}
echo "Updating SDK source from ${SOURCE_PATH} to ${DEST_PATH} "
shopt -s nullglob
for dir in "$SOURCE_PATH"/*/; do
    # Ensure the directory actually exists (handles empty folders safely)
    source_path=${dir}${OVERIDE_NAME}
    echo "Checking app Folder ${source_path}"
    if [[ -d "$source_path" ]]; then
        echo "Copying app files from ${source_path} to ${DEST_PATH}"
        sudo cp -r ${source_path}/* ${DEST_PATH}/ 
    fi
done


###############################################
# nepi_src Overide Deploy

SCRIPT_FOLDER=$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)

OVERIDE_NAME=rui
SOURCE_NAME=nepi_${OVERIDE_NAME}
SOURCE_PATH=${SCRIPT_FOLDER}/src/nepi_src/${SOURCE_NAME}
DEST_PATH=${SCRIPT_FOLDER}/nepi_${OVERIDE_NAME}
echo "Updating SDK source from ${SOURCE_PATH} to ${DEST_PATH} "
if [[ -d "$SOURCE_PATH" ]]; then
        echo "Copying app files from ${SOURCE_PATH} to ${DEST_PATH}"
        sudo cp -r ${SOURCE_PATH}/* ${DEST_PATH}/ 

fi

###############################################
# nepi system Overide Deploy


SCRIPT_FOLDER=$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)

OVERIDE_NAME=rui
system_source_path="${NEPI_CONFIG}/system_cfg/src/nepi_${OVERIDE_NAME}"
SOURCE_PATH=$system_source_path
DEST_PATH=${SCRIPT_FOLDER}/nepi_${OVERIDE_NAME}
echo "Updating SDK source from ${SOURCE_PATH} to ${DEST_PATH} "
if [[ -d "$SOURCE_PATH" ]]; then
        echo "Copying app files from ${SOURCE_PATH} to ${DEST_PATH}"
        sudo cp -r ${SOURCE_PATH}/* ${DEST_PATH}/ 

fi




# ###############################################
# # nepi system Overide Deploy

SCRIPT_FOLDER=$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)

OVERIDE_NAME=rui
system_source_path="${NEPI_CONFIG}/system_cfg/nepi_${OVERIDE_NAME}"
SOURCE_PATH=$system_source_path
DEST_PATH=${SCRIPT_FOLDER}/nepi_${OVERIDE_NAME}
echo "Updating SDK source from ${SOURCE_PATH} to ${DEST_PATH} "
if [[ -d "$SOURCE_PATH" ]]; then
        echo "Copying app files from ${SOURCE_PATH} to ${DEST_PATH}"
        sudo cp -r ${SOURCE_PATH}/* ${DEST_PATH}/ 

fi





#####################################
######  NEPI RUI Install and Build
echo ""
rui_build_folder="${NEPI_BASE}/nepi_rui/src/rui_webserver/rui-app/src"

SCRIPT_FOLDER=$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)
echo "Installing NEPI RUI Base File System "
sudo rsync -arp ${SCRIPT_FOLDER}/src/nepi_rui/ ${NEPI_BASE}/nepi_rui/
sudo chmod 775 -R ${NEPI_BASE}/nepi_rui/src/rui_webserver/rui-app/src
echo "NEPI RUI Deploy Finished"


# ###############################################
# # nepi system Overide Deploy


echo ""
echo "Updating NEPI RUI App File System"
NEPI_RUI_APPS=${NEPI_RUI}/src/rui_webserver/rui-app/src/apps
NEPI_RUI_APPS_IF=${NEPI_RUI}/src/rui_webserver/rui-app/src/Nepi_IF_Apps.js
cd $NEPI_RUI_APPS
directory=$NEPI_RUI_APPS
import_string=''
map_string=''

for file in "$directory"/*; do
  if [ -f "$file" ]; then
    echo "Processing file: $file"
    rui_main_file=''
    rui_main_class=''
    load_yaml_file $file
    if [[ -n "$rui_main_file" && -n "$rui_main_class" ]]; then
        echo $rui_main_file
        rui_filename="./${rui_main_file%.*}"
        echo $rui_main_class
        import_string="${import_string} \n import ${rui_main_class} from \"$rui_filename\" " 
        map_string="${map_string} \n [\"${rui_main_class}\", ${rui_main_class}]," 
    else
        echo "RUI info not found in file ${file}"
    fi
  fi
done

echo ""
echo "Updating App Map Lines in file ${NEPI_RUI_APPS_IF} with:"
if [[ "${map_string: -1}" == "," ]]; then
  map_string="${map_string%,}"
fi
echo -e $map_string
line_num=31
sed -i "${line_num}s/.*/${map_string}/" "$NEPI_RUI_APPS_IF"

echo ""
echo "Updating App Import Lines in file ${NEPI_RUI_APPS_IF} with:"
echo -e $import_string
line_num=27
sed -i "${line_num}s|.*|${import_string}|" "$NEPI_RUI_APPS_IF"

echo ""







echo "NEPI RUI Setup Finished"


######       NEPI RUI           #####
echo ""
echo "Starting NEPI RUI Build"
cd $NEPI_RUI
${NEPI_RUI}/venv/bin/activate 2>/dev/null
if [[ -f ${NEPI_HOME}/.nvm/nvm.sh ]]; then
    source ${NEPI_HOME}/.nvm/nvm.sh
    source ./devenv.sh
    cd src/rui_webserver/rui-app/
    # Outside rui-app, so the RUI webserver's /files route can't serve it and the
    # chmod -R 775 above doesn't reach it. umask 077 makes the key owner-only (600).
    RUI_KEY_PATH="/opt/nepi/nepi_rui/keys/rui_key"   # keep in sync with nepi_keys.py
    RUI_KEY_NEW="${RUI_KEY_PATH}.new"
    mkdir -p "$(dirname "${RUI_KEY_PATH}")"
    ( umask 077; python3 -c "import secrets; open('${RUI_KEY_NEW}', 'w').write(secrets.token_hex(32))" )
    export REACT_APP_RUI_KEY=$(cat "${RUI_KEY_NEW}")
    echo "Generated new RUI key for this build"
    # Build profiles. All numbers measured on this hardware; see the
    # RUI Build Speed entry in CLAUDE.md for the full matrix.
    #
    #   ruibld                 DEV      ~24s   650KB gz   debuggable + lint
    #   RUI_RELEASE=1 ruibld   RELEASE  ~15s   292KB gz   minified, no debugging
    #
    # DEV is the default because the person running a build by hand is almost
    # always about to look at the result in a browser. It does NOT minify: a
    # full `source-map` over a minified bundle costs ~38s (npm build 16s -> 54s),
    # while simply not minifying costs nothing but size and makes the cheap
    # line-only source map accurate, since the bundle still has real lines.
    #
    # RELEASE is what belongs in a container image build: the artifact is small
    # and nobody debugs it in place.
    #
    # Every value below is an overridable default, so any single axis can be
    # flipped for one build regardless of profile -- e.g.
    #   RUI_SKIP_LINT=1 ruibld              dev build, no lint pass (~16s)
    #   RUI_RELEASE=1 GENERATE_SOURCEMAP=true ruibld   minified + full map
    if [[ "${RUI_RELEASE}" == "1" ]]; then
        export GENERATE_SOURCEMAP=${GENERATE_SOURCEMAP:-false}
        export RUI_UNMINIFIED=${RUI_UNMINIFIED:-0}
        export RUI_SKIP_LINT=${RUI_SKIP_LINT:-1}
        _rui_profile="release"
    else
        export GENERATE_SOURCEMAP=${GENERATE_SOURCEMAP:-true}
        export RUI_UNMINIFIED=${RUI_UNMINIFIED:-1}
        # Lint stays on for dev: eslint-loader is the only real linting in this
        # repo (`npm run lint` is prettier, i.e. formatting). It costs ~8s and
        # only ever warns, so it changes no output -- but it is the only way
        # those warnings are ever seen.
        export RUI_SKIP_LINT=${RUI_SKIP_LINT:-0}
        _rui_profile="dev"
    fi

    _rui_npm_start=$(date +%s)
    if npm run build; then
        mv -f "${RUI_KEY_NEW}" "${RUI_KEY_PATH}"
        echo "RUI build succeeded -- new RUI key installed at ${RUI_KEY_PATH}"
    else
        rm -f "${RUI_KEY_NEW}"
        printf "${ERROR}RUI build failed -- keeping previous RUI key${CLEAR}\n"
    fi
    _rui_npm_end=$(date +%s)
    printf "\n${HIGHLIGHT}RUI timing (%s): setup+rsync %ss | npm build %ss | total %ss${CLEAR}\n" \
        "$_rui_profile" \
        "$((_rui_npm_start - _rui_script_start))" \
        "$((_rui_npm_end - _rui_npm_start))" \
        "$((_rui_npm_end - _rui_script_start))"

    # This script is SOURCED by the ruibld shell function, so every `export`
    # above would otherwise persist in the interactive shell and silently apply
    # to every later build in that terminal -- a one-off `RUI_RELEASE=1 ruibld`
    # would quietly turn every subsequent ruibld into a release build.
    unset GENERATE_SOURCEMAP RUI_UNMINIFIED RUI_SKIP_LINT RUI_RELEASE _rui_profile REACT_APP_RUI_KEY RUI_KEY_NEW
    deactivate 2>/dev/null
    cd ${NEPI_ENGINE_SRC_ROOTDIR}
    printf "\n${HIGHLIGHT}*** NEPI RUI Build Finished *** ${CLEAR}\n"
else
    printf "\n${HIGHLIGHT}*** Skipping NEPI RUI Build. RUI Webserver not installed *** ${CLEAR}\n"
fi

#####################################


