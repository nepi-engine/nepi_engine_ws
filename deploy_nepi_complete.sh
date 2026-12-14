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

dclean=$1
echo $dclean
DCLEAN=0
if [[ $dclean -eq 1 ]]; then
  DCLEAN=1
fi

CONFIG_USER=$(id -un)
buid_folder=$(pwd)

#######################################################################################################
# Usage: $ ./deploy_nepi_engine_complete.sh
#
# This script copies the complete nepi_engine source code to proper filesystem locations on target
# hardware in preparation for building nepi-engine from source. 
#
# It can be run from a development host or directly on the target hardware as described in this
# repository's README
#
SOURCE_FOLDER=$(pwd)


if [[ ! -v NEPI_REPO_NAME  ]]; then
  NEPI_REPO_NAME='nepi_engine_ws'
fi

if [[ ! -v NEPI_REPO_FOLDER ]]; then
  NEPI_REPO_FOLDER=/home/${CONFIG_USER}/${NEPI_REPO_NAME}
fi

cd $NEPI_REPO_FOLDER
fw_version=$(dev_version_string $(git tag --sort=v:refname | tail -1))
echo "########################################"
echo "Deploying NEPI Version ${fw_version}"
echo "########################################"
echo ""
#echo ${fw_version} > ${SOURCE_FOLDER}/src/nepi_engine/nepi_env/etc/fw_version.txt 



# The script requires the following environment variable be set
#    NEPI_REMOTE_SETUP: Indicates whether running from development host or directly on target 
#                      (1 = Dev. Host, 0 = From Target)
# In the case that NEPI_REMOTE_SETUP == 1, some further environment variables must be set
#    NEPI_TARGET_IP: Target IP address/hostname
     NEPI_TARGET_IP=${NEPI_IP} #/${NEPI_DEVICE_ID}
     echo "Using target IP: ${NEPI_TARGET_IP}"
#    NEPI_DEPLOY_USERNAME: Target username

     if [[ "$NEPI_MODE" == 'HOST' ]]; then
        NEPI_DEPLOY_USERNAME=$CONFIG_USER
     else
        NEPI_DEPLOY_USERNAME=nepihost
     fi
    NEPI_LIVE_USER=nepi

#    NEPI_SSH_KEY: Private SSH key for SSH/Rsync to target (as applicable)
     NEPI_SSH_KEY=/home/${USER}/.ssh/nepi_default_ssh_key
#    NEPI_TARGET_SRC_DIR: Directory to deploy source code to
     NEPI_TARGET_SRC_DIR=/mnt/nepi_storage/nepi_src
#    NEPI_SETUP_SRC_DIR: Directory to deploy setup source to
     NEPI_SETUP_SRC_DIR=/home/${NEPI_DEPLOY_USERNAME}


#######################################################################################################
# # Clear known hosts keys
# sudo rm /home/${CONFIG_USER}/.ssh/known*
########################################


if [[ ! -v DEPLOY_3RD_PARTY ]]; then
  DEPLOY_3RD_PARTY=0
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

NEPI_SSH_KEY=/home/${CONFIG_USER}/.ssh/nepi_default_ssh_key
if [[ ! -v NEPI_SSH_KEY_PATH ]]; then
  NEPI_SSH_KEY_PATH=$NEPI_SSH_KEY
fi

if [[ -z "${NEPI_REMOTE_SETUP}" ]]; then
  echo "Must have environtment variable NEPI_REMOTE_SETUP set"
  return 
fi

if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
  echo "Running in Local Mode"

elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then

  if ! pingn; then
    echo ""NEPI Device Not Connected""
    return 
  fi
  echo $NEPI_TARGET_IP
  if [[ -z "${NEPI_TARGET_IP}" ]]; then
    echo "Remote setup requires env. variable NEPI_TARGET_IP be assigned"
    return 
  fi
  if [[ -z "${NEPI_DEPLOY_USERNAME}" ]]; then
    echo "Remote setup requires env. variable NEPI_DEPLOY_USERNAME be assigned"
    return 
  fi

  if [[ -z "${NEPI_SSH_KEY}" ]]; then
    echo "Remote setup requires env. variable NEPI_SSH_KEY be assigned"
    return 
  fi
  ssh-keygen -f "/home/${CONFIG_USER}/.ssh/known_hosts" -R "${NEPI_TARGET_IP}"
fi


if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
    sudo -v
elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then
    sshnhc
fi



echo "Starting NEPI source-code deploy process"
if [[ $NEPI_REMOTE_SETUP -eq 1 ]]; then
  echo "Running in REMOTE mode"
else
  echo "Running in LOCAL mode"
fi








RSYNC_EXCLUDES=" --exclude .git --exclude .gitmodules --exclude .catkin_tools/profiles/*/packages --exclude devel_* --exclude logs_* --exclude install_* --exclude nepi_3rd_party*"
echo "Excluding ${RSYNC_EXCLUDES}"

echo "Deploying NEPI Setup Source from ${SOURCE_FOLDER}/nepi_setup to ${NEPI_SETUP_SRC_DIR}/nepi_setup"
  # Deploy Setup Folders

if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
  sudo rsync -arh --chown=1000:1000 --delete  ${RSYNC_EXCLUDES} ${SOURCE_FOLDER}/nepi_setup/* ${NEPI_SETUP_SRC_DIR}/nepi_setup/
elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then
  rsync -azhe "ssh -i ${NEPI_SSH_KEY} -o StrictHostKeyChecking=no" --chown=1000:1000 --delete ${RSYNC_EXCLUDES} ${SOURCE_FOLDER}/nepi_setup ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP}:${NEPI_SETUP_SRC_DIR}/
fi

echo ""
echo "--------------------------------------------"
echo "DEPLOYING CONFIG UPDATES"
echo ""

sudo sudo mkdir ${SCFG}/patch 2>/dev/null
patch_folder=${SCFG}/patch
if [ -n "$(find "$patch_folder" -maxdepth 0 -type d -empty 2>/dev/null)" ]; then
  echo "No NEPI patches found"
else
  echo "Deleting NEPI Patches in System Config"
  sudo rm -r ${SCFG}/patch/* 2>/dev/null
fi

echo "Updating NEPI System Config files from ${SOURCE_FOLDER}/nepi_setup/resources/etc to ${NEPI_CONFIG}/system_cfg"
  # Deploy Docker Folder

if [[ $DCLEAN -eq 1 ]]; then
  # echo "Stopping NEPI Software"
  # if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
  #   sudo systemctl stop nepi_docker
  #   bash ${NEPI_CONFIG}/docker_cfg/nepi_docker_stop.sh
  # elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then
  #   ssh -o StrictHostKeyChecking=no -p 22 -i ${NEPI_SSH_KEY} ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP} \
  #   "sudo -S systemctl stop nepi_docker && sudo -S bash ${NEPI_CONFIG}/docker_cfg/nepi_docker_stop.sh"
  # fi






  echo "Clearing NEPI user config from ${NEPI_CONFIG}/system_cfg"
  if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
   find ${NEPI_CONFIG}/system_cfg -mindepth 1 -path ${NEPI_CONFIG}/system_cfg/etc -prune -o -exec rm -rf {} + 2>/dev/null
    sudo rsync -arh --chown=1000:1000   ${RSYNC_EXCLUDES} ${SOURCE_FOLDER}/nepi_setup/resources/etc/* ${NEPI_CONFIG}/system_cfg/etc/
  elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then
    ssh -o StrictHostKeyChecking=no -p 22 -i ${NEPI_SSH_KEY} ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP} \
     "find ${NEPI_CONFIG}/system_cfg -mindepth 1 -path ${NEPI_CONFIG}/system_cfg/etc -prune -o -exec rm -rf {} + 2>/dev/null" 
    rsync -azhe "ssh -i ${NEPI_SSH_KEY} -o StrictHostKeyChecking=no"  ${RSYNC_EXCLUDES} \
      ${SOURCE_FOLDER}/nepi_setup/resources/etc/ ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP}:${NEPI_CONFIG}/system_cfg/etc
  fi

else

  if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
    sudo rsync -arh --chown=1000:1000   ${RSYNC_EXCLUDES} --exclude nepi_system_config.yaml --exclude nepi_system_config.yaml.bak ${SOURCE_FOLDER}/nepi_setup/resources/etc/* ${NEPI_CONFIG}/system_cfg/etc/
  elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then
    rsync -azhe "ssh -i ${NEPI_SSH_KEY} -o StrictHostKeyChecking=no"  ${RSYNC_EXCLUDES} --exclude nepi_system_config.yaml  --exclude nepi_system_config.yaml.bak \
      ${SOURCE_FOLDER}/nepi_setup/resources/etc/ ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP}:${NEPI_CONFIG}/system_cfg/etc
  fi
fi


echo "Updating NEPI Docker Config files from ${SOURCE_FOLDER}/nepi_setup/resources/docker to ${NEPI_CONFIG}/docker_cfg"
  # Deploy Docker Folder
if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
  sudo rsync -arh --chown=1000:1000   ${RSYNC_EXCLUDES} ${SOURCE_FOLDER}/nepi_setup/resources/docker/* ${NEPI_CONFIG}/docker_cfg/
elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then
  rsync -azhe "ssh -i ${NEPI_SSH_KEY} -o StrictHostKeyChecking=no"  ${SOURCE_FOLDER}/nepi_setup/resources/docker/ ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP}:${NEPI_CONFIG}/docker_cfg
fi

echo "Updating NEPI Docker Config files from ${SOURCE_FOLDER}/nepi_setup/resources/docker to ${NEPI_BASE}/docker_cfg"
  # Deploy Docker Folder
if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
  sudo rsync -arh --chown=1000:1000   ${RSYNC_EXCLUDES} ${SOURCE_FOLDER}/nepi_setup/resources/docker/* ${NEPI_BASE}/docker_cfg/
elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then
  rsync -azhe "ssh -i ${NEPI_SSH_KEY} -o StrictHostKeyChecking=no"  ${SOURCE_FOLDER}/nepi_setup/resources/docker/ ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP}:${NEPI_BASE}/docker_cfg
fi

shopt -u dotglob

shopt -s dotglob
if [[ $DCLEAN -eq 1  && -n $NEPI_TARGET_SRC_DIR ]]; then
    echo "Clearing NEPI Engine Source in ${NEPI_TARGET_SRC_DIR}"
    if [ "$NEPI_REMOTE_SETUP" -eq 0 ]; then
      sudo rm -r ${NEPI_TARGET_SRC_DIR}/* 2>/dev/null
    elif [ "$NEPI_REMOTE_SETUP" == 1 ]; then
      ssh -o StrictHostKeyChecking=no -p 22 -i ${NEPI_SSH_KEY} ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP} \
      "sudo -S rm -r ${NEPI_TARGET_SRC_DIR}/*"
    fi
fi


echo ""
echo "--------------------------------------------"
echo "DEPLOYING BUILD UPDATES"
echo ""


echo "Deploying NEPI Engine Source from ${SOURCE_FOLDER} to ${NEPI_TARGET_SRC_DIR}"
if [ "$NEPI_REMOTE_SETUP" -eq 0 ]; then
  sudo rsync -arh --chown=1000:1000 ${RSYNC_EXCLUDES} ../${NEPI_REPO_NAME}/* ${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}/
  echo ${fw_version} > ${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}/src/nepi_engine/nepi_env/etc/fw_version.txt
  sudo chown 1000:1000 ${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}
  sudo chmod 775 ${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}
elif [ "$NEPI_REMOTE_SETUP" == 1 ]; then
  rsync -azhe  "ssh -i ${NEPI_SSH_KEY} -o StrictHostKeyChecking=no" --chown=1000:1000 --exclude '*/nepi_3rd_party' ${RSYNC_EXCLUDES} ../${NEPI_REPO_NAME}/ ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP}:${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}
  ssh -o StrictHostKeyChecking=no -p 22 -i ${NEPI_SSH_KEY} ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP} \
    "echo ${fw_version} > ${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}/src/nepi_engine/nepi_env/etc/fw_version.txt" 
  #ssh -o StrictHostKeyChecking=no -p 22 -i $NEPI_SSH_KEY_PATH ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP} "sudo -S chown 1000:1000 ${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME} && chmod 775 ${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}"
fi


if [[ "$DEPLOY_3RD_PARTY" -eq 1 ]]; then
  echo "Deploying nepi 3rd party repos"

  RSYNC_EXCLUDES=" --exclude .git --exclude .gitmodules --exclude .catkin_tools/profiles/*/packages --exclude devel_* --exclude logs_* --exclude install_* "
  echo "Excluding ${RSYNC_EXCLUDES}"
    # Deploy Third Party Folders
  if [ "${NEPI_REMOTE_SETUP}" == "0" ]; then
    sudo rsync -arh --chown=1000:1000 ${RSYNC_EXCLUDES} ${SOURCE_FOLDER}/src/nepi_3rd_party ${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}/src/
  elif [ "${NEPI_REMOTE_SETUP}" == "1" ]; then
    rsync -azhe "ssh -i ${NEPI_SSH_KEY} -o StrictHostKeyChecking=no" --chown=1000:1000 ${RSYNC_EXCLUDES} ${SOURCE_FOLDER}/src/nepi_3rd_party ${NEPI_DEPLOY_USERNAME}@${NEPI_TARGET_IP}:${NEPI_TARGET_SRC_DIR}/${NEPI_REPO_NAME}/src/
  fi

else
  echo "Skipping nepi 3rd party repos"
fi


#####################################
######       NEPI Live Updates       #####

# script_file=deploy_nepi_live.sh
# script_path=${SOURCE_FOLDER}/${script_file}
# if ! source_script $script_path; then
#     script_error=$?
#     echo "Script ${script_path} failed with error ${script_error}"
# fi

