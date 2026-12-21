# lumen-wallpaper

lumen-wallpaper: sets the wallpaper.

Part of [Lumen](https://github.com/lumen-session/lumen-session). Split out of `madkoding/lumen-wm`, with its history.

## Build

```sh
meson setup build --prefix=$PREFIX && meson install -C build
```

## Test

At run time and in its tests it uses: nothing else of Lumen. From a checkout of
[lumen-session](https://github.com/lumen-session/lumen-session), with this repository in `components/lumen-wallpaper`:

```sh
./fetch.sh && ./build.sh $PREFIX lumen-wallpaper && ./test.sh $PREFIX lumen-wallpaper
```
