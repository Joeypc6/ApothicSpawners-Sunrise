# `c` runs sunrise-ctl on the game the user started with Agent Control (Z:\AE2Converter-build\ctl.sh).
# SUNRISE_CTL picks another build's sunrise-ctl.exe (the shared ba1f24e game's own, say).
export MSYS_NO_PATHCONV=1
if [ -n "$SUNRISE_CTL" ]; then
  export SUNRISE_CONTROL=${SUNRISE_CONTROL:-'Z:\Sunrise\launcher\game-control.json'}
  c() { "$SUNRISE_CTL" "$@"; }
else
  c() { /z/AE2Converter-build/ctl.sh "$@"; }
fi
# The test profile's game folder (play-apothic.ps1): GU for the shell, G for the game (screenshots).
GU=${GU:-/z/Sunrise/game/instances/apothicdev}
G=${G:-$(cygpath -w "$GU")}
