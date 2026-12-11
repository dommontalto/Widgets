//
//  BrightTapRipple.metal
//  Bright
//
//  Created by Dom Montalto on 10/12/2026.
//

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 brightTapRipple(
    float2 position,
    SwiftUI::Layer layer,
    float2 origin,
    float time,
    float amplitude,
    float frequency,
    float decay,
    float speed
) {
    float2 offset = position - origin;
    float distance = length(offset);
    float local = max(0.0, time - distance / speed);
    float ripple = amplitude * sin(frequency * local) * exp(-decay * local);
    float2 direction = distance > 0.001 ? offset / distance : float2(0.0);
    half4 color = layer.sample(position + ripple * direction);
    color.rgb += half(0.3 * (ripple / amplitude)) * color.a;
    return color;
}
