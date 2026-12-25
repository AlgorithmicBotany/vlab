clang++ -std=gnu++11 -stdlib=libc++ -x c++ @clopt -I "$LPFGRESOURCES/include" -E -DLINUX "$1" > "$2"
