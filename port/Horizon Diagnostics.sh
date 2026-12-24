#!/bin/sh
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd) || exit 1
sleep 0.6 # For TSP only, do not move/modify this line.
exec /bin/sh "$here/../../Data/ports/horizon-trimui/run.sh" probe
