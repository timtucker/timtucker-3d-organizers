/* Universal controller holder: two cups, each on a flat two-grid-wide
   Multiconnect backing. Mount the backing centers 4 grid cells apart.
   Multiconnect slot code from QuackWorks (Andy Levesque and contributors),
   github.com/AndyLevesque/QuackWorks, CC BY-NC-SA 4.0. Shared under the
   same license (non-commercial). */

part = "both"; // [both, left, right, fit_test]
grid = 28;     // [28:openGrid 28 mm, 25:Multiboard 25 mm]

/* [Fit: estimated, not yet tried on real controllers] */
spacing    = 109; // cup center to center at the rim
splay      = 11;  // degrees
mouth      = [50, 50]; // inside width, depth at rim
throat     = [24, 30]; // inside width, depth at bottom
cup_h      = 36;
front_drop = 14;

outer_extra = [6, 10]; // extra room on the outer side only: [at bottom, at rim]
standoff = 20;  // wall plate to inside back of cup
wall       = 3.2;
inner_relief = 2; // extra room on the inner wall, mid-way down the front slope; 0 = none

/* [Column] */
column_w     = 2*grid;     // width of each flat backing
slot_support = 2; // straight support ahead of the slot front, mm
side_pinch   = 4; // inward draw of the backing sides, mm
column_h     = grid; // one grid high, with two side-by-side slots
edge         = 1;   // fillet radius
back_top_fillet = edge; // outer edge fillet
side_wall_h = max(0,cup_h-column_h); // rise to the cup rim above the grid backing
side_wall_t = 3.2; // thickness of each raised side wall
side_wall_fillet = 3; // fillet at the wall roots and rear tops
back_smooth_n = 480; // samples along the backing transition
back_cross_n = 800; // samples across the backing fillet
chamfer = 1; // all bottom edges, inside and out
base_flare = 3; // extra width on the outside at the bed, fading to 0 at the rim

/* [Bed relief] */
// Rear V-grooves with bed-contact lands between them.
bed_relief = true;
relief_clearance = 0; // distance beyond the outside wall at the base

/* [Cable routing] */
cable_hole = true;
connector_size = [14, 7]; // largest cable-end housing, width and depth in mm
cable_clearance = 1.5; // clearance on each side of the housing
cable_x = 0; // offset from backing center
cable_y = 5; // position forward of the backing front, mm
cable_corner = 2.5; // corner radius of the cable passage
cable_fillet_n = 64; // steps around the entry fillet
cable_arc_n = 48; // samples per rounded corner
cable_side_n = 48; // samples per straight side along the sloped roof

/* [Multiconnect] */
slot_tolerance = 1.00; // [0.925:0.005:1.075]
quick_release  = false;
on_ramps       = false; // true leaves only 0.5 mm of wall beside the ramp

/* [Hidden] */
include <BOSL2/std.scad>
include <BOSL2/rounding.scad>

plate_t = 8.5; // backing thickness; the slot stays at the back face
corner = 10;
cells = 4;
cy = standoff + mouth.y/2;

// Flat print orientation.
tilt = 0;
y_ref = 0;
function bed(y) = 0;
back_bottom = 0;
col_top = column_h;
has_column = false;
slot_top = column_h;
$fn = 96;
arc_n = 36;    // samples per cup corner (also each S-curve)
side_n = 64;   // samples per straight side (keep a multiple of 8)
fillet_n = 10;
wall_n = 96;   // vertical steps

// outside only: reaches zero at the local rim height h, so no top edge moves
function flare(z, h=cup_h) = base_flare*max(0, 1 - z/h);
// Continue the upper wall tangent below z=0, then ease to a vertical
// tangent toward the bed. The finite extension avoids excessive flare.
lower_blend = 6; // mm, vertical easing length below the cup base
lower_n = 12;
function lower_z(z) = z >= 0 ? z : lower_blend*(exp(z/lower_blend) - 1);
function size(z) = throat + (mouth - throat) * z / cup_h;
// left cup center relative to its column (the right hanger is a mirror image)
function extra(z) = outer_extra[0] + (outer_extra[1] - outer_extra[0])*z/cup_h;
function cx(z) = -((spacing - cells*grid)/2 + (cup_h - z)*tan(splay));

// perimeter samples: [corner index, step, x sign, y sign, normal angle]
corners = [[1,1,0], [-1,1,90], [-1,-1,180], [1,-1,270]];
samples = [for (k = [0:3]) let(c = corners[k], n = corners[(k+1)%4]) each concat(
    [for (i = [0:arc_n]) [k, i, c.x, c.y, c.z + 90*i/arc_n]],
    [for (j = [1:side_n-1]) let(t = j/side_n)
        [-1, j, c.x + (n.x - c.x)*t, c.y + (n.y - c.y)*t, c.z + 90]])];

// Rim height: full at the back, easing down to the front lip
function rim(s) =
    let(y = s[3]*(mouth.y/2 - corner) + corner*sin(s[4]),
        t = min(1, max(0, (y + 8)/16)))
    cup_h - front_drop * t*t*(3 - 2*t);

function dir(a) = [cos(a), sin(a)];
// Local scoop in the inner (middle-facing) wall on the rim slope. It starts
// one third of the way down from the upper level (y = -2), so the upper edge
// keeps its shape, and is gone again 12 mm toward the front.
function ease01(t) = let(u = max(0, min(1, t))) u*u*(3 - 2*u);
function relief(s, z, h) =
    !(s[2] > 0.999 && cos(s[4]) > 0.001) ? 0 : // inner side and its two corners
    let(y = s[3]*(mouth.y/2 - corner) + corner*sin(s[4]),
        along = ease01((y + 2)/3) * (1 - ease01((y - 12)/6)),
        down = ease01((z - (cup_h - 26))/16)) // full near the slope, fading low down
    inner_relief*along*down*cos(s[4]);
min_wall = 1.2; // the outside only moves if the scoop would leave less than this
// Blend the tapered interior wall into the straight section below the throat.
// The rim and the outer profile are unchanged.
inner_blend = 12; // vertical distance above the throat, mm
function inner_z(z) =
    inner_blend <= 0 ? max(0, z) :
    z <= 0 ? 0 :
    z >= inner_blend ? z :
    let(t = z/inner_blend) inner_blend*t*t*(2-t);
function inner_pt(s, z, off, h) =
    cup_pt(s, inner_z(z), off, h) + [relief(s, z, h), 0];
function push(s, z, h) = [max(0, relief(s, z, h) - (wall - min_wall)), 0];
// rim fillet radius, reduced where the scoop thins the rim
function rim_r(s, h) = max(0.2, min(edge, (wall - relief(s, h, h) + push(s, h, h).x)/2 - 0.05));
function cup_pt(s, z, off, h=cup_h) =
    let(sz = size(z))
    [cx(z) + s[2]*(sz.x/2 - corner) - extra(z)*(1 - s[2])/2, cy + s[3]*(sz.y/2 - corner)] + (corner + off)*dir(s[4]);

// Outline behind the cup, from the column (t=0) to the cup side (t=1):
// a small blend, one straight line, then the cup's own rounded corner.
blend = 8;
// Keep the backing sides straight beyond the front of the dovetails.
lead_t = 0.2;
curve_start_y = 4.15 - plate_t + slot_support;
// Flat standoff with a short root fillet at the straight back of the cup.
function cup_back_y() = standoff-wall;
function extension_roof(y) =
    let(r = min(max(0,side_wall_fillet), max(0,cup_h-column_h)),
        d = cup_back_y()-y,
        root = r <= 0 || d >= r ? 0 :
            r-sqrt(max(0,r*r-pow(r-max(0,d),2))))
    y >= cup_back_y() ? cup_h : column_h+root;

// Cubic tangent blend from the backing to the rear quarter of the cup.
// Keep the backing straight through the dovetail support region.
function curve_base(dirx, z, t, h=cup_h) =
    let(v = min(1, max(0, t)),
        sz = size(z),
        rear = [dirx*column_w/2, -plate_t],
        p0 = [dirx*column_w/2, curve_start_y],
        c = [cx(z) + dirx*(sz.x/2-corner) - (dirx < 0 ? extra(z) : 0),
             cy-sz.y/2+corner],
        a = dirx > 0 ? -45 : -135,
        p3 = c + (corner+wall+flare(z,h))*dir(a),
        tangent = dirx*[-sin(a), cos(a)],
        handle = min(blend, max(0.1, (p3.y-p0.y)*0.4)),
        p1 = p0 + [0, handle],
        p2 = p3 - handle*tangent,
        t_curve = max(0, (v-lead_t)/(1-lead_t)))
    v <= lead_t ? rear + (p0-rear)*(v/lead_t)
    : pow(1-t_curve,3)*p0 + 3*pow(1-t_curve,2)*t_curve*p1
        + 3*(1-t_curve)*t_curve*t_curve*p2 + t_curve*t_curve*t_curve*p3;

// Draw both sides inward, with the displacement fading at both ends.
function curve(dirx, z, t, h=cup_h) =
    let(v = min(1, max(0, t)),
        t_curve = max(0, (v-lead_t)/(1-lead_t)),
        pinch = side_pinch*pow(sin(180*pow(t_curve, 1.5)), 2))
    curve_base(dirx, z, t, h) - [dirx*pinch, 0];

// inset by i along the normal; top=true fades the inset to nothing at the column
function curve_in(dirx, z, t, i, top=false, h=cup_h) =
    let(p = curve(dirx, z, t, h),
        d = curve(dirx, z, t + 0.001, h) - curve(dirx, z, t - 0.001, h),
        out = unit(dirx*[d.y, -d.x]))
    p - (top && has_column ? i*ease01((p.y - back_fillet)/8) : i)*out;

// Position (0..1) of a sample along the back of the cup, left to right
// Map the rear quarter corners and back of the cup to the extension.
function back_u(s) =
    let(arc = 2.5*PI, side = 55, total = 2*arc + side)
    s[0] == 2 && s[1] >= arc_n/2 ?
        arc*(s[1]-arc_n/2)/(arc_n/2)/total
    : s[0] == 3 && s[1] <= arc_n/2 ?
        (arc + side + arc*s[1]/(arc_n/2))/total
    : s[0] == -1 && s[3] == -1 ?
        (arc + side*s[1]/side_n)/total
    : undef;

// outer surface, inset by i. Behind the cup it follows the extension instead:
// left S-curve, straight run inside the column, right S-curve.
// top=true marks the rim fillet, which fades out where it reaches the backing
function outer_pt(s, z, i, ext, top=false) =
    let(u = back_u(s),
        fl = 0.42,
        fr = 0.42,
        tl = is_undef(u) ? 0 : max(0, 1 - u/fl),
        tr = is_undef(u) ? 0 : max(0, (u - 1 + fr)/fr))
    (!ext || is_undef(u)) ? cup_pt(s, z, wall + flare(z, rim(s)) - i, rim(s)) + push(s, z, rim(s))
    : u <= fl ? curve_in(-1, z, tl, i, top, rim(s))
    : u >= 1 - fr ? curve_in(1, z, tr, i, top, rim(s))
    : // the back face, against the board
          let(w = 2*(u - fl)/(1 - fl - fr) - 1)
          [(column_w/2 - (top && has_column ? 0 : i))*w, -plate_t];

// closed cross-section of the wall at one perimeter sample
// Below z = 0 the outer outline eases toward the bed.
function section(s, ext, inward) =
    let(h = rim(s), e = rim_r(s, h),
        at = function(p, z) [p.x, p.y, z],
        // wall heights from the bottom chamfer to the rim fillet
        heights = function(y, radius=chamfer)
            let(lo = bed(y) + radius, mid = max(lo + 0.3, 0))
            concat([lo],
                [for (k = [1:lower_n]) let(v = lo + (mid-lo)*k/lower_n)
                    if (v < mid - 0.001) v],
                [for (k = [0:wall_n]) mid + (h - e - mid)*k/wall_n]),
        zi = heights(inner_pt(s, 0, 0, h).y),
        r = chamfer,
        base_y = outer_pt(s, 0, 0, ext).y,
        zo = heights(base_y, r),
        bottom_outer = function(a)
            let(i = r*a/90,
                dz = r*(1-a/90),
                p0 = outer_pt(s, lower_z(bed(base_y)+dz), 0, ext),
                p = p0 + i*inward)
            [p.x, p.y, bed(p.y)+dz],
        pi = inner_pt(s, bed(inner_pt(s, 0, chamfer, h).y), chamfer, h),
        dummy = 0)
    concat(
        [at(pi, bed(pi.y))],                                            // inner chamfer
        [for (z = zi) at(inner_pt(s, z, 0, h), z)],             // inner wall
        [for (k = [1:fillet_n]) let(a = 90*k/fillet_n, z = h - e + e*sin(a))
            at(inner_pt(s, z, e*(1 - cos(a)), h), z)],                  // inner rim fillet
        [for (k = [0:fillet_n]) let(a = 90*k/fillet_n, z = h - e + e*cos(a))
            at(outer_pt(s, z, e*(1 - sin(a)), ext, true), z)],          // outer rim fillet
        [for (z = reverse(zo)) if (z < h - e - 0.001)
            at(outer_pt(s, lower_z(z), 0, ext), z)],                     // outer wall
        [for (k = [1:fillet_n]) bottom_outer(90*k/fillet_n)]);          // backing and cup chamfer

// one seamless ring: cup wall and extension together
module cup_body(ext=true) {
    // Inward miter normals of the actual outer outline. Use the same
    // offset at the backing corners and along the curved sides.
    outline = [for (s = samples) outer_pt(s, 0, 0, ext)];
    n = len(outline);
    function inset_dir(j) =
        let(a = unit(outline[j] - outline[(j+n-1)%n]),
            b = unit(outline[(j+1)%n] - outline[j]),
            na = [-a.y, a.x], nb = [-b.y, b.x],
            m = unit(na + nb))
        m / max(0.2, m*nb);
    dirs = [for (j = [0:n-1]) inset_dir(j)];
    vnf_polyhedron(vnf_vertex_array(
        [for (j = [0:n-1]) section(samples[j], ext, dirs[j])],
        col_wrap=true, row_wrap=true, reverse=true), convexity=8);
}

// Chamfer where the slot breaks through the bed face.
module slot_chamfer() {
    half = slot_tolerance*[[10.15, 0], [10.15, 1.212], [7.65, 3.712], [7.65, 6]];
    pts = [for (p = half) [p.x, 4.15 - plate_t - p.y]];
    path = concat(pts, [for (p = reverse(pts)) [-p.x, p.y]]);
    function ring(z) = path3d(offset(path, delta=chamfer - z, closed=true), z);
    vnf_polyhedron(vnf_vertex_array([ring(-0.2), ring(chamfer + 0.05)],
        col_wrap=true, caps=true, reverse=false));
}

module bed_relief_cut() {
    depth = chamfer / max(0.01, cos(tilt));
    w = depth;
    nominal_off = base_flare + wall + relief_clearance;
    // Distance between the mouths of adjacent V cuts is the bed land.
    pitch = base_flare + 2*w;
    slot_front = 4.15 - plate_t;
    nominal_gap = cy - throat.y/2 - nominal_off - w - slot_front;
    last_index = max(0, floor((nominal_gap - base_flare)/pitch));
    // Preserve the original first ridge position.
    first_off = nominal_off + max(0, nominal_gap - last_index*pitch - base_flare);
    rear = [for (s = samples)
        if (cup_pt(s, 0, 0).y <= cy) s];

    // Ease each tool out through the sides of the backing.
    function exit_shift(s) =
        let(y = cup_pt(s, 0, 0).y)
        (2*chamfer + 1)*ease01((y - (cy - 14))/14);
    function pt(s, offset, dz) =
        let(p = cup_pt(s, 0, offset + exit_shift(s)))
        [p.x, p.y, bed(p.y) + dz];

    first_y = cy - throat.y/2 - first_off;
    rear_y = slot_front + base_flare + w;

    module contour_ridge(y) {
        off = cy-throat.y/2-y;
        rows = [for (s = rear) [
            pt(s, off-w-0.2, -0.2),
            pt(s, off+w+0.2, -0.2),
            pt(s, off, depth)
        ]];
        vnf_polyhedron(vnf_vertex_array(rows, col_wrap=true, caps=true,
            reverse=false), convexity=8);
    }
    // Follow the chamfer's bed outline through the rounded corners, then
    // continue tangentially out to the sides of the extension.
    module cable_ridge(front) {
        sg = front ? 1 : -1;
        // Center the V tip on the straight bore at the top of its bottom
        // chamfer. Its outside 45-degree flank then meets the bed at the
        // chamfer's outer edge, continuing that same slope into the ridge.
        hx = connector_size.x/2 + cable_clearance;
        hy = connector_size.y/2 + cable_clearance;
        r = min(cable_corner, min(connector_size+[2*cable_clearance,2*cable_clearance])/2-0.01);
        r2 = min(r, min(hx,hy)-0.01);
        lc = [cable_x-hx+r2, cable_y+sg*(hy-r2)];
        rc = [cable_x+hx-r2, cable_y+sg*(hy-r2)];
        a0 = front ? 135 : 225;
        am = front ? 90 : 270;
        a1 = front ? 45 : 315;
        function on_arc(c,a) = c + r2*[cos(a),sin(a)];
        function tangent(a) = front ? [sin(a),-cos(a)] : [-sin(a),cos(a)];
        function bez(a,b,c,d,t) =
            pow(1-t,3)*a + 3*pow(1-t,2)*t*b
            + 3*(1-t)*t*t*c + t*t*t*d;
        l = on_arc(lc,a0);
        rgt = on_arc(rc,a1);
        // Follow the no-hole contour away from the opening. Short tangent
        // blends connect that contour to the chamfer-aligned corner arcs.
        off = cy-throat.y/2-(cable_y+sg*hy);
        original = [for (s = rear)
            let(p = cup_pt(s, 0, off + exit_shift(s))) p];
        left_path = [for (p = original) if (p.x < l.x-6) p];
        right_path = [for (p = original) if (p.x > rgt.x+6) p];
        nl = len(left_path);
        nr = len(right_path);
        l0 = nl > 1 ? left_path[nl-1] : [-2*spacing, cable_y+sg*hy];
        r0 = nr > 1 ? right_path[0] : [2*spacing, cable_y+sg*hy];
        dl = nl > 1 ? unit(l0-left_path[nl-2]) : [1,0];
        dr = nr > 1 ? unit(right_path[1]-r0) : [1,0];
        hl = min(4, norm(l-l0)*0.4);
        hr = min(4, norm(r0-rgt)*0.4);
        path = concat(
            nl > 1 ? left_path : [l0],
            [for (j=[1:24]) bez(l0, l0+hl*dl,
                l-hl*tangent(a0), l, j/24)],
            [for (j=[1:16]) on_arc(lc,a0+(am-a0)*j/16)],
            [for (j=[1:16]) on_arc(rc,am+(a1-am)*j/16)],
            [for (j=[1:24]) bez(rgt, rgt+hr*tangent(a1),
                r0-hr*dr, r0, j/24)],
            nr > 1 ? [for (j=[1:nr-1]) right_path[j]] : []
        );
        n = len(path);
        rows = [for (j=[0:n-1])
            let(d = path[min(n-1,j+1)]-path[max(0,j-1)],
                normal = unit([-d.y,d.x]),
                lpt = path[j]-(w+0.2)*normal,
                rpt = path[j]+(w+0.2)*normal)
            [[lpt.x,lpt.y,bed(lpt.y)-0.2],
             [rpt.x,rpt.y,bed(rpt.y)-0.2],
             [path[j].x,path[j].y,bed(path[j].y)+depth]]
        ];
        vnf_polyhedron(vnf_vertex_array(rows, col_wrap=true, caps=true,
            reverse=true), convexity=8);
    }
    contour_ridge(first_y);
    if (cable_hole) {
        cable_ridge(true);
        cable_ridge(false);
    } else {
        contour_ridge((first_y+rear_y)/2);
        contour_ridge(rear_y);
    }
}

// Cut the central deck flat, retaining raised side walls. The walls
// rise into the cup and have rounded rear tops and inner roots.
module backing_top_cut() {
    end_y = cup_back_y();
    H = max(0, cup_h-column_h);
    wall_h = min(max(0,side_wall_h), H);
    F = max(0,side_wall_fillet);
    E = max(0,back_top_fillet);
    function at_y(sign, y, z, lo=0, hi=1, n=22) =
        y <= curve_start_y ? sign*column_w/2 :
        n == 0 ? curve(sign, z, (lo+hi)/2).x :
        let(t = (lo+hi)/2)
        curve(sign, z, t).y < y
            ? at_y(sign, y, z, t, hi, n-1)
            : at_y(sign, y, z, lo, t, n-1);
    function inset_at_y(sign, y, z, inset, lo=0, hi=1, n=22) =
        let(p = curve_in(sign,z,(lo+hi)/2,inset))
        n == 0 ? p.x :
        p.y < y ? inset_at_y(sign,y,z,inset,(lo+hi)/2,hi,n-1) :
                  inset_at_y(sign,y,z,inset,lo,(lo+hi)/2,n-1);
    function drop(d, r) = r <= 0 || d >= r ? 0 :
        r-sqrt(max(0,r*r-pow(r-max(0,d),2)));
    // Signed distance to the rear of the cup's outer rim. The rear
    // quarter circles use the same centers and radius as cup_pt().
    function back_distance(x,y) =
        let(l = cx(cup_h)-(mouth.x/2-corner)-extra(cup_h),
            r = cx(cup_h)+(mouth.x/2-corner),
            yc = cy-mouth.y/2+corner,
            dx = max(0,max(l-x,x-r)),
            ddy = max(0,yc-y))
        sqrt(dx*dx+ddy*ddy)-(corner+wall);
    function roof_row(y, clear_cup=false) =
        let(rise = wall_h + (H-wall_h)*
                ease01((y-(end_y-F))/max(0.01,F)),
            zside = column_h+rise,
            xl = at_y(-1,max(-plate_t,y),zside),
            xr = at_y(1,max(-plate_t,y),zside),
            il = inset_at_y(-1,y,zside,side_wall_t),
            ir = inset_at_y(1,y,zside,side_wall_t),
            roof = function(x)
                clear_cup ? cup_h+2 :
                let(d = max(0,min(x-xl,xr-x)),
                    bd = back_distance(x,y),
                    top = min(cup_h-0.015, max(zside,
                        column_h+H*ease01((F-bd)/max(0.01,F)))),
                    e = min(E,max(0,side_wall_t)/2),
                    sd = min(x-il,ir-x),
                    cr = F,
                    qx = max(0,cr-sd),
                    qy = max(0,cr-bd),
                    dist = cr-sqrt(qx*qx+qy*qy) -
                        min(0,max(cr-sd,cr-bd)),
                    f = min(F,max(0,top-e-column_h)),
                    u = min(f,max(0,dist)),
                    root = f <= 0 ? column_h :
                        column_h+f-sqrt(max(0,f*f-pow(f-u,2))),
                    eps = max(0.02,min(0.4,f/5)),
                    upper = dist < -e ? top :
                        dist < 0 ? top-e+sqrt(max(0,e*e-pow(dist+e,2))) :
                        dist < eps ?
                            (top-e)*(1-ease01(dist/eps)) +
                            root*ease01(dist/eps) : root,
                    rr = max(0.001,E),
                    nx = max(0,1-d/rr),
                    ny = max(0,1-max(0,y+plate_t)/rr),
                    corner_drop = rr*(1-sqrt(max(0,1-nx*nx-ny*ny))))
                min(cup_h-0.015,upper-corner_drop))
        concat(
            [[-2*spacing,y,clear_cup ? cup_h+2 : roof(xl)]],
            [for (j=[0:back_cross_n])
                let(x=xl+(xr-xl)*j/back_cross_n) [x,y,roof(x)]],
            [[2*spacing,y,clear_cup ? cup_h+2 : roof(xr)],
             [2*spacing,y,cup_h+5],[-2*spacing,y,cup_h+5]]
        );
    last_y = end_y+corner+wall+E+1;
    ys = concat(
        [-plate_t-2],
        [for (j=[0:24]) -plate_t + max(0.001,E)*j/24],
        [for (j=[1:back_smooth_n])
            let(a=-plate_t+max(0.001,E))
            a+(last_y-a)*j/back_smooth_n]
    );
    rows = concat([for (y=ys) roof_row(y)],
        [roof_row(last_y+0.02,true)]);
    vnf_polyhedron(vnf_vertex_array(rows, col_wrap=true, caps=true,
        reverse=false), convexity=8);
}

// Independent BOSL2 backing. The top and rear vertical edges are rounded,
// while the bed-facing edges have a straight chamfer.
module backing_cuboid() {
    y0 = -plate_t;
    y1 = curve_start_y + 0.25;
    dims = [column_w, y1-y0, cup_h+1];
    r = min(edge, min(dims)/2 - 0.01);
    c = min(chamfer, min(dims)/2 - 0.01);
    translate([0, (y0+y1)/2, (cup_h+1)/2])
        intersection() {
            cuboid(dims, rounding=max(0,r),
                edges=[FRONT+LEFT, FRONT+RIGHT]);
            cuboid(dims, chamfer=max(0,c),
                edges=[BOT+LEFT, BOT+RIGHT, BOT+FRONT]);
        }
}

// Keep the continuous cup extension ahead of the straight backing.
module cup_extension() {
    difference() {
        cup_body(ext=true);
        translate([-2*spacing, -2*spacing, -2])
            cube([4*spacing, 2*spacing+curve_start_y+0.1, cup_h+4]);
    }
}

// The entry fillet follows the sloped roof at every point, including
// along the straight sides of the rounded rectangle.
module cable_cuts() {
    hole = connector_size + [2*cable_clearance, 2*cable_clearance];
    R = max(0, edge);
    C = max(0, chamfer);
    function ring(off, zfun) =
        let(r = min(max(0.01,cable_corner), min(hole)/2-0.01),
            cs = [[1,1,0],[-1,1,90],[-1,-1,180],[1,-1,270]],
            pt = function(c,a)
                [cable_x+c.x*(hole.x/2-r)+(r+off)*cos(a),
                 cable_y+c.y*(hole.y/2-r)+(r+off)*sin(a)])
        [for (k=[0:3]) let(c=cs[k], n=cs[(k+1)%4],
            p0=pt(c,c.z+90), p1=pt(n,n.z))
            each concat(
                [for (j=[0:cable_arc_n])
                    let(p=pt(c,c.z+90*j/cable_arc_n)) [p.x,p.y,zfun(p.y)]],
                [for (j=[1:cable_side_n-1])
                    let(p=p0+(p1-p0)*j/cable_side_n) [p.x,p.y,zfun(p.y)]]
            )];
    function flat(z) = function(y) z;
    rows = concat(
        [ring(C+1, flat(-1)), ring(0, flat(C))],
        [for (j=[0:cable_fillet_n]) let(a=90*j/cable_fillet_n,
            off=R*(1-cos(a)))
            ring(off, function(y) extension_roof(y)-R+R*sin(a))],
        [ring(R, flat(cup_h+3))]
    );
    if (cable_hole)
        vnf_polyhedron(vnf_vertex_array(rows, col_wrap=true, caps=true,
            reverse=true), convexity=8);
}

module hanger() down(0.013) difference() {
    union() {
        backing_cuboid();
        cup_extension();
    }
    // Preserve the original cup rim where the deck cutter meets it.
    // The cutter may shape the extension up to the cup wall, but must
    // not shave a pointed notch into the rounded cup lip.
    difference() {
        backing_top_cut();
        cup_body(ext=false);
    }
    for (x = [-grid/2, grid/2]) {
        translate([x, 4.15-plate_t, slot_top-13]) slotTool(column_h+20);
        translate([x, 0, 0.013]) slot_chamfer();
    }
    cable_cuts();
    if (bed_relief && chamfer > 0 && base_flare > 0) bed_relief_cut();
    translate([-200,-200,-50]) cube([400,400,50.013]);
}

if (part == "fit_test") cup_body(ext=false);
else {
    if (part != "right") left(cells*grid/2) hanger();
    if (part != "left") right(cells*grid/2) mirror([1,0,0]) hanger();
}

// ---- Multiconnect slot (from QuackWorks multiconnectSlotDesign.scad) ----
distanceBetweenSlots = grid;
multiConnectVersion = "v2";
slotQuickRelease = quick_release;
dimpleScale = 1;
slotTolerance = slot_tolerance;
onRampEnabled = on_ramps;
onRampEveryXSlots = 1;

    //Create Slot Tool
    module slotTool(totalHeight) {
        scale(v = slotTolerance)
        //slot minus optional dimple with optional on-ramp
        let (slotProfile = [[0,0],[10.15,0],[10.15,1.2121],[7.65,3.712],[7.65,5],[0,5]])
        difference() {
            union() {
                //round top
                rotate(a = [90,0,0]) 
                    rotate_extrude($fn=50) 
                        polygon(points = slotProfile);
                //long slot
                translate(v = [0,0,0]) 
                    rotate(a = [180,0,0]) 
                    union(){
                        difference() {
                            // Main half slot
                            linear_extrude(height = totalHeight+1) 
                                polygon(points = slotProfile);
                            
                            // Snap cutout
                            if (slotQuickRelease == false && multiConnectVersion == "v2")
                                translate(v= [10.15,0,0])
                                rotate(a= [-90,0,0])
                                linear_extrude(height = 5)  // match slot height (5mm)
                                    polygon(points = [[0,0],[-0.4,0],[0,-8]]);  // triangle polygon with multiconnect v2 specs
                            }

                        mirror([1,0,0])
                            difference() {
                                // Main half slot
                                linear_extrude(height = totalHeight+1) 
                                    polygon(points = slotProfile);
                                
                                // Snap cutout
                                if (slotQuickRelease == false && multiConnectVersion == "v2")
                                    translate(v= [10.15,0,0])
                                    rotate(a= [-90,0,0])
                                    linear_extrude(height = 5)  // match slot height (5mm)
                                        polygon(points = [[0,0],[-0.4,0],[0,-8]]);  // triangle polygon with multiconnect v2 spec
                            }
                    }
                //on-ramp
                if(onRampEnabled)
                    for(y = [1:onRampEveryXSlots:totalHeight/distanceBetweenSlots])
                        translate(v = [0,-5,-y*distanceBetweenSlots]) 
                            rotate(a = [-90,0,0]) 
                                color(c = "orange") cylinder(h = 5, r1 = 12, r2 = 10.15);
            }
            //dimple
            if (slotQuickRelease == false && multiConnectVersion == "v1")
                scale(v = dimpleScale) 
                rotate(a = [90,0,0]) 
                    rotate_extrude($fn=50) 
                        polygon(points = [[0,0],[0,1.5],[1.5,0]]);
        }
    }

