# Native WebGL ANGLE

`@geastack/native-webgl-angle` owns the native WebGL compatibility layer used by
the Three.js macOS path.

## Installation

Install `@geastack/native-webgl-angle` and its Three.js peer. Its peer
dependencies are `@geastack/compiler` `^1.0.98` and `three` `^0.185.0`; it
depends on `@geastack/apple` from npm and does not require a sibling Apple
checkout.

```sh
npm install @geastack/native-webgl-angle three
```

The exports intentionally contain TypeScript sources for geatsc compilation,
not precompiled browser JavaScript. Load the compiler plugin from
`@geastack/native-webgl-angle/geatsc-plugin`. Native source files ship under
`native/` and can be located with, for example,
`require.resolve('@geastack/native-webgl-angle/native/angle_webgl_host.mm')`.
The platform build supplies the generated host headers and the platform SDK.
ANGLE comes from `gea-native.json`: on macOS, iOS and tvOS the target builds
WebKit's ANGLE with `tools/angle-apple/build.sh` the first time an app needs it
and caches it (macOS bundles it as `libGeaANGLE.dylib` in the app's
`Contents/Frameworks`; iOS and tvOS link a static `libGeaANGLE.a`, see
[tvOS and iOS](#tvos-and-ios)). The package ships no prebuilt ANGLE binaries;
on Windows the app supplies a `gles` provider (below).

The experimental BatchedMesh plugin is excluded from the npm archive.
Packaging validation loads the plugin and all of its eager imports directly
from the npm archive in memory, without falling back to the source checkout.
Run it with `npm run test:package -- <archive.tgz>`.

```text
upstream three
  -> WebGLRenderingContext / WebGL2RenderingContext facade
  -> geatsc host shims
  -> native ANGLE host
  -> Metal
```

This package is infrastructure. Examples should consume it; they should not
define their own ANGLE/WebGL bridge.

## Contents

```text
src/nativeWebGL.ts            TS WebGL facade used by Three.WebGLRenderer
src/nativeWebGLHost.ts        typed declarations for the native WebGL host functions
src/nativeAudioHost.ts        Web Audio facade over the native audio host
src/nativeResources.ts        resource/file loading through the native host
src/nativeWebGLAnimation.ts   animation-loop helpers
src/nativeThreeUtils.ts       Three.js helpers for the native path
src/nativeWebXRManager.ts     WebXR manager stand-in
src/troika-three-text.ts      troika-three-text replacement over baked atlases
src/text/                     text atlases and native text types
src/inflate.ts                inflate for compressed assets
src/gea-native-types.d.ts     native type declarations
geatsc-plugin.mjs             host shim metadata for geatsc
geatsc-plugin-uploads.mjs, geatsc-plugin-uniforms.mjs, geatsc-plugin-instancing.mjs,
geatsc-plugin-readback.mjs    plugin parts loaded by geatsc-plugin.mjs
geatsc-plugin-batched-probe.mjs, test/batched-render-scene.ts,
test/auto-instanced-render-scene.ts
                              BatchedMesh / instancing validation fixtures
native/angle_webgl_host.mm    Objective-C++ ANGLE host implementation
native/audio_host.mm, native/audio_uwp.h, native/resource_host.mm
                              native audio and resource hosts
native/appkit_webgl_surface.mm, native/uikit_webgl_surface.mm,
native/win32_webgl_surface.cpp
                              per-platform surfaces
native/webgl_readback.h       framebuffer readback helper
gea-native.json               what each native target builds into an app
tools/angle-apple/            ANGLE build for macOS, iOS and tvOS
```

## Native sources in apps

Apple apps name the host in `gea.nativeSources`, either app-relative or by
package path (`@geastack/native-webgl-angle/native/angle_webgl_host.mm`).

The Windows desktop target needs nothing in the app: `gea-native.json`
declares the host (`native/angle_webgl_host.mm` and `native/audio_host.mm`,
compiled as C++) and `native/win32_webgl_surface.cpp`, a host extension that
gives the program a child window filling the main window's content area,
attaches the WebGL context to it before the program's top level runs, makes
the context current around initialization and each frame, hands frame pacing
to the presentation, and reports keys (as macOS virtual key codes, with a
release held until a frame has seen the key down) and the pointer (in CSS
pixels).

The package requires a `gles` provider: an EGL and OpenGL ES 3
implementation. The app configures it, for example

```json
"gea": { "targets": { "windows": { "providers": {
  "gles": { "directory": "build/renderer", "files": { "egl": "GL.dll", "gles": "GL.dll" }, "runtimeFiles": ["d3d12/D3D12Core.dll"] }
} } } }
```

or `"gles": "path/to/angle"` for a directory holding ANGLE's `libEGL.dll` and
`libGLESv2.dll`. The build stages those files beside the executable and
compiles their names in (`GEA_WEBGL_EGL_LIBRARY`, `GEA_WEBGL_GLES_LIBRARY`);
the host loads them from the executable's directory. `GEA_ANGLE_EGL_DYLIB` and
`GEA_ANGLE_GLES_DYLIB` still override the paths at run time. Without a
provider the build stops and says so. Audio files resolve from
`GEA_THREE_AUDIO_DIR`, else `Resources\Sounds` beside the executable, unless
the app names a directory with `gea_three_audio_set_directory_uwp`.

The bridge implementation itself lives here.

### tvOS and iOS

Nothing to configure: install the package, use it, and run
`gea build --target tvos` (or `ios`). tvOS builds need `@geastack/cli` 0.1.110
or later. This package's `gea-native.json` gives
the iOS and tvOS targets its host, its UIKit surface (`uikit_webgl_surface.mm`,
a `CAMetalLayer` view filling the window, attached before the program's top
level runs) and a static ANGLE, which those platforms need because they cannot
load a dynamic one.

The target builds that ANGLE on your Mac the first time an app needs it, from
WebKit's copy of ANGLE (Metal backend) at a pinned commit
(`tools/angle-apple/build.sh`), and caches it in `~/.geastack/cache`: about
150 MB of WebKit sources and 10-15 minutes, once per platform (device or
simulator); every later build and every other app reuses it. It needs Xcode,
but not its optional Metal toolchain: ANGLE's internal shaders compile from
source when the app starts. The archive targets tvOS and iOS 17.

Input is the app's own. The app reads it in native code that it calls
through a compiler plugin of its own, for example one listed in
`gea.compilerPlugins`. On iOS and tvOS see "App native code" in
`@geastack/apple`'s `targets/ios/README.md`
([on GitHub](https://github.com/geastack/apple/blob/main/packages/geastack-apple/targets/ios/README.md#app-native-code)).
Other targets load `gea.compilerPlugins` too: see `compilerPlugins` in the
[CLI specification](https://github.com/geastack/cli/blob/main/docs/SPEC.md).

On tvOS, `@geastack/apple`'s `gea_tv_remote.h` reads the Siri Remote, and a
game controller as if it were one: its D-pad, A (Select), X (Play/Pause) and
Menu (Back). Back is reported only while the app takes it
(`gea_tv_remote_take_back`). The axes come from one device only, the first
one GameController lists that has axes: a controller's left stick or the
remote's touch surface. The simulator reports no axes, because its remote is
not a GameController device. A controller's other buttons, triggers and right
stick are not reported; an app that needs them reads the controller with
GameController in its own native code. The app's plugin declares the
functions of `gea_tv_remote.h`, like the rest of its native code.

`gea_three_gamepad_state`, behind `nativeGamepadState` and
`threeGamepadState`, has no implementation on any platform, and this package
will not add one. A program that calls either must define it, with C linkage:

```cpp
extern "C" double gea_three_gamepad_state(double channel) { /* ... */ }
```

New code should use an app plugin instead.

ANGLE is BSD-licensed: the build copies its notices into the app bundle as
`ANGLE-NOTICES.txt`; show them in the app's credits or about screen.

## Direction

Each WebGL call in the TS facade goes through its own typed host function
declared in `src/nativeWebGLHost.ts`. The goal is typed WebGL handles
throughout, with no `gea_cpp_value`/`gea_cpp_key` in the bridge hot path.

### Synchronous numeric uploads

GL upload functions opt into `hostShims.hostNativeArrayFunctions`. The compiler
preserves their native array carriers; the plugin owns the physical element
format and buffer/texture dispatch in `geatsc-plugin-uploads.mjs`.

`HostNumericArgument<E>` converts ordinary arrays directly to the requested
float/integer format, using inline storage through 16 elements and one heap
allocation beyond that. Matching typed arrays retain and borrow their backing
storage, preserving view offsets. Shared views use synchronized reads into an
owned copy. Uniform arrays and buffer subranges are passed without a
JavaScript number-array temporary. Sparse arrays fail closed.

These hosts must consume the input synchronously without reentering JavaScript
or retaining pointers. Reentrant hosts must use the compiler's separate owned
snapshot protocol. Rebuild generated declarations and native objects together
when changing this ABI; unmarked hosts retain their original vector ABI.

Profiling builds (`GEA_PROFILE_ALLOCATIONS` or `GEA_PROFILE_NATIVE_FRAMES`)
aggregate native GL call scopes and scene-transform markers. The frame-only
option requires defining the macro only for `angle_webgl_host.mm` and avoids
allocation instrumentation. Elapsed times include instrumentation overhead and
driver waits, so use them to attribute time, not as CPU timings.

`GEA_WEBGL_TRAP`, `GEA_WEBGL_BLEND_DEBUG`, and `GEA_WEBGL_SHADOW_COLOR_AUDIT`
are launch settings, cached on first use to avoid environment lookups in draw
and uniform paths. Set them before the first host call and restart the process
to change them. Any present value, including an empty string, enables them.

### Validation

`npm run test:host-effects` checks the direct GL/input and audio declarations
against the compiler's host-mutation census. Their
`@gea-host-inert` contracts permit native state changes while excluding script
reference retention, script object mutation and script callbacks. The native
implementations in `angle_webgl_host.mm` and `audio_host.mm` were audited for
those effects; audio channel uploads copy samples synchronously into native
storage. Removing a scalar or typed-array contract must restore conservative
prototype taint in the test.

View attachment, size synchronization and presentation remain outside that
contract pending a separate lifecycle/reentry audit. These contracts remove
false opaque-call edges; they do not make an application as a whole free of
boxing.

`npm test` includes the native void-call regression. Three.js comes from this
package's own `three` devDependency, so `npm install` here is enough; the
compiler comes from a checkout of
[geastack/compiler](https://github.com/geastack/compiler) with `dist/` built.
`clang++` (or `CXX`) supplies ASan/UBSan. `GEATSC_COMPILER_ROOT` and
`GEASTACK_ROOT` point at that checkout when it is not beside this repo.

The test extracts Three.js's `bindVertexArrayObject` function before and
after the plugin transform, then compiles each against the native WebGL facade and host bridge. It checks certified direct calls, physical void
results, absence of executable boxing, nullable handle forwarding, and the
observable `undefined` return. Only the external GL functions are mocked for
execution. Source fixtures stay in memory; the test executable uses the
compiler's existing ignored build output.

### Streaming diagnostics and uniform names

Windows builds can select `GEA_WEBGL_BUFFER_STREAMING=0..9` to compare original
subdata, orphaning, replacement, dynamic usage, and a three-buffer staging ring.
Modes 1–4 qualify complete ARRAY_BUFFER updates. Modes 5/6 extend dynamic
replacement/staging rotation to complete ELEMENT_ARRAY_BUFFER updates; mode 7
streams indices alone; mode 8 combines vertex staging with dynamic indices.
Mode 9 uses uniform-buffer staging for eligible small full vertex updates.
Although its measured upload wait is shorter, total CPU cost increased;
it remains a diagnostic option and mode 8 remains the default.
Partial writes always preserve existing storage.
Windows defaults to the hybrid policy (8); mode 0 keeps the original path and
bypasses streaming bookkeeping in normal builds. Other platforms retain the
original path. Per-upload timing rows compile only with allocation or native
frame profiling.

Common renderer uniforms use fixed-name typed setters that still read the map
on every call. Replacing/deleting entries remains observable. Shadow-map
setters also forward the texture allocator so sampler ordering is preserved.
General uploads classify built-in long names once when the program's uniform
nodes are created, then read the current material value cell through a named
lookup. Custom names retain dynamic dictionary lookup. No material value cell
is cached; replacement, deletion and `needsUpdate` remain observable.

`GEA_WEBGL_UNIFORM_BINDINGS=baseline` disables the new name classification and
shadow setters for comparison with the previous implementation.
`GEA_WEBGL_UNIFORM_NAMES=baseline` disables fixed-name renderer setters.
`npm run test:allocation-contracts` covers streaming, fixed uniforms and live
uniform bindings. `node test/uniform-binding-native.test.mjs` additionally
executes the lookup helpers under ASan/UBSan and requires no emitted
boxing.

The experimental BatchedMesh adaptation remains separate from the standard
plugin. `node test/batched-mesh-contract.test.mjs` checks its generic geometry,
transform, color, resize and clone behavior. Clones receive independent texture
sources and arrays. Native callback, clone and visibility checks pass, and
the full ANGLE comparison matches ordinary mesh pixels exactly. Without
`WEBGL_multi_draw`, its fallback retains separate draw calls. See
[the native validation record](test/BATCHED-MESH-NATIVE.md) for evidence.

The separate `GEA_WEBGL_AUTO_INSTANCE=1` experiment groups adjacent compatible
opaque meshes into instanced draws. It is disabled by default while
end-to-end validation and platform measurements continue. Its eligibility rules,
fallbacks and validation commands are documented in
[the instancing contract](test/INSTANCING.md). Both experiments are generic;
the plugin contains no application-specific batching logic.

## License

Apache-2.0 (see `LICENSE`). You can ship closed-source products
built on it. The only GeaStack code under a different license is
the embedded board support (`targets` and `@geastack/chips`, GPL-3.0-only):
shipping closed-source firmware through those needs a commercial license.
Contact [contact@geastack.com](mailto:contact@geastack.com) for commercial terms, support and hosted builds.
