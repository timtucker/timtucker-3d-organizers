/*
  Alternate connector for openGrid panels

  CC BY-NC-SA 4.0
 */
include <BOSL2/std.scad>
include <../lib/reinforced_screw_hole.scad>

/* [Pipe] */
pipe_size = "3/4"; // ["1/2", "3/4", "1", "1-1/4", "1-1/2", "2", "custom"]
custom_od = 26.67;
// Tilt of pipe toward the top of the flange, degrees
angle = 0; // [0:1:45]
insertion_depth = 50;
through_hole = false;

/* [Fit: added to pipe OD] */
mouth_clearance = 0.4;
seat_clearance = -0.1;

/* [Body] */
wall = 4;
base_thickness = 6;   // raised to 6.5 for Multiconnect
base_chamfer = 1.2;   // back edges; also the bed contact when tilted
base_rounding = 2;    // front edges
rim_rounding = 1.5;   // outer edge of socket mouth
root_fillet = 3;      // where socket meets base
floor_fillet = 1.5;   // inside bottom of socket
lead_in = 1;

/* [Mount] */
mount = "screws"; // [screws:Screws, opengrid:Multiconnect (openGrid), multiboard:Multiconnect (Multiboard)]

/* [Screws] */
screw_count = 3;
screw_spec = "#8-32";
screw_recess = 1.3;   // counterbore above the flat head
screw_slots = 8;      // reinforcing slots around each hole
slot_width = 1;
slot_extent = 2;
head_d = 9;           // space kept clear around each head

/* [Multiconnect] */
extra_grid_x = 0; // [0:1:8]
extra_grid_y = 0; // [0:1:8]
on_ramps = false;
slot_scale = 1.0; // [0.925:0.005:1.075]

/* [Gussets and set screw] */
gussets = true;
gusset_height = 20;
gusset_thickness = 4;
set_screw = true;
set_screw_d = 3.6;

/* [Print] */
orientation = "print"; // ["print", "mounted"]
support_fins = true;
fin_count = 2;  // [1, 2]
fin_inset = 4;       // fin center from the side edge (screw mount)
hex_cell = 5;        // hex hole, across flats; 0 = solid fin
hex_web = 1.2;
foot_rib = 2;        // ring and X width on the round foot
channel_depth = 0.5;
channel_chamfer = 0.4; // recess in the back face that hides sprue stubs
channel_clear = 0.6; // per side of the fin
fin_width = 1.0;
sprue_width = 0.6;
fin_gap = 0.5;

/* [Hidden] */
$fn = $preview ? 32 : 96;
e = 0.01;
tilt_p = 45;

pipe_od = pipe_size == "1/2"   ? 21.34 :
          pipe_size == "3/4"   ? 26.67 :
          pipe_size == "1"     ? 33.40 :
          pipe_size == "1-1/4" ? 42.16 :
          pipe_size == "1-1/2" ? 48.26 :
          pipe_size == "2"     ? 60.33 : custom_od;

mc      = mount != "screws";
pitch   = mount == "multiboard" ? 25 : 28;
th      = mc ? max(base_thickness, 6.5) : base_thickness;
r_seat  = (pipe_od + seat_clearance)/2;
r_mouth = (pipe_od + mouth_clearance)/2;
hub_r   = r_mouth + wall;

// distances along the pipe axis from the center of the back face
s_floor = through_hole ? 0 : (th + r_seat*sin(angle))/cos(angle);
s_seat  = through_hole ? th/cos(angle) : s_floor + floor_fillet;
s_top   = through_hole ? insertion_depth : s_seat + insertion_depth;

// screws: keep heads clear of the leaning socket
need = hub_r + root_fillet + head_d/2 + 1;
lean = s_top*sin(angle);
function screw_a(i) = 90 + (i + 0.5)*360/screw_count;
function min_r(a) = let(d = a - 90)
    (angle == 0 || cos(d) <= 0) ? need :
    (abs(sin(d)) > e && need/abs(sin(d))*cos(d) <= lean) ? need/abs(sin(d)) :
    lean*cos(d) + sqrt(need*need - pow(lean*sin(d), 2));
circle_r = max([for (i = [0:screw_count-1]) min_r(screw_a(i))]);

// base size
edge = max(head_d/2 + 2, 3.6 + 1 + slot_extent + 1) + base_rounding;
screw_w = 2*(max([for (i = [0:screw_count-1]) abs(circle_r*cos(screw_a(i)))]) + edge);
screw_h = 2*(max([for (i = [0:screw_count-1]) abs(circle_r*sin(screw_a(i)))]) + edge);
foot_x = 2*(hub_r + 3);
foot_y = 2*(hub_r/cos(angle) + th*tan(angle) + 3);
cols = ceil(foot_x/pitch) + extra_grid_x;
rows = max(1, ceil(foot_y/pitch)) + extra_grid_y;
W = mc ? cols*pitch : max(screw_w, foot_x);
H = mc ? rows*pitch : max(screw_h, foot_y);

assert(s_top*cos(angle) - hub_r*sin(angle) > th + root_fillet,
       "insertion_depth is too small for this angle");
assert(rim_rounding + lead_in < wall, "rim_rounding + lead_in must be less than wall");
assert(base_chamfer + base_rounding < th, "base edges are too large for base_thickness");

echo(base_width = W, base_height = H, grid = mc ? [cols, rows] : "n/a");

if (orientation == "mounted") render(convexity = 10) flange();
else {
    render(convexity = 10) print_pose() flange();
    if (support_fins)
        for (x = fin_x) translate([x, 0, 0]) render(convexity = 10) fin();
}

// Fin positions. Multiconnect fins must sit on solid material between slots.
ch_w = sprue_width + 2*channel_clear;
margin = (pitch - 20.3*slot_scale)/2;          // beside the outermost slot
edge_fits = margin >= ch_w + 1;                // true for openGrid
side_x = !mc ? W/2 - fin_inset :
         edge_fits ? W/2 - (margin - ch_w/2 - 0.5) :
         cols >= 3 ? W/2 - pitch : 0;           // 0: no room for two
center_x = mc && cols % 2 == 1 ? pitch/2 : 0;
fin_x = fin_count == 2 && side_x > 0 ? [-side_x, side_x] : [center_x];

// Height of the flat that sits on the bed, measured up the back face.
// Multiconnect: trimmed to the slot floor. Screws: the bottom chamfer.
foot_u = mc ? 4.15*slot_scale : base_chamfer;

module print_pose()
    difference() {
        translate([0, 0, -foot_u*sin(tilt_p)])
            rotate([tilt_p, 0, 0]) translate([0, H/2, 0]) children();
        down(500) cube(1000, center = true);
    }

// breakaway fin under the back face
module fin() {
    y0 = foot_u*cos(tilt_p);
    y1 = (H - 1)*cos(tilt_p);
    function line_z(y) = (y - y0)*tan(tilt_p);
    foot_h = 0.8;
    rise = channel_depth/cos(tilt_p);   // channel floor above the back face
    function top_z(y) = line_z(y) + rise - fin_gap;
    ya = y0 + 0.6;
    len_base = y1 - ya;
    d = len_base/2;          // foot diameter
    yc = y1 - d/2;           // foot flush with the fin's back end
    b = d*2/3;               // brace base width and height
    bh = min(b, top_z(yc - fin_width/2));
    pts = [[ya, 0], [y1, 0], [y1, top_z(y1)], [ya, top_z(ya)]];
    translate([-fin_width/2, 0, 0]) {
        rotate([90, 0, 90]) linear_extrude(fin_width)
            if (hex_cell <= 0) polygon(pts);
            else {
                // rim, post for the cross brace, and honeycomb between
                difference() {
                    polygon(pts);
                    offset(delta = -hex_web) polygon(pts);
                }
                intersection() {
                    polygon(pts);
                    translate([yc - 1, 0]) square([2, H]);
                }
                difference() {
                    polygon(pts);
                    honeycomb(ya, y1, top_z(y1));
                }
            }
        // short, flat, horizontal sprues up to the channel floor
        for (z = [3 : 6 : top_z(y1) - 2])
            translate([(fin_width-sprue_width)/2, y0 + (z - rise)/tan(tilt_p) - 0.3, z])
                cube([sprue_width, fin_gap + 1, 0.4]);
    }
    // round foot: outer ring plus an X, bottom edge chamfered
    translate([0, yc, 0]) intersection() {
        cyl(d = d, h = foot_h, chamfer1 = 0.4, anchor = BOTTOM);
        linear_extrude(foot_h) {
            difference() { circle(d = d); circle(d = d - 2*foot_rib); }
            for (a = [0, 90]) rotate(a) square([d - foot_rib, foot_rib], center = true);
        }
    }
    // cross brace at the foot center
    translate([0, yc + fin_width/2, 0]) rotate([90, 0, 0]) linear_extrude(fin_width)
        polygon([[-b/2, 0], [b/2, 0], [0, bh]]);
}

// pointy-topped hex holes, so there are no flat ceilings to bridge
module honeycomb(x0, x1, h) {
    dx = hex_cell + hex_web;
    dy = dx*sqrt(3)/2;
    for (j = [0 : ceil(h/dy)], i = [0 : ceil((x1 - x0)/dx)])
        translate([x0 + i*dx + (j % 2)*dx/2, j*dy + hex_web])
            polygon([for (a = [30:60:330]) hex_cell/sqrt(3)*[cos(a), sin(a)]]);
}

module tilt() rotate([-angle, 0, 0]) children();

module base()
    intersection() {
        cuboid([W, H, th], chamfer = base_chamfer, edges = BOTTOM, anchor = BOTTOM);
        cuboid([W, H, th], rounding = base_rounding, edges = TOP, anchor = BOTTOM);
    }

module flange() {
    difference() {
        union() {
            base();
            // socket with rounded rim
            difference() {
                tilt() down(hub_r)
                    cyl(r = hub_r, h = s_top + hub_r, rounding2 = rim_rounding, anchor = BOTTOM);
                down(500) cube(1000, center = true);
            }
            root();
            if (gussets)
                for (i = [0:screw_count-1]) gusset(90 + i*360/screw_count);
        }
        tilt() bore();
        if (support_fins)
            for (x = fin_x) translate([x, -H/2 - 1, 0])
                channel(H + 2);
        if (mc) multiconnect_slots();
        else for (i = [0:screw_count-1])
            zrot(screw_a(i)) right(circle_r) mount_hole();
    }
}

// recess along +Y with chamfered edges at the back face (z = 0)
module channel(run) {
    w = ch_w/2;
    c = channel_chamfer;
    translate([0, run, 0]) xrot(90) linear_extrude(run)
        polygon([[-w, -1], [w, -1], [w, 0], [w - c, c], [w - c, channel_depth],
                 [c - w, channel_depth], [c - w, c], [-w, 0]]);
}

// fillet between socket and base, built from stacked elliptical slices
module root() {
    n = 12;
    module slice(k) {
        a = 90*k/n;
        z = th - e + root_fillet*(1 - sin(a));
        r = hub_r + root_fillet*(1 - cos(a));
        translate([0, z*tan(angle), z])
            scale([1, 1/cos(angle), 1]) linear_extrude(e) circle(r);
    }
    for (k = [0:n-1]) hull() { slice(k); slice(k+1); }
}

module bore() {
    f = floor_fillet;
    mouth = [[r_mouth, s_top - lead_in], [r_mouth + lead_in, s_top],
             [r_mouth + lead_in, s_top + 1], [0, s_top + 1]];
    bottom = through_hole
        ? [[0, -hub_r*2], [r_seat, -hub_r*2], [r_seat, s_seat]]
        : concat([[0, s_floor]],
                 [for (a = [-90:7.5:0]) [r_seat - f + f*cos(a), s_floor + f + f*sin(a)]]);
    rotate_extrude() polygon(concat(bottom, mouth));
    // set screw, sideways so it stays reachable
    if (set_screw)
        up(s_top - insertion_depth/3) yrot(90)
            cylinder(d = set_screw_d, h = hub_r + e);
}

module gusset(a) {
    t = gusset_thickness;
    reach = min(W/2/max(abs(cos(a)), e), H/2/max(abs(sin(a)), e)) - base_rounding - t/2;
    top = s_floor + min(gusset_height, insertion_depth);
    if (reach > hub_r)
        hull() {
            zrot(a) translate([reach, 0, th - 1]) cylinder(d = t, h = 1);
            translate([0, 0, th - 1]) cylinder(d = t, h = 1);
            tilt() translate([(hub_r - 1)*cos(a), (hub_r - 1)*sin(a), top]) sphere(d = t);
        }
}
// named to avoid clashing with BOSL2's screw_hole()
module mount_hole() {
    up(th) reinforced_screw_hole(screw_spec = screw_spec, head = "flat",
        hole_len = th, recess_depth = screw_recess, num_slots = screw_slots,
        slot_width = slot_width, slot_extent = slot_extent);
    up(th - e) cylinder(d = head_d, h = root_fillet + gusset_height);
}

// Multiconnect v2 slots (geometry after QuackWorks by Andy Levesque, CC BY-NC-SA 4.0).
// Back face is z = 0; slots open toward -Y so the part slides down onto the connectors.
module multiconnect_slots() {
    y_stop = H/2 - 13;
    run = y_stop + H/2 + 1;
    half = [[0, -0.85], [7.65, -0.85], [7.65, 0.438], [10.15, 2.938], [10.15, 4.15], [0, 4.15]];
    full = concat(half, [for (i = [len(half)-2:-1:1]) [-half[i][0], half[i][1]]]);
    for (i = [0:cols-1]) translate([(i - (cols-1)/2)*pitch, y_stop, 0]) {
        difference() {
            scale(slot_scale) union() {
                rotate_extrude($fn = 50) polygon(half);
                xrot(90) linear_extrude(run) polygon(full);
            }
            // v2 snap ridges, 0.4 mm
            xflip_copy() translate([10.15*slot_scale, 0, -1])
                linear_extrude(5.2) polygon([[0.01, 0], [-0.4, 0], [0.01, -8]]);
        }
        if (on_ramps)
            for (k = [1:1:floor(H/pitch)])
                translate([0, -k*pitch + pitch/2, -0.85])
                    cylinder(h = 5, r1 = 12, r2 = 10.15);
    }
}