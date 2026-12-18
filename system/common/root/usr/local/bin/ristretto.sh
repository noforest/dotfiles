#!/bin/bash

if [ -z "$1" ]; then
    echo "Usage: ristretto.sh <filename>"
    exit 1
fi

(nohup ristretto "$1" >/dev/null 2>&1 &)
# dwm shows tag 3, where its rules put the viewer. Elsewhere there is no dwmc.
if command -v dwmc >/dev/null; then dwmc viewex 3; fi
