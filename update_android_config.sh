#!/bin/bash
# update_android_config.sh
# Generates a static, hermetic configuration for AOSP host builds.

echo "1. Generating configure script..."
if [ -f "./bootstrap" ]; then
    ./bootstrap
else
    autoreconf -fi
fi

echo "2. Running configure..."
./configure \
    --enable-static \
    --disable-shared \
    --disable-libreadline \
    --disable-libacl \
    --disable-xattr \
    CPPFLAGS="-I$PWD/../libburn -I$PWD/../libisofs" \
    LDFLAGS="-L$PWD/../libburn -L$PWD/../libisofs" \
    LIBBURN_CFLAGS="-I$PWD/../libburn" \
    LIBBURN_LIBS="-L$PWD/../libburn" \
    LIBISOFS_CFLAGS="-I$PWD/../libisofs" \
    LIBISOFS_LIBS="-L$PWD/../libisofs"

echo "3. Extracting DEFS from Makefile to generate android_host_config.h..."
# Grab the raw DEFS line from Makefile, ignoring the variable assignment part
RAW_DEFS=$(grep -m 1 "^DEFS =" Makefile | sed 's/^DEFS = //')

if [ -z "$RAW_DEFS" ]; then
    echo "Error: Could not find DEFS in Makefile."
    exit 1
fi

# Initialize the config file
echo "/* Auto-generated from Makefile DEFS for AOSP */" > android_host_config.h

# Parse the -D flags, convert them to C macros, and strip escaping backslashes
echo "$RAW_DEFS" | sed -e 's/ -D/\n/g' -e 's/^-D//' -e 's/\\"/"/g' | while read -r line; do
    # Skip empty lines
    if [ -z "$line" ]; then continue; fi
    
    if [[ "$line" == *"="* ]]; then
        # Split key and value
        key="${line%%=*}"
        val="${line#*=}"
        echo "#define $key $val" >> android_host_config.h
    else
        echo "#define $line 1" >> android_host_config.h
    fi
done

echo "Success! android_host_config.h has been generated."

