#!/bin/bash
set -e -u -o pipefail

cd "$(realpath "$(dirname "$0")")"

TERMUX_GENERATOR_HOME="$(pwd)"
TERMUX_APP__PACKAGE_NAME="com.termux"
TERMUX_APP__USER_PATH="/data/data"
TERMUX_APP_TYPE="f-droid"
DO_NOT_CLEAN=""
TERMUX_GENERATOR_PLUGIN=""
ADDITIONAL_PACKAGES=""
BOOTSTRAP_ARCHITECTURES="aarch64"
PACKAGES_TO_BUILD=""
ENABLE_SSH_SERVER=""
DEFAULT_PASSWORD="changeme"

source "$TERMUX_GENERATOR_HOME/scripts/termux_generator_utils.sh"
source "$TERMUX_GENERATOR_HOME/scripts/termux_generator_steps.sh"
source "$TERMUX_GENERATOR_HOME/scripts/termux_generator_all.sh"

show_usage() {
    echo
    echo "Usage: build-packages.sh [options]"
    echo
    echo "Build Termux packages with termux-generator patches/name changes applied."
    echo
    echo "Options:"
    echo " -h, --help                  Show this help."
    echo " -n, --name APP_NAME         Specify TERMUX_APP__PACKAGE_NAME name."
    echo " -u, --user-path USER_PATH   Specify TERMUX_APP__USER_PATH path."
    echo " -t, --type APP_TYPE         Specify project type [f-droid, play-store]. Defaults to f-droid."
    echo " --architectures ARCH_LIST   Comma-separated architectures. Defaults to aarch64."
    echo " -p, --plugin PLUGIN         Specify plugin to apply."
    echo " --packages PKG_LIST         Comma-separated package names to build (required)."
    echo " -d, --dirty                 Build without cleaning/downloading/patching again."
    echo
}

while (($# > 0)); do
    case "$1" in
        -d|--dirty) DO_NOT_CLEAN=1 ;;
        -h|--help) show_usage; exit 0 ;;
        -n|--name)
            [ $# -gt 1 ] && [ -n "$2" ] && [[ $2 != -* ]] || { echo "[!] Option '--name' requires an argument."; show_usage; exit 1; }
            TERMUX_APP__PACKAGE_NAME="$2"; shift 1 ;;
        -u|--user-path)
            [ $# -gt 1 ] && [ -n "$2" ] && [[ $2 != -* ]] || { echo "[!] Option '--user-path' requires an argument."; show_usage; exit 1; }
            TERMUX_APP__USER_PATH="$2"; shift 1 ;;
        -t|--type)
            [ $# -gt 1 ] && [ -n "$2" ] && [[ $2 != -* ]] || { echo "[!] Option '--type' requires an argument."; show_usage; exit 1; }
            case "$2" in f-droid|play-store) TERMUX_APP_TYPE="$2" ;; *) echo "[!] Unsupported app type '$2'."; show_usage; exit 1 ;; esac
            shift 1 ;;
        --architectures)
            [ $# -gt 1 ] && [ -n "$2" ] && [[ $2 != -* ]] || { echo "[!] Option '--architectures' requires an argument."; show_usage; exit 1; }
            BOOTSTRAP_ARCHITECTURES="$2"; shift 1 ;;
        -p|--plugin)
            [ $# -gt 1 ] && [ -n "$2" ] && [[ $2 != -* ]] || { echo "[!] Option '--plugin' requires an argument."; show_usage; exit 1; }
            TERMUX_GENERATOR_PLUGIN="$2"; shift 1 ;;
        --packages)
            [ $# -gt 1 ] && [ -n "$2" ] && [[ $2 != -* ]] || { echo "[!] Option '--packages' requires an argument."; show_usage; exit 1; }
            PACKAGES_TO_BUILD="$2"; shift 1 ;;
        *) echo "[!] Unknown option '$1'"; show_usage; exit 1 ;;
    esac
    shift 1
done

if [ -z "$PACKAGES_TO_BUILD" ]; then
    echo "[!] --packages is required."
    show_usage
    exit 1
fi

TERMUX_GENERATOR_CONTAINER_NAME="$TERMUX_APP__PACKAGE_NAME-$TERMUX_APP_TYPE-package-builder"

if [ -z "${DO_NOT_CLEAN}" ]; then
    check_names
    clean_docker
    clean_artifacts
    download_packages_only
    if [ -n "$TERMUX_GENERATOR_PLUGIN" ]; then
        install_plugin
    fi
    patch_bootstraps
fi

build_selected_packages "$BOOTSTRAP_ARCHITECTURES" "$PACKAGES_TO_BUILD"
move_built_packages
exit 0
