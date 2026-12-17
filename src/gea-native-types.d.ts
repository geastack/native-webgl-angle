declare const __gea_native_webgl_angle_f32_brand: unique symbol

type f32 = number & { readonly [__gea_native_webgl_angle_f32_brand]?: never }
/**
 * `gea_three_gamepad_state`, which no platform implements: a program that
 * calls this defines it itself. See `nativeGamepadState`.
 * @deprecated Use an app compiler plugin.
 */
declare function threeGamepadState(channel: number): number
