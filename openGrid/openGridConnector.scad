// openGrid flex connector (no libraries needed)
// Prints flat, no supports. X = insertion axis, seam between tiles at X = 0.
// Slot (from QuackWorks openGrid.scad): 2.4 high, ~4.8 neck, 5.2 pocket, 5.1 deep per tile

/* [Fit] */
height = 2.2;        // slot is 2.4
snap   = 0.15;       // interference per side at the neck: higher = tighter
waist  = 4.6;        // width at the seam (neck is ~4.8)
taper  = 0.1;        // how far each side pinches in at the seam
half_length = 4.7;   // slot depth is 5.1

/* [Flex] */
arm    = 0.85;       // arm thickness at the middle of each eye
bridge = 1.0;        // solid web across the middle
tip    = 0.8;        // solid link joining the two prongs at each end
curve  = 2.2;        // eye shape: 2 = ellipse, higher = longer, flatter sides

/* [Spring] */
spring_h = 1.2;      // height from the bed
spring_t = 0.45;     // thickness: one extrusion line
spring_bow = 1.6;    // how far it curves toward the tip
spring_x   = 1.4;    // where it meets the arms, measured from the seam
bulb_end   = 2.2;    // lower = longer, gentler lead-in and later squeeze

/* [Tips] */
chamfer = 0.6;      // top and bottom lead-in on the ends

/* [Plate] */
count   = 8;
columns = 4;

/* [Hidden] */
bulb = 2.4 + snap;   // bulb half width
w = waist / 2;
L = half_length;
e = 0.01;

// outer outline of one quadrant, seam to tip
outer = [[0, w - taper], [0.7, w + 0.05], [1.2, bulb], [bulb_end, bulb], [4.0, 2.0], [L, 1.25]];

module mirrored(pts) {
    n = len(pts);
    polygon(concat(
        pts,
        [for (i = [n-1:-1:0]) [ pts[i][0], -pts[i][1]]]
    ));
}

module outline() {
    for (s = [0, 1]) mirror([s, 0]) mirrored(outer);
}

// closed, smooth eye in each end: the prongs stay joined at the tips
x0 = bridge / 2;
x1 = half_length - tip;
eye_h = bulb - arm;

module relief() {
    n = 120;
    for (s = [0, 1]) mirror([s, 0])
        polygon([for (i = [0:n-1]) let(t = 360 * i / n, c = cos(t), q = sin(t))
            [ (x0 + x1) / 2 + (x1 - x0) / 2 * sign(c) * pow(abs(c), 2 / curve),
              eye_h * sign(q) * pow(abs(q), 2 / curve) ]]);
}

// side profile: chamfers both faces of both tips
module side_profile() {
    rotate([90, 0, 0]) linear_extrude(8, center = true)
        polygon([
            [-L, chamfer], [-L + chamfer, 0], [L - chamfer, 0], [L, chamfer],
            [L, height - chamfer], [L - chamfer, height],
            [-L + chamfer, height], [-L, height - chamfer]
        ]);
}

// bowed strut across each eye, joining the two arms
module spring_2d() {
    xm = (x0 + x1) / 2;
    u = abs(spring_x - xm) / ((x1 - x0) / 2);
    end = eye_h * pow(1 - pow(u, curve), 1 / curve) + 0.15;  // overlap into the arms
    n = 24;
    function pt(i) = let(y = -end + 2 * end * i / n)
        [spring_x + spring_bow * cos(90 * y / end), y];
    for (s = [0, 1]) mirror([s, 0])
        for (i = [0:n-1]) hull() {
            translate(pt(i))     circle(d = spring_t, $fn = 16);
            translate(pt(i + 1)) circle(d = spring_t, $fn = 16);
        }
}

module connector() {
    linear_extrude(spring_h) spring_2d();
    intersection() {
        linear_extrude(height) difference() { outline(); relief(); }
        side_profile();
    }
}

for (i = [0:count-1])
    translate([(i % columns) * (2*L + 2), floor(i / columns) * 7, 0])
        connector();
