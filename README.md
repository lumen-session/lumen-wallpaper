# lumen-wallpaper

lumen-wallpaper: sets the wallpaper, on X11 (nitrogen) and on Wayland (swaybg), and shows it again when a session starts
(`lumen-wallpaper --restore`).

Part of [Lumen](https://github.com/lumen-session/lumen-session). Split out of `madkoding/lumen-wm`, with its history.

## Build

```sh
meson setup build --prefix=$PREFIX && meson install -C build
```

## Test

At run time and in its tests it uses: `lumen-common`. From a checkout of
[lumen-session](https://github.com/lumen-session/lumen-session), with this repository in `components/lumen-wallpaper`:

```sh
./fetch.sh && ./build.sh $PREFIX lumen-wallpaper && ./test.sh $PREFIX lumen-wallpaper
```
