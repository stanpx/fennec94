#!/bin/sh
# Fennec 94 language fallback policy (BDS)
# Redirect any he* locale in LANG/LC_ALL/LANGUAGE to en_US.UTF-8

case "${LANG:-}" in
    he|he_*|he.*)
        export LANG="en_US.UTF-8"
        ;;
esac

case "${LC_ALL:-}" in
    he|he_*|he.*)
        export LC_ALL="en_US.UTF-8"
        ;;
esac

case "${LANGUAGE:-}" in
    he|he_*|he:*)
        export LANGUAGE="en_US:en"
        ;;
esac
