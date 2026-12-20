#!/bin/zsh
# Build NFBlinky and deploy it to the ESP32.
# Usage: ./run.sh [serial-port]   (default: /dev/cu.usbserial-0001)
set -e
cd "$(dirname "$0")"

PORT="${1:-/dev/cu.usbserial-0001}"
CONFIG=Debug
TARGET=ESP32_REV3          # firmware flashed on the board
DEPLOY_ADDRESS=0x1E0000    # "deploy" partition, from the board's boot log
BAUD=115200                # slow but reliable; this board's USB link corrupts data at 460800+
export PATH="$PATH:$HOME/.dotnet/tools"

# nanoFramework MSBuild project system, shipped with the VS Code extension
NF_EXT=$(ls -d "$HOME"/.vscode/extensions/nanoframework.vscode-nanoframework-* 2>/dev/null | sort -V | tail -1)
if [[ -z "$NF_EXT" ]]; then
  echo "nanoFramework VS Code extension not found." >&2
  exit 1
fi

# C# Dev Kit injects its own MSBuild targets into VS Code terminals; they need
# .NET 10 and break Mono's msbuild, so drop them for this build.
unset CustomAfterMicrosoftCommonTargets CustomAfterMicrosoftCommonCrossTargetingTargets \
      EnableProjectDataOnBuild EnableProjectDataInProjectFolder CSDEVKIT_PROJECTDATA_TASKS_ASSEMBLY

echo "==> Building ($CONFIG)"
# Always Rebuild: an incremental no-op build deletes NFBlinky.bin without regenerating it.
msbuild NFBlinky.nfproj -nologo -v:minimal -t:Rebuild \
  -p:Configuration=$CONFIG \
  -p:NanoFrameworkProjectSystemPath="$NF_EXT/dist/utils/nanoFramework/v1.0/"

IMAGE="$PWD/bin/$CONFIG/NFBlinky.bin"
[[ -f "$IMAGE" ]] || { echo "Build did not produce $IMAGE" >&2; exit 1; }

# Write the image straight into the deploy partition over the ESP32 bootloader
# (esptool) at a low baud rate, instead of nanoFramework's 921600-baud wire protocol.
echo "==> Deploying to $PORT"
nanoff --target $TARGET --serialport "$PORT" --baud $BAUD \
  --deploy --image "$IMAGE" --address $DEPLOY_ADDRESS --reset
