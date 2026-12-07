/*Created by Tim Tucker

Peg labels for wrenches and other tools.  Defaults to fit on a 6.5mm peg with compliant fins for easy insertion and removal.

Licensed Creative Commons 4.0 Attribution Non-Commercial Sharable with Attribution 
*/

include <BOSL2/std.scad>
include <BOSL2/rounding.scad>

/* [Generation Mode] */
mode = "imperial"; // [metric:Metric Batch, imperial:Imperial Batch, custom:Custom Single]

/* [Metric Settings] */
metric_start = 10;
metric_stop = 20;
metric_increment = 1;
metric_suffix = "mm";
show_metric_equiv = true;

/* [Imperial Settings] */
imperial_start = "1/4";
imperial_stop = "1-1/4";
imperial_increment = "1/16";
show_imperial_equiv = true;

/* [Custom Single Label] */
custom_text = "10";
custom_subtext = "mm";

/* [Batch Layout] */
max_row_width = 250; // Wraps to next row before exceeding this width (mm)
spacing_x = 4;
spacing_y = 4;

/* [Plate & Chamfer Dimensions] */
side_chamfer_gap = 4.0;
plate_thickness = 5.0;
corner_radius = 3;
chamfer_size = 0.6;

/* [Peg Hole & Slant3D Compliant Fins] */
peg_diameter = 6.5;
use_grip_fins = true;
fin_count = 6;
fin_length = 1.2;
fin_thickness = 0.8;
fin_angle = 35;

/* [Clearances] */
bottom_margin = 4.0;
hole_to_text_gap = 8.0;
main_to_sub_gap = 3.0;
sub_line_spacing = 3.0;
top_chamfer_gap = 4.0;

/* [Text & Fraction Settings] */
font_name = "Liberation Sans:style=Bold";
text_size = 10;
subtext_scale = 0.50;
text_height = 0.4;
whole_scale = 1.5;
frac_slash_scale = 1.25;
frac_v_shift = 0.45;
frac_h_shift = 0.30;
whole_frac_gap = 1.8; // Gap to the right of the '-' before the stacked fraction (was 0.8mm)

/* [Preview Colors] */
plate_color = "white";
text_color = "black";
$fn = 60;

// --- CALCULATIONS ---
min_plate_width = text_size * 3.0;
imp_start_val = parse_imp(imperial_start);
imp_stop_val = parse_imp(imperial_stop);
imp_inc_val = parse_imp(imperial_increment);

effective_bore_d = use_grip_fins ? (peg_diameter + 2 * fin_length) : (peg_diameter + 0.35);
subtext_size = text_size * subtext_scale;
main_cap_h = text_size * 0.75;
sub_cap_h = subtext_size * 0.75;
frac_cap_h = text_size * 0.75;
frac_total_h = frac_cap_h + (2 * text_size * frac_v_shift);
whole_cap_h = (text_size * whole_scale) * 0.75;

items = get_label_items();
max_sub_lines = max([for (it = items) len(get_sublines(it))]);
sub_block_h = (max_sub_lines == 0) ? 0 : (max_sub_lines * sub_cap_h) + ( (max_sub_lines - 1) * sub_line_spacing);
primary_block_h = (mode == "imperial") ? max(frac_total_h, whole_cap_h) : main_cap_h;
total_text_block_h = primary_block_h + (sub_block_h > 0 ? main_to_sub_gap + sub_block_h : 0);

hole_y = bottom_margin + (effective_bore_d / 2);
text_block_bottom_y = bottom_margin + effective_bore_d + hole_to_text_gap;
plate_height = text_block_bottom_y + total_text_block_h + top_chamfer_gap + chamfer_size;

// --- AUTO-WRAPPING LAYOUT (WRAPS AT max_row_width) ---
widths = [for (it = items) max(min_plate_width, calc_content_w(it) + 2 * (side_chamfer_gap + chamfer_size))];
positions = calc_wrapped_positions(widths, max_row_width, spacing_x, plate_height + spacing_y);

// --- TOP-LEVEL LAZY-UNION OBJECTS (1: ALL PLATES, 2: ALL TEXT) ---
color(plate_color)
  union() {
    for (i = [0:len(items) - 1]) {
      translate(positions[i])
        label_plate_only(widths[i]);
    }
  }

color(text_color)
  union() {
    for (i = [0:len(items) - 1]) {
      translate(positions[i])
        label_text_only(items[i]);
    }
  }

// --- GEOMETRY MODULES ---

module label_plate_only(w) {
  difference() {
    offset_sweep(
      rect([w, plate_height], rounding=corner_radius, anchor=FRONT),
      height=plate_thickness,
      bottom=os_chamfer(height=chamfer_size),
      top=os_chamfer(height=chamfer_size)
    );
    up(plate_thickness / 2) back(hole_y)
        cyl(h=plate_thickness + 0.02, d=effective_bore_d, chamfer=-chamfer_size);
  }
  if (use_grip_fins) back(hole_y) compliant_grip_fins();
}

module label_text_only(item) {
  sublines = get_sublines(item);
  n_sub = len(sublines);
  this_sub_h = (n_sub == 0) ? 0 : (n_sub * sub_cap_h) + ( (n_sub - 1) * sub_line_spacing);
  primary_bottom_y = text_block_bottom_y + (this_sub_h > 0 ? this_sub_h + main_to_sub_gap : 0);

  up(plate_thickness) {
    if (n_sub > 0) {
      for (idx = [0:n_sub - 1]) {
        line_y = text_block_bottom_y + (n_sub - 1 - idx) * (sub_cap_h + sub_line_spacing);
        back(line_y)
          text3d(sublines[idx], h=text_height, size=subtext_size, font=font_name, anchor=BOTTOM + FRONT);
      }
    }

    back(primary_bottom_y) {
      if (item[0] == "standard") {
        text3d(item[1], h=text_height, size=text_size, font=font_name, anchor=BOTTOM + FRONT);
      } else {
        render_imperial(item[1], item[2], item[3]);
      }
    }
  }
}

module compliant_grip_fins() {
  outer_r = effective_bore_d / 2;
  root_r = outer_r + chamfer_size + 0.4;
  inner_r = (peg_diameter / 2) - 0.1;
  fin_h = plate_thickness - (chamfer_size * 0.4);

  difference() {
    intersection() {
      cyl(h=fin_h, r=root_r, anchor=BOTTOM);
      zrot_copies(n=fin_count)
        right(root_r + 0.2) zrot(fin_angle)
            cuboid([fin_length * 3.0, fin_thickness, fin_h], rounding=fin_thickness / 2, edges="Z", anchor=BOTTOM + RIGHT);
    }
    down(0.05)
      cyl(h=fin_h + 0.1, r1=inner_r, r2=inner_r + 0.35, anchor=BOTTOM);
  }
}

module render_imperial(whole, num, den) {
  center_y = primary_block_h / 2;
  has_w = (whole > 0);
  has_f = (num > 0);
  w_str = has_f ? str(whole, "-") : str(whole);
  n_str = str(num);
  d_str = str(den);

  w_width = has_w ? textmetrics(w_str, size=text_size * whole_scale, font=font_name).size.x : 0;
  f_met = has_f ? calc_frac_metrics(n_str, d_str) : [0.0, 0.0];
  sep_w = (has_w && has_f) ? whole_frac_gap : 0;
  total_w = w_width + sep_w + f_met[0];
  start_x = -total_w / 2;

  if (has_w) {
    right(start_x + w_width / 2) back(center_y - whole_cap_h / 2)
        text3d(w_str, h=text_height, size=text_size * whole_scale, font=font_name, anchor=BOTTOM + FRONT);
  }
  if (has_f) {
    slash_x = start_x + w_width + sep_w + f_met[1];
    num_w = textmetrics(n_str, size=text_size, font=font_name).size.x;
    den_w = textmetrics(d_str, size=text_size, font=font_name).size.x;
    v_off = text_size * frac_v_shift;
    h_off = text_size * frac_h_shift;
    slash_h = (text_size * frac_slash_scale) * 0.75;

    right(slash_x) back(center_y - slash_h / 2)
        text3d("/", h=text_height, size=text_size * frac_slash_scale, font=font_name, anchor=BOTTOM + FRONT);

    right(slash_x - h_off - num_w / 2) back(center_y - frac_cap_h / 2 + v_off)
        text3d(n_str, h=text_height, size=text_size, font=font_name, anchor=BOTTOM + FRONT);

    right(slash_x + h_off + den_w / 2) back(center_y - frac_cap_h / 2 - v_off)
        text3d(d_str, h=text_height, size=text_size, font=font_name, anchor=BOTTOM + FRONT);
  }
}

// --- RECURSIVE ROW-WRAPPING LAYOUT ---
function calc_wrapped_positions(w_list, max_w, gap_x, step_y, idx = 0, cur_x = 0, cur_y = 0, acc = []) =
  (idx >= len(w_list)) ? acc
  : let (
    w = w_list[idx],
    wrap = (cur_x > 0) && (cur_x + w > max_w),
    x0 = wrap ? 0 : cur_x,
    y0 = wrap ? (cur_y - step_y) : cur_y,
    pos = [x0 + w / 2, y0, 0]
  ) calc_wrapped_positions(w_list, max_w, gap_x, step_y, idx + 1, x0 + w + gap_x, y0, concat(acc, [pos]));

// --- HELPERS ---
function get_sublines(it) = (it[0] == "standard") ? it[2] : it[4];

function calc_frac_metrics(n_str, d_str) =
  let (
    nw = textmetrics(n_str, size=text_size, font=font_name).size.x,
    dw = textmetrics(d_str, size=text_size, font=font_name).size.x,
    sw = textmetrics("/", size=text_size * frac_slash_scale, font=font_name).size.x,
    h_off = text_size * frac_h_shift,
    l_ext = max(nw + h_off, sw / 2),
    r_ext = max(dw + h_off, sw / 2)
  ) [l_ext + r_ext, l_ext];

function calc_content_w(it) =
  let (
    sublines = get_sublines(it),
    sub_w = (len(sublines) == 0) ? 0 : max([for (s = sublines) textmetrics(s, size=subtext_size, font=font_name).size.x]),
    prim_w = (it[0] == "standard") ? textmetrics(it[1], size=text_size, font=font_name).size.x
    : let (
      has_w = (it[1] > 0),
      has_f = (it[2] > 0),
      w_str = has_f ? str(it[1], "-") : str(it[1]),
      ww = has_w ? textmetrics(w_str, size=text_size * whole_scale, font=font_name).size.x : 0,
      fw = has_f ? calc_frac_metrics(str(it[2]), str(it[3]))[0] : 0
    ) ww + (has_w && has_f ? whole_frac_gap : 0) + fw
  ) max(prim_w, sub_w);

function sig3(x) =
  (x <= 0) ? "0"
  : let (
    mag = floor(log(x)),
    sc = pow(10, 2 - mag)
  ) str(round(x * sc) / sc);

function get_label_items() =
  (mode == "custom") ? [["standard", custom_text, custom_subtext != "" ? [custom_subtext] : []]]
  : (mode == "metric") ? [
      for (v = [metric_start:metric_increment:metric_stop + 0.0001]) let (
        subs = [
          if (metric_suffix != "") metric_suffix,
          if (show_metric_equiv) str(sig3(v / 25.4), chr(34)),
        ]
      ) ["standard", str(round(v * 100) / 100), subs],
    ]
  : (mode == "imperial") ? [
      for (v = [imp_start_val:imp_inc_val:imp_stop_val + 0.0001]) parse_imp_parts(v),
    ]
  : [["standard", "ERR", []]];

function parse_imp(val) =
  is_num(val) ? val
  : let (clean = str_replace_char(str_strip(val, " "), "-", " "), p = [for (s = str_split(clean, " ")) if (s != "") s]) len(p) == 2 ? parse_float(p[0]) + parse_frac(p[1]) : len(p) == 1 ? parse_frac(p[0]) : 0;

function parse_frac(s) =
  let (f = str_split(s, "/")) len(f) == 2 ? parse_float(f[0]) / parse_float(f[1]) : parse_float(s);

function gcd(a, b) = (b == 0) ? a : gcd(b, a % b);
function parse_imp_parts(val) =
  let (
    w = floor(val + 0.0001),
    rem = val - w,
    num = round(rem * 64),
    c = (num == 0) ? 1 : gcd(num, 64),
    q = chr(34),
    subs = show_imperial_equiv ? [str(sig3(val), q), str(sig3(val * 25.4), " mm")] : []
  ) ["imperial", w, num / c, 64 / c, subs];
