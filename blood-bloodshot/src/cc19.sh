#!/bin/sh
exec clang-19 -Wno-incompatible-function-pointer-types "$@"
