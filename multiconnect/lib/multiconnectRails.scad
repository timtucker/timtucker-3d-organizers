// =========================================================================
// Multiconnect Parametric Rail Generator
// =========================================================================

include <BOSL2/std.scad>

// --- 2D Rail Profile (XY Plane) ---
// Cross-section matches standard Multiconnect slot geometry.
// Flat inside face anchors at Y = 0; profile extends into +Y.
module multiconnect_rail_profile_2d(slot_tolerance = 0.15) {
    full_profile = [
        [0, 5],
        [10.15, 5],
        [10.15, 3.7879],
        [7.65, 1.288],
        [7.65, -slot_tolerance],
        [-7.65, -slot_tolerance],
        [-7.65, 1.288],
        [-10.15, 3.7879],
        [-10.15, 5]
    ];

    intersection() {
        translate([-15, 0]) square([30, 10]);
        offset(delta = -slot_tolerance) {
            polygon(points = full_profile);
        }
    }
}

// --- Module: Single Multiconnect Rail ---
// Parameters:
// - height: Total overall height of the rail (including top cap if enabled)
// - slot_tolerance: Clearance gap between rail and slot perimeter (default: 0.15mm)
// - top_cap: Generates rounded top arch to seat into slot end-stop (default: true)
module multiconnect_rail(
    height = 28, 
    slot_tolerance = 0.15, 
    top_cap = true, 
    $fn = 32
) {
    // 2D half-profile for rotation (X >= 0, Y shifted across 0..5mm profile depth)
    half_profile = [
        [0, 2.5], 
        [10.15, 2.5], 
        [10.15, 1.2879], 
        [7.65, -1.212], 
        [7.65, -2.5 - slot_tolerance], 
        [0, -2.5 - slot_tolerance]
    ];
    
    // Max radius of the arch profile after tolerance offset
    max_radius = max(0.1, 10.15 - slot_tolerance);
    
    // Determine cap and body heights so total height equals requested height
    cap_h = (top_cap && height > max_radius) ? max_radius : 0;
    body_h = height - cap_h;

    union() {
        // Main extruded rail body along Z-axis
        linear_extrude(height = body_h) {
            multiconnect_rail_profile_2d(slot_tolerance = slot_tolerance);
        }

        // Top arch cap generated cleanly above body_h
        if (cap_h > 0) {
            translate([0, 2.5, body_h]) {
                rotate(a = [-90, 0, 0]) {
                    rotate_extrude($fn = $fn) {
                        offset(delta = -slot_tolerance) {
                            polygon(points = half_profile);
                        }
                    }
                }
            }
        }
    }
}

// --- Utility Module: Multiple Multiconnect Rails ---
// Parameters:
// - num_rails: Number of rails (default: 1)
// - rail_spacing: Center-to-center distance between rails (default: 28mm)
// - height: Total height of each rail
// - slot_tolerance: Gap tolerance (default: 0.15mm)
// - center: Centers array along X axis around origin (default: false)
// - top_cap: Generates top arch caps (default: true)
// - chamfer_size: Depth/width of bottom 45-degree chamfer aligned to outside face (0 = disabled)
module multiconnect_rails(
    num_rails = 1, 
    rail_spacing = 28, 
    height = 28, 
    slot_tolerance = 0.15, 
    center = false,
    top_cap = true,
    chamfer_size = 1.0,
    $fn = 32
) {
    count = max(1, num_rails);
    x_start = center ? -((count - 1) * rail_spacing) / 2 : 0;
    
    // Total span width covering all rails plus outer margin
    total_span_x = ((count - 1) * rail_spacing) + 30.0;
    // Outer extent of rail geometry along +Y (standard slot max depth = 5mm)
    outer_y_extent = 5.0 - slot_tolerance;

    // Chamfer should not exceed the rail profile dimensions
    adjusted_chamfer_size = min(chamfer_size, outer_y_extent);

    difference() {
        // Render array of individual rails
        translate([x_start, 0, 0]) {
            for (i = [0 : count - 1]) {
                translate([i * rail_spacing, 0, 0]) {
                    multiconnect_rail(
                        height = height,
                        slot_tolerance = slot_tolerance,
                        top_cap = top_cap,
                        $fn = $fn
                    );
                }
            }
        }

        // Single 45-degree triangular cutter extending UPWARDS into positive Z (0 to +chamfer_size)
        if (adjusted_chamfer_size > 0) {
            translate([0, outer_y_extent, -0.05])
            zflip() {
                rotate([0, 90, 0])
                linear_extrude(height = total_span_x, center = true) {
                    polygon(points = [
                        [-0.1, 0.1],                       // Corner outside rail & below Z=0 base
                        [adjusted_chamfer_size + 0.1, 0.1],          // Extends UP along Z-axis into rail body
                        [-0.1, -adjusted_chamfer_size - 0.1]         // Cuts inwards along -Y direction 
                    ]);
                }
            }
        }
    }
}

// =========================================================================
// Example Usage
// =========================================================================

// Series of rails spaced at standard 28mm pitch with a 1.0mm bottom outer chamfer:
multiconnect_rails(
    num_rails = 3,
    rail_spacing = 28,
    height = 56,
    slot_tolerance = 0.15,
    center = true,
    top_cap = true,
    chamfer_size = 10.0
);