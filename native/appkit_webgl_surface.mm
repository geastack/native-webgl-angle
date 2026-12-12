// SPDX-License-Identifier: Apache-2.0
// The WebGL surface of a macOS build: the native WebGL host attaches to the
// window's root view before the program's top level runs, the AppKit
// counterpart of uikit_webgl_surface.mm. With it a program needs no macOS-only
// code to get its context, so the program that runs on tvOS runs on macOS as is.
// (A program may still attach to a view of its own with attachNativeWebGL;
// the host attaches once.)
#include "gea_appkit_host.h"

#import <AppKit/AppKit.h>
#include <cmath>
#if __has_include("ui/tree_internal.h")
#include "ui/tree_internal.h"
#include "events.h"
#define GEA_WEBGL_SURFACE_TREE 1
#endif

extern "C" bool gea_three_webgl_attach_appkit(void *view, double width, double height, double devicePixelRatio);
extern "C" void gea_three_webgl_set_hover_handler(void (*handler)(void *hostView, double x, double y));

namespace {

// A mouse that only moves (no button held) over the surface: a pointermove
// with no buttons to the app's element under it, as the framework's 2D canvas
// view gives its canvas. x, y: points in the surface's view, top-left origin
// (the surface fills the root view, so they are the tree's own).
void hoverMove(void *hostView, double px, double py)
{
#ifdef GEA_WEBGL_SURFACE_TREE
	(void)hostView;
	auto &tree = gea::embedded::ui::Tree::instance();
	const int x = static_cast<int>(std::lround(px));
	const int y = static_cast<int>(std::lround(py));
	const int node = tree.hitTestNode(x, y);
	if (node < 0) return;
	gea::framework::events::PointerEvent pe{};
	pe.type = gea::framework::events::PointerEventType::TouchMove;
	pe.button = -1;
	pe.buttons = 0;
	pe.targetId = node;
	pe.pointerId = 1;
	pe.primary = true;
	pe.x = pe.clientX = pe.pageX = pe.screenX = x;
	pe.y = pe.clientY = pe.pageY = pe.screenY = y;
	tree.dispatchEvent(pe);
#else
	(void)hostView;
	(void)px;
	(void)py;
#endif
}

int attach(void *rootView, double width, double height, double scale)
{
	gea_three_webgl_set_hover_handler(hoverMove);
	return gea_three_webgl_attach_appkit(rootView, width, height, scale > 0 ? scale : 1.0) ? 1 : 0;
}

const gea_appkit_host_extension kSurface = {GEA_APPKIT_HOST_EXTENSION_VERSION, "native-webgl-angle", attach, nullptr};
const bool kRegistered = (gea_appkit_register_host_extension(&kSurface), true);

}  // namespace
