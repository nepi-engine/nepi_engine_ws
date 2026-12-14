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
sudo -v

success=1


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
if [[ ! -v NEPI_INTERFACES_BUILD ]]; then
  NEPI_INTERFACES_BUILD=/mnt/nepi_storage/nepi_src/nepi_engine_ws/build_release/nepi_interfaces
fi
if [[ ! -v NEPI_CONFIG ]]; then
    NEPI_CONFIG=/mnt/nepi_config
fi
if [[ ! -v NEPI_BASE ]]; then
    NEPI_BASE=/opt/nepi
fi
if [[ ! -v NEPI_API ]]; then
    NEPI_API=/opt/nepi/nepi_engine/lib/python3/dist-packages/nepi_api
fi
if [[ ! -v NEPI_APPS ]]; then
    NEPI_APPS=/opt/nepi/nepi_engine/share/nepi_apps/params
fi
if [[ ! -v NEPI_RUI ]]; then
    NEPI_RUI=${NEPI_BASE}/nepi_rui
fi
if [[ ! -v NEPI_RUI_SRC ]]; then
    NEPI_RUI_SRC=${NEPI_BASE}/nepi_rui/src/rui_webserver/rui-app/src
fi
if [[ ! -v NEPI_RUI_APPS ]]; then
    NEPI_RUI_APPS=${NEPI_BASE}/nepi_rui/src/rui_webserver/rui-app/src/apps
fi
if [[ ! -v NEPI_ENGINE ]]; then
    NEPI_ENGINE=${NEPI_BASE}/nepi_engine
fi
if [[ ! -v NEPI_ETC ]]; then
    NEPI_ETC=${NEPI_BASE}/etc
fi


export SETUPTOOLS_USE_DISTUTILS=stdlib


sudo sudo mkdir ${SCFG}/patch 2>/dev/null
patch_folder=${SCFG}/patch
if [ -n "$(find "$patch_folder" -maxdepth 0 -type d -empty 2>/dev/null)" ]; then
  echo "No NEPI patches found"
else
  echo "Deleting NEPI Patches in System Config"
  sudo rm -r ${SCFG}/patch/* 2>/dev/null
fi

NEPI_ENGINE_SRC_ROOTDIR=`pwd`
HIGHLIGHT='\033[1;34m' # LIGHT BLUE
ERROR='\033[0;31m' # RED
CLEAR='\033[0m'

DO_SDK=1
DO_RUI=1

# Parse args
while getopts s: arg 
do
  case $arg in
  s)  
    case ${OPTARG} in
      sdk | SDK)
        DO_SDK=0;;
      rui | RUI)
        DO_RUI=0;;
      *) 
        printf "${ERROR}Unknown component to skip: %s... exiting\n${CLEAR}" ${OPTARG}
        success=0
    esac;;
  
  ?)  printf "${ERROR}Unexpected argument... exiting\n${CLEAR}"
      success=0
  esac
done

printf "\n${HIGHLIGHT}***** Build/Install NEPI Engine *****${CLEAR}\n"


export CONFIG_USER=$(id -un 1000)
export BUILD_FOLDER=$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)



####################################
# Run NEPI Bash Setup Script

script_file=nepi_bash_setup.sh
script_path=${BUILD_FOLDER}/nepi_setup/scripts/${script_file}
echo "Sourcing ${script_path}"
if ! source $script_path; then
    script_error=$?
    echo "Script ${script_path} failed with error ${script_error}"
    success=0 
fi


####################################
# Run NEPI Folder Setup Script

script_file=nepi_folders_setup.sh
script_path=${BUILD_FOLDER}/nepi_setup/scripts/${script_file}
if ! source $script_path; then
    script_error=$?
    echo "Script ${script_path} failed with error ${script_error}"
    success=0 
fi



####################################
# Run NEPI Files Setup Script

script_file=nepi_files_setup.sh
script_path=${BUILD_FOLDER}/nepi_setup/scripts/${script_file}
if ! source $script_path; then
    script_error=$?
    echo "Script ${script_path} failed with error ${script_error}"
    success=0 
fi


####################################
# Run NEPI Config Setup Script

script_file=nepi_setup.sh
script_path=${BUILD_FOLDER}/nepi_setup/scripts/${script_file}
SHOW_MENU=0
if ! source $script_path $SHOW_MENU; then
    script_error=$?
    echo "Script ${script_path} failed with error ${script_error}"
    success=0 
fi


#####################################
######       NEPI Code Build         #####\
# RUI build
cd $BUILD_FOLDER

script_file=build_nepi_code.sh
script_path=${BUILD_FOLDER}/${script_file}
if ! source_script $script_path; then
    script_error=$?
    echo "Script ${script_path} failed with error ${script_error}"
fi



#####################################
######       NEPI RUI Build        #####\
# RUI build
cd $BUILD_FOLDER

script_file=build_nepi_rui.sh
script_path=${BUILD_FOLDER}/${script_file}
if ! source_script $script_path; then
    script_error=$?
    echo "Script ${script_path} failed with error ${script_error}"
fi


